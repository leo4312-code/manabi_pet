import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/care/care_coordinator.dart';
import '../../../services/growth_reaction.dart';
import '../room_layout.dart';

class RoamingMove {
  const RoamingMove(this.targetX, this.duration);
  final double targetX;
  final Duration duration;
}

/// Owns only temporary home behavior. Rewards and saved state are never touched.
/// Movement and the old spontaneous reactions use this single selector/lease.
class FreeRoamingController extends ChangeNotifier {
  FreeRoamingController(this.coordinator,
      {Random? random, CareTimerFactory? timerFactory})
      : _random = random ?? Random(),
        _timerFactory = timerFactory ?? Timer.new {
    coordinator.addListener(_permissionChanged);
  }

  static const action = CareAction('idle-growth', CarePolicy.incidental);
  final CareCoordinator coordinator;
  final Random _random;
  final CareTimerFactory _timerFactory;
  Timer? _timer;
  int _timerGeneration = 0;
  CareLease? _lease;
  RoomLayout? _layout;
  bool _enabled = false;
  bool _interacting = false;
  bool _disposed = false;
  bool _selecting = false;
  bool _moveNext = false;
  int _friendship = 0;
  final List<GrowthReaction> _recentReactions = [];
  RoomFurniture? _approached;
  RoomFurniture? _lastFurniture;

  double position = .5;
  RoamingMove? move;
  (int, GrowthReaction)? motion;
  bool get isMoving => move != null;
  bool get isGrounded =>
      _enabled && (coordinator.active == null || coordinator.active == _lease);

  bool get _canRun =>
      !_disposed &&
      _enabled &&
      !_interacting &&
      !coordinator.isDisposed &&
      coordinator.active == null &&
      _layout != null;

  void configure(
      {required bool enabled,
      required int friendship,
      required RoomLayout layout}) {
    if (_disposed) return;
    final wasEnabled = _enabled;
    final previousPosition = position;
    final changed = _layout != null &&
        (_layout!.size != layout.size ||
            !setEquals(_layout!.furniture, layout.furniture) ||
            !setEquals(_layout!.alternateFurniture, layout.alternateFurniture));
    _enabled = enabled;
    _friendship = friendship;
    _layout = layout;
    if (!_enabled || changed) _interrupt();
    position = position.clamp(layout.minPetX, layout.maxPetX);
    _schedule();
    if (wasEnabled != _enabled || previousPosition != position) {
      notifyListeners();
    }
  }

  void setInteracting(bool value) {
    if (_disposed || _interacting == value) return;
    _interacting = value;
    if (value) _interrupt();
    _schedule();
  }

  void _interrupt() {
    _cancelTimer();
    _approached = null;
    _lease?.cancel();
  }

  void _permissionChanged() {
    if (_disposed ||
        _selecting ||
        (_lease != null && coordinator.active == _lease)) {
      return;
    }
    if (!_canRun) {
      _cancelTimer();
    }
    _schedule();
  }

  void _schedule({bool shortPause = false}) {
    if (!_canRun || _timer != null) return;
    final delay = shortPause
        ? Duration(milliseconds: 2000 + _random.nextInt(2001))
        : Duration(milliseconds: 8000 + _random.nextInt(7001));
    final generation = ++_timerGeneration;
    _timer = _timerFactory(delay, () {
      if (_disposed || generation != _timerGeneration) return;
      _timer = null;
      if (_canRun) _select();
    });
  }

  void _cancelTimer() {
    _timerGeneration++;
    _timer?.cancel();
    _timer = null;
  }

  void _select() {
    _selecting = true;
    final lease = coordinator.begin(action);
    _selecting = false;
    if (lease == null) return;
    _lease = lease;
    lease.onRelease(() {
      final finished = lease.endReason == CareEndReason.finished;
      _lease = null;
      move = null;
      motion = null;
      if (!finished) _approached = null;
      if (_disposed) return;
      notifyListeners();
      _schedule(shortPause: finished);
    });

    if (_moveNext && _layout!.maxPetX > _layout!.minPetX) {
      _chooseMove();
      _moveNext = false;
    } else {
      final reaction = _chooseReaction();
      _recentReactions.add(reaction);
      if (_recentReactions.length > 2) _recentReactions.removeAt(0);
      motion = (lease.id, reaction);
      _approached = null;
      _moveNext = true;
      lease.scheduleEnd(reaction.duration);
    }
    notifyListeners();
  }

  void _chooseMove() {
    final layout = _layout!;
    final available = layout.furniture
        .where((item) => (layout.approachX(item) - position).abs() > .025)
        .toList();
    if (available.length > 1) available.remove(_lastFurniture);
    double target;
    if (available.isNotEmpty && _random.nextDouble() < .6) {
      _approached = available[_random.nextInt(available.length)];
      _lastFurniture = _approached;
      target = layout.approachX(_approached!);
    } else {
      _approached = null;
      final span = layout.maxPetX - layout.minPetX;
      target = position >= .5
          ? layout.minPetX + span * _random.nextDouble() * .35
          : layout.maxPetX - span * _random.nextDouble() * .35;
    }
    final pixels = (target - position).abs() * layout.size.width;
    final milliseconds =
        (pixels / (24 + layout.size.width * .015) * 1000).round();
    move = RoamingMove(
        target, Duration(milliseconds: milliseconds.clamp(2000, 7000)));
  }

  GrowthReaction _chooseReaction() {
    final unlocked = GrowthReaction.unlocked(_friendship).toList();
    final preferred = switch (_approached) {
      RoomFurniture.rug => [GrowthReaction.sit, GrowthReaction.blink],
      RoomFurniture.lamp => [
          GrowthReaction.tilt,
          GrowthReaction.blink,
          GrowthReaction.stars,
        ],
      RoomFurniture.plant => [
          GrowthReaction.tilt,
          GrowthReaction.wave,
          GrowthReaction.joy,
          GrowthReaction.stars,
        ],
      null => unlocked,
    };
    var choices = unlocked
        .where((item) =>
            preferred.contains(item) && !_recentReactions.contains(item))
        .toList();
    if (choices.isEmpty) {
      choices =
          unlocked.where((item) => !_recentReactions.contains(item)).toList();
    }
    return choices[_random.nextInt(choices.length)];
  }

  /// Called by the sole movement animation when it reaches its destination.
  void arrive() {
    if (_disposed || move == null || _lease?.isCurrent != true) return;
    position = move!.targetX;
    _lease!.end();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _interrupt();
    coordinator.removeListener(_permissionChanged);
    super.dispose();
  }
}
