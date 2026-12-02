import 'dart:async';
import 'package:flutter/foundation.dart';

part 'care_lease.dart';

enum CarePolicy { incidental, replaceableTimed, exclusiveModal }

enum CareEndReason { finished, cancelled, replaced, disposed }

/// A feature chooses a policy; the coordinator never branches on feature names.
class CareAction {
  const CareAction(this.id, this.policy);
  final String id;
  final CarePolicy policy;
}

typedef CareTimerFactory = Timer Function(
    Duration duration, VoidCallback callback);

/// Owns temporary permission and operation lifetime, never persisted values.
class CareCoordinator extends ChangeNotifier {
  CareCoordinator({CareTimerFactory? timerFactory})
      : _timerFactory = timerFactory ?? Timer.new;

  final CareTimerFactory _timerFactory;
  CareLease? _active;
  int _generation = 0;
  int _nextId = 0;
  bool _disposed = false;

  CareLease? get active => _active;
  bool get isDisposed => _disposed;
  bool get isModalActive => _active?.action.policy == CarePolicy.exclusiveModal;

  bool canStart(CareAction action) {
    if (_disposed) return false;
    final current = _active;
    if (current == null || current.action.policy == CarePolicy.incidental) {
      return true;
    }
    return current.action.policy == CarePolicy.replaceableTimed &&
        action.policy == CarePolicy.replaceableTimed &&
        current.action.id == action.id;
  }

  CareLease? begin(CareAction action) {
    if (!canStart(action)) return null;
    final previous = _active;
    final next = CareLease._(this, ++_nextId, ++_generation, action);
    // Publish the new identity before old cleanup; an old close cannot clear it.
    _active = next;
    if (previous != null) _release(previous, CareEndReason.replaced);
    _notify();
    return _isCurrent(next) ? next : null;
  }

  bool _isCurrent(CareLease lease) =>
      !_disposed &&
      identical(lease._owner, this) &&
      identical(_active, lease) &&
      !lease._ended &&
      lease.generation == _generation;

  bool isLatestEnded(CareLease lease) =>
      !_disposed &&
      identical(lease._owner, this) &&
      lease._ended &&
      _active == null &&
      lease.generation == _generation;

  bool _complete(CareLease lease, bool Function()? commit) {
    if (!_isCurrent(lease) || lease._completed) return false;
    // Claim synchronously, before a commit callback can notify/reenter.
    lease._completed = true;
    try {
      if (commit != null && !commit()) {
        lease._completed = false;
        return false;
      }
    } catch (_) {
      lease._completed = false;
      rethrow;
    }
    if (_isCurrent(lease)) _notify();
    return true;
  }

  bool _end(CareLease lease, CareEndReason reason) {
    if (!_isCurrent(lease)) return false;
    _active = null;
    _release(lease, reason);
    _notify();
    return true;
  }

  void _release(CareLease lease, CareEndReason reason) {
    lease._ended = true;
    lease._endReason = reason;
    lease._timerGeneration++;
    lease._timer?.cancel();
    lease._timer = null;
    final cleanups = List<VoidCallback>.of(lease._cleanups);
    lease._cleanups.clear();
    for (final cleanup in cleanups) {
      cleanup();
    }
  }

  bool _scheduleEnd(
      CareLease lease, Duration duration, VoidCallback? onElapsed) {
    if (!_isCurrent(lease)) return false;
    lease._timer?.cancel();
    final timerGeneration = ++lease._timerGeneration;
    lease._timer = _timerFactory(duration, () {
      if (!_isCurrent(lease) || timerGeneration != lease._timerGeneration) {
        return;
      }
      if (_end(lease, CareEndReason.finished) && isLatestEnded(lease)) {
        onElapsed?.call();
      }
    });
    return true;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final current = _active;
    _active = null;
    if (current != null) _release(current, CareEndReason.disposed);
    // A synchronous final permission change; no later timer can notify again.
    notifyListeners();
    super.dispose();
  }
}
