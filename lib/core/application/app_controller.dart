import '../model/food_request.dart';
import '../../services/kana_catalog.dart';
import '../entitlements/entitlement_service.dart';
import '../model/room_furniture.dart';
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
  AppController(this._store,
      {DateTime Function()? now, EntitlementService? entitlements})
      : _now = now ?? DateTime.now,
        entitlements = entitlements ?? EntitlementService.forBuild(),
        _ownsEntitlements = entitlements == null {
    this.entitlements.addListener(_notify);
  }
  final AppStore _store;
  final EntitlementService entitlements;
  final bool _ownsEntitlements;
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
    entitlements.refreshApple();
    try {
      final data = await _store.load();
      if (entitlements.canMockPurchase) {
        // A failing debug entitlement store must not prevent ordinary play.
        try {
          await entitlements.restore();
        } catch (_) {}
      }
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
        if (item.fullOnly && !entitlements.isFull) return false;
        final next = InventoryUpdates.purchase(_state, item);
        if (next == null) return false;
        _commit(next);
        return true;
      }
    }
    return false;
  }

  // Requests belong to the current play session. Saves only contain the
  // inventory and friendship changes from a successful meal.
  FoodRequest? _foodRequest;
  FoodRequest? get foodRequest => _foodRequest;
  static const requestedFoodBonus = 1;

  bool requestFood(FoodRequest food) {
    if (!_ready || _foodRequest != null) return false;
    _foodRequest = food;
    _notify();
    return true;
  }

  bool feed(String id) {
    if (!_ready) return false;
    final requested = _foodRequest?.name == id;
    final next = InventoryUpdates.feed(_state, id,
        friendshipBonus: requested ? requestedFoodBonus : 0);
    if (next == null) return false;
    if (requested) _foodRequest = null;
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
    for (final item in RoomFurniture.values) {
      if (item.name == id) {
        return arrangeFurniture(
            item, placed ? _state.roomSpot(item) ?? RoomSpot.original : null);
      }
    }
    return false;
  }

  bool arrangeFurniture(RoomFurniture item, RoomSpot? spot) {
    if (!_ready ||
        !entitlements.allowsRoomSpot(spot) ||
        (item.expanded && !entitlements.isFull)) {
      return false;
    }
    // The original slot is already displayed while a saved alternate is locked.
    if (!entitlements.isFull &&
        spot == RoomSpot.original &&
        _state.roomSpot(item) == RoomSpot.alternate) {
      return false;
    }
    final next = InventoryUpdates.place(_state, item, spot);
    if (next == null) return false;
    _commit(next);
    return true;
  }

  bool setPetRoomPosition(PetRoomPosition position) {
    if (!_ready || !entitlements.isFull || _state.petRoomPosition == position) {
      return false;
    }
    _commit(_state.copyWith(petRoomPosition: position));
    return true;
  }

  bool canEquip(Accessory? item) =>
      entitlements.allowsAccessory(item) &&
      (item == null || !item.purchased || owned(item.name));

  void setAudioSettings(AudioSettings settings) {
    if (_ready && _state.audio != settings) {
      _commit(_state.copyWith(audio: settings));
    }
  }

  bool setAccessory(OutfitSlot slot, Accessory? item) {
    if (!_ready || !canEquip(item) || (item != null && item.slot != slot)) {
      return false;
    }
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

  static const tapFriendshipInterval = Duration(seconds: 3);
  DateTime? _lastRewardedTap;

  bool tapPet() {
    if (!_ready) return false;
    final now = _now();
    final previous = _lastRewardedTap;
    // Reactions still run even when this tap does not earn a point.
    if (previous != null && now.difference(previous) < tapFriendshipInterval) {
      return true;
    }
    _lastRewardedTap = now;
    return _friendship(1);
  }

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
    if (!entitlements.allowsLearning(level, kanaRow: row)) return null;
    if (topic == 'えいご' &&
        level > 1 &&
        !_state.englishClearedLevels.contains(level - 1)) {
      return null;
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
    if (!_canRecordKana(session, kana) || !session._answers.add(answerId)) {
      return false;
    }
    _commit(LearningUpdates.answer(_state, kana, firstTry, usedHint));
    return true;
  }

  bool _canRecordKana(LearningSession session, String kana) =>
      _valid(session) &&
      session.topic == 'もじ' &&
      entitlements.allowsLearning(session.level, kanaRow: session.row) &&
      KanaCatalog.kana.contains(kana) &&
      (session.row == null || KanaCatalog.rows[session.row!].contains(kana)) &&
      (entitlements.isFull || KanaCatalog.rows.first.contains(kana));

  bool recordLearningAnswer(
      LearningSession session, int question, bool correct) {
    if (!_valid(session) ||
        !entitlements.allowsLearning(session.level, kanaRow: session.row) ||
        question < 1 ||
        question < session._lastQuestion) {
      return false;
    }
    final first = question != session._lastQuestion;
    if (first) {
      session._lastQuestion = question;
      session._questionSolved = false;
      session._questions++;
      if (correct) session._firstCorrect++;
    }
    // Some games allow changing the selection after a correct answer.
    if (session._questionSolved) return false;
    session._answersSeen++;
    if (correct) {
      session._correct++;
      session._questionSolved = true;
    }
    return true;
  }

  AppState _withLearningReport(
      AppState state, LearningSession session, DateTime at,
      {required bool completed}) {
    if (session._answersSeen == 0) return state;
    return state.copyWith(
        learningTelemetry: state.learningTelemetry.record((
      topic: session.topic,
      level: session.level,
      row: session.row,
      at: at,
      completed: completed
    ), (
      attempts: 1,
      answers: session._answersSeen,
      correct: session._correct,
      questions: session._questions,
      firstCorrect: session._firstCorrect
    )));
  }

  /// A kana selection updates the per-letter counters once. The report's
  /// session totals are accumulated by the same receipt and saved at session end.
  bool recordKanaAttempt(LearningSession session, String kana, bool correct,
      {required int answerId, int? question}) {
    if (!_canRecordKana(session, kana) ||
        session._answerAttempts.contains(answerId) ||
        (question != null &&
            !recordLearningAnswer(session, question, correct))) {
      return false;
    }
    session._answerAttempts.add(answerId);
    _commit(LearningUpdates.recordAttempt(_state, kana, correct));
    return true;
  }

  LearningUpdate? completeLearning(LearningSession session) {
    if (!_valid(session) ||
        !entitlements.allowsLearning(session.level, kanaRow: session.row)) {
      return null;
    }
    final now = _now();
    final result = LearningUpdates.complete(
        _state, session.topic, session.level,
        row: session.row,
        mistakes: session._mistakes,
        hints: session._hints,
        now: now);
    session._completed = true;
    _sessions.remove(session);
    final next =
        _withLearningReport(result.state, session, now, completed: true);
    _commit(next);
    return LearningUpdate(next, result.amount, result.firstClear);
  }

  CareSession? beginCare(String kind) {
    if (!_ready) return null;
    if (!['bathing', 'napping', 'toilet', 'brushing', 'nursing']
        .contains(kind)) {
      throw ArgumentError.value(kind);
    }
    if (!entitlements.allowsCare(kind)) return null;
    final session = CareSession._(this, kind);
    _sessions.add(session);
    return session;
  }

  static const bathFriendshipReward = 6;
  static const napFriendshipReward = 5;
  static const toiletFriendshipReward = 4;
  static const brushingFriendshipReward = 1;
  static const nursingFriendshipReward = 2;

  bool completeNursing(CareSession session) =>
      _completeCare(session, 'nursing', nursingFriendshipReward);

  bool completeBrushing(CareSession session) =>
      _completeCare(session, 'brushing', brushingFriendshipReward);

  bool completeBath(CareSession session) =>
      _completeCare(session, 'bathing', bathFriendshipReward);
  bool completeNap(CareSession session) =>
      _completeCare(session, 'napping', napFriendshipReward);

  bool completeToilet(CareSession session) =>
      _completeCare(session, 'toilet', toiletFriendshipReward);

  bool _completeCare(CareSession session, String kind, int amount) {
    if (!_valid(session) ||
        session.kind != kind ||
        !entitlements.allowsCare(kind)) {
      return false;
    }
    session._completed = true;
    _sessions.remove(session);
    return _friendship(amount);
  }

  void closeSession(CommandSession session) {
    if (!identical(session._owner, this)) return;
    final record = session is LearningSession &&
        _valid(session) &&
        session._answersSeen > 0;
    session._closed = true;
    _sessions.remove(session);
    if (record) {
      _commit(_withLearningReport(_state, session, _now(), completed: false));
    }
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
    entitlements.removeListener(_notify);
    if (_ownsEntitlements) entitlements.dispose();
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
  int _lastQuestion = 0;
  bool _questionSolved = false;
  int _answersSeen = 0;
  int _correct = 0;
  int _questions = 0;
  int _firstCorrect = 0;
  final Set<int> _answerAttempts = {};
}

class CareSession extends CommandSession {
  CareSession._(super.owner, this.kind) : super._();
  final String kind;
}
