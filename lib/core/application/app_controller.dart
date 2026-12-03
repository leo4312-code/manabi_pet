import 'package:flutter/foundation.dart';
import '../model/app_state.dart';
import '../model/outfit.dart';
import '../audio/audio_settings.dart';
import '../persistence/app_store.dart';
import '../persistence/save_keys.dart';
import '../../services/pet_catalog.dart';
import '../../services/reward_service.dart';
import 'inventory_updates.dart';
import 'learning_updates.dart';

/// Owns all persisted values and serializes immutable save snapshots.
class AppController extends ChangeNotifier {
  AppController(this._store, {DateTime Function()? now})
      : _now = now ?? DateTime.now;
  final AppStore _store;
  final DateTime Function() _now;
  AppState _state = AppState();
  bool _loaded = false;
  bool _disposed = false;
  Future<void>? _initialization;
  Future<void> _saveTail = Future.value();
  Object? _loadError;
  Object? _saveError;
  StackTrace? _saveStack;
  final Set<CommandSession> _sessions = {};
  final Set<VoidCallback> _disposeListeners = {};

  AppState get state => _state;
  bool get isLoading => !_loaded;
  bool get isDisposed => _disposed;
  Object? get loadError => _loadError;
  Object? get lastSaveError => _saveError;
  bool get _ready => _loaded && !_disposed;

  /// Temporary-resource cleanup is separate from persisted-state notifications.
  void addDisposeListener(VoidCallback listener) {
    if (_disposed) {
      listener();
    } else {
      _disposeListeners.add(listener);
    }
  }

  void removeDisposeListener(VoidCallback listener) =>
      _disposeListeners.remove(listener);

  Future<void> initialize() =>
      _disposed ? Future.value() : (_initialization ??= _load());

  Future<void> _load() async {
    try {
      final data = await _store.load();
      if (_disposed) return;
      _state = AppState.fromSaveData(data);
      _loaded = true;
      _loadError = null;
      _notify();
    } catch (error) {
      if (!_disposed) {
        _loadError = error;
        _notify();
      }
      rethrow;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _commit(AppState next) {
    final changed = !_state.hasSameValues(next);
    _state = next;
    _enqueue(next);
    if (changed) _notify();
  }

  void _enqueue(AppState snapshot) {
    _saveTail = _saveTail.then((_) async {
      try {
        await _store.save(snapshot.toSaveData());
        final hadError = _saveError != null;
        _saveError = null;
        _saveStack = null;
        if (hadError) _notify();
      } catch (error, stack) {
        _saveError = error;
        _saveStack = stack;
        _notify();
      }
    });
  }

  /// Wait until the queue is idle. The latest unresolved failure is surfaced.
  Future<void> flush() async {
    while (true) {
      final tail = _saveTail;
      await tail;
      if (identical(tail, _saveTail)) break;
    }
    if (_saveError != null) {
      Error.throwWithStackTrace(_saveError!, _saveStack!);
    }
  }

  bool retrySave() {
    if (!_ready) return false;
    _enqueue(_state);
    return true;
  }

  bool owned(String id) => InventoryUpdates.owned(_state, id);

  bool purchase(String id) {
    if (!_ready) return false;
    for (final item in PetCatalog.items) {
      if (item.id == id) {
        final next = InventoryUpdates.purchase(_state, item);
        if (next == null) return false;
        _commit(next);
        return true;
      }
    }
    return false;
  }

  bool feed(String id) {
    if (!_ready) return false;
    final next = InventoryUpdates.feed(_state, id);
    if (next == null) return false;
    _commit(next);
    return true;
  }

  bool playToy(String id) {
    if (!_ready) return false;
    final next = InventoryUpdates.playToy(_state, id);
    if (next == null) return false;
    _commit(next);
    return true;
  }

  bool setRoomPlacement(String id, bool placed) {
    if (!_ready) return false;
    final next = InventoryUpdates.place(_state, id, placed);
    if (next == null) return false;
    _commit(next);
    return true;
  }

  void setAudioSettings(AudioSettings settings) {
    if (_ready && _state.audio != settings) {
      _commit(_state.copyWith(audio: settings));
    }
  }

  bool setAccessory(OutfitSlot slot, Accessory? item) {
    if (!_ready || (item != null && item.slot != slot)) return false;
    if (_state.outfit[slot] == item) return false;
    final outfit = {..._state.outfit};
    if (item == null) {
      outfit.remove(slot);
    } else {
      outfit[slot] = item;
    }
    _commit(_state.copyWith(outfit: outfit));
    return true;
  }

  bool tapPet() => _friendship(1);
  bool pet() => _friendship(1);

  bool _friendship(int amount) {
    if (!_ready) return false;
    _commit(_state.copyWith(
        friendship: (_state.friendship + amount).clamp(0, 100).toInt()));
    return true;
  }

  int rewardFor(String topic, int level) => RewardService.calculate(
      level: level,
      completed: _state.clearedFor(topic).contains(level),
      lastCompleted: _state.lastClearedFor(topic)[level],
      now: _now());

  int rowReward(int row) => RewardService.calculate(
      level: 1,
      completed: _state.kanaClearedRows.contains(row),
      lastCompleted: _state.kanaRowLastCleared[row],
      now: _now());

  LearningSession? beginLearning(String topic, int level, {int? row}) {
    if (!_ready) return null;
    if (!SaveKeys.topicIds.containsKey(topic)) throw ArgumentError.value(topic);
    RangeError.checkValueInInterval(level, 1, 3);
    if (row != null) {
      RangeError.checkValueInInterval(row, 0, 9);
      if (topic != 'もじ' || level != 1) {
        throw ArgumentError('Only kana LV1 has rows');
      }
    }
    final session = LearningSession._(this, topic, level, row);
    _sessions.add(session);
    return session;
  }

  bool _valid(CommandSession session) =>
      _ready &&
      identical(session._owner, this) &&
      _sessions.contains(session) &&
      !session._closed &&
      !session._completed;

  bool recordActivity(LearningSession session, int mistakes, int hints) {
    if (!_valid(session) || session._activityRecorded) return false;
    session._activityRecorded = true;
    session._mistakes = mistakes;
    session._hints = hints;
    return true;
  }

  bool recordKanaAnswer(
      LearningSession session, String kana, bool firstTry, bool usedHint,
      {required int answerId}) {
    if (!_valid(session) ||
        session.topic != 'もじ' ||
        !session._answers.add(answerId)) {
      return false;
    }
    _commit(LearningUpdates.answer(_state, kana, firstTry, usedHint));
    return true;
  }

  /// Each selection is saved immediately, including an unfinished question.
  bool recordKanaAttempt(LearningSession session, String kana, bool correct,
      {required int answerId}) {
    if (!_valid(session) ||
        session.topic != 'もじ' ||
        !session._answerAttempts.add(answerId)) {
      return false;
    }
    _commit(LearningUpdates.recordAttempt(_state, kana, correct));
    return true;
  }

  LearningUpdate? completeLearning(LearningSession session) {
    if (!_valid(session)) return null;
    final result = LearningUpdates.complete(
        _state, session.topic, session.level,
        row: session.row,
        mistakes: session._mistakes,
        hints: session._hints,
        now: _now());
    session._completed = true;
    _sessions.remove(session);
    _commit(result.state);
    return result;
  }

  CareSession? beginCare(String kind) {
    if (!_ready) return null;
    if (!['bathing', 'napping', 'toilet'].contains(kind)) {
      throw ArgumentError.value(kind);
    }
    final session = CareSession._(this, kind);
    _sessions.add(session);
    return session;
  }

  bool completeBath(CareSession session) =>
      _completeCare(session, 'bathing', 3);
  bool completeNap(CareSession session) => _completeCare(session, 'napping', 2);

  static const toiletFriendshipReward = 2;

  bool completeToilet(CareSession session) =>
      _completeCare(session, 'toilet', toiletFriendshipReward);

  bool _completeCare(CareSession session, String kind, int amount) {
    if (!_valid(session) || session.kind != kind) return false;
    session._completed = true;
    _sessions.remove(session);
    return _friendship(amount);
  }

  void closeSession(CommandSession session) {
    if (!identical(session._owner, this)) return;
    session._closed = true;
    _sessions.remove(session);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final session in _sessions) {
      session._closed = true;
    }
    _sessions.clear();
    final listeners = List<VoidCallback>.of(_disposeListeners);
    _disposeListeners.clear();
    for (final listener in listeners) {
      listener();
    }
    super.dispose();
  }
}

/// Short-lived receipts, not persisted state or care priority coordination.
sealed class CommandSession {
  CommandSession._(AppController owner) : _owner = owner;
  final AppController _owner;
  bool _closed = false;
  bool _completed = false;
}

class LearningSession extends CommandSession {
  LearningSession._(super.owner, this.topic, this.level, this.row) : super._();
  final String topic;
  final int level;
  final int? row;
  int _mistakes = 0;
  int _hints = 0;
  bool _activityRecorded = false;
  final Set<int> _answers = {};
  final Set<int> _answerAttempts = {};
}

class CareSession extends CommandSession {
  CareSession._(super.owner, this.kind) : super._();
  final String kind;
}
