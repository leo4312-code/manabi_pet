import 'dart:async';
import 'dart:math';
import 'package:manabi_pet/core/model/app_state.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/persistence/app_store.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/games/shape_game.dart';
import 'package:manabi_pet/games/learning_choice_game.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/services/pet_catalog.dart';
import 'package:manabi_pet/services/pet_reaction.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'package:manabi_pet/services/fuwamaru_expressions.dart';
import 'package:manabi_pet/services/learning_report.dart';
import 'package:manabi_pet/services/question_rotation.dart';
import 'package:manabi_pet/services/petting_service.dart';
import 'package:manabi_pet/services/nap_session.dart';
import 'package:manabi_pet/widgets/bathing_dialog.dart';
import 'package:manabi_pet/widgets/nap_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'widgets/home_header.dart';
import 'widgets/home_room.dart';
import 'widgets/home_menu.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen(
      {super.key, this.store, this.controller, this.careCoordinator});
  final AppStore? store;
  final AppController? controller;
  final CareCoordinator? careCoordinator;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AppController _controller;
  late final bool _ownsController;
  late final CareCoordinator _care;
  late final bool _ownsCare;
  bool _homeDisposing = false;
  final Set<CareLease> _ownedLeases = {};
  CareCoordinator get careCoordinator => _care;
  final Set<CommandSession> _uiSessions = {};
  AppController get controller => _controller;
  AppState get _appState => _controller.state;
  bool get loading => _controller.isLoading;
  int get coins => _appState.coins;
  int get friendship => _appState.friendship;
  int get apples => _appState.apples;
  int get strawberries => _appState.strawberries;
  int get cakes => _appState.cakes;
  bool get hasBall => _appState.hasBall;
  bool get hasPlant => _appState.hasPlant;
  bool get hasTeddy => _appState.hasTeddy;
  bool get hasRug => _appState.hasRug;
  bool get hasLamp => _appState.hasLamp;
  bool get plantPlaced => _appState.plantPlaced;
  bool get rugPlaced => _appState.rugPlaced;
  bool get lampPlaced => _appState.lampPlaced;
  String? get latestTopic => _appState.latestTopic;
  DateTime? get latestActivity => _appState.latestActivity;
  Set<int> get clearedLevels => _appState.clearedLevels;
  Set<int> get shapeClearedLevels => _appState.shapeClearedLevels;
  Set<int> get sortingClearedLevels => _appState.sortingClearedLevels;
  Set<int> get patternClearedLevels => _appState.patternClearedLevels;
  Set<int> get kanaClearedLevels => _appState.kanaClearedLevels;
  Set<int> get kanaClearedRows => _appState.kanaClearedRows;
  Map<String, int> get sessionCompletions => _appState.sessionCompletions;
  Map<String, int> get v11Mistakes => _appState.v11Mistakes;
  Map<String, int> get v11Hints => _appState.v11Hints;
  Map<String, int> get kanaAttempts => _appState.kanaAttempts;
  Map<String, int> get kanaFirstTryCorrect => _appState.kanaFirstTryCorrect;
  Map<String, int> get kanaHintUses => _appState.kanaHintUses;
  Map<int, DateTime> get lastCleared => _appState.lastCleared;
  Map<int, DateTime> get shapeLastCleared => _appState.shapeLastCleared;
  Map<int, DateTime> get sortingLastCleared => _appState.sortingLastCleared;
  Map<int, DateTime> get patternLastCleared => _appState.patternLastCleared;
  Map<int, DateTime> get kanaLastCleared => _appState.kanaLastCleared;
  Map<int, DateTime> get kanaRowLastCleared => _appState.kanaRowLastCleared;
  static const _cream = Color(0xFFFFF8EC);
  static const _ink = Color(0xFF514E4B);
  final _random = Random();
  final QuestionRotation _countRotation = QuestionRotation();
  final PettingReactions _pettingReactions = PettingReactions();

  bool jumping = false;
  String petMood = 'normal';
  String petEffect = '';
  String petHeldItem = '';
  int _jumpSerial = 0;
  Timer? _jumpTimer;
  static const _tapAction = CareAction('tap', CarePolicy.incidental);
  static const _petAction = CareAction('petting', CarePolicy.incidental);
  static const _toyAction = CareAction('toy', CarePolicy.incidental);
  static const _reactionAction = CareAction('reaction', CarePolicy.incidental);
  static const _feedingAction =
      CareAction('feeding', CarePolicy.replaceableTimed);
  static const _bathAction = CareAction('bathing', CarePolicy.exclusiveModal);
  static const _napAction = CareAction('napping', CarePolicy.exclusiveModal);
  final NapWakeReactions _napWakeReactions = NapWakeReactions();
  int _tapExpressionCount = 0;
  String message = 'ふわまるを タップしたり なでたりしてね！';
  // Completion counts are collected from Prototype 10 onward only.
  // From Prototype 11 onward: completed sessions only, not historical inference.

  // Cleared stages are persisted as keys 1..3. Review rewards remain available.
  // Per-kana quiz history, separate from the level-clear reward state.

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        AppController(widget.store ?? SharedPreferencesAppStore());
    _ownsCare = widget.careCoordinator == null;
    _care = widget.careCoordinator ?? CareCoordinator();
    _care.addListener(_onStateChanged);
    _controller.addDisposeListener(_stopCare);
    _controller.addListener(_onStateChanged);
    // Errors remain available on the controller; never save fallback defaults.
    _controller.initialize().catchError((Object error) {});
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  bool get _canInteract =>
      mounted && !loading && !_controller.isDisposed && !_care.isDisposed;

  CareLease? _startCare(CareAction action) {
    if (!_canInteract) return null;
    final lease = _care.begin(action);
    if (lease != null) {
      _ownedLeases.add(lease);
      lease.onRelease(() => _ownedLeases.remove(lease));
    }
    return lease;
  }

  void _cancelJump() {
    _jumpTimer?.cancel();
    _jumpTimer = null;
    _jumpSerial++;
  }

  void _stopCare() {
    _cancelJump();
    if (_ownsCare) {
      _care.dispose();
    } else {
      for (final lease in _ownedLeases.toList()) {
        lease.cancel();
      }
    }
  }

  Future<void> _showStateDialog({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) =>
      showDialog<void>(
        context: context,
        barrierDismissible: barrierDismissible,
        builder: (dialogContext) => ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => builder(context),
        ),
      );

  LearningSession? _beginLearning(String topic, int level, {int? row}) {
    if (!mounted) return null;
    final session = _controller.beginLearning(topic, level, row: row);
    if (session != null) _uiSessions.add(session);
    return session;
  }

  CareSession? _beginCare(String kind) {
    if (!mounted) return null;
    final session = _controller.beginCare(kind);
    if (session != null) _uiSessions.add(session);
    return session;
  }

  void _closeSession(CommandSession session) {
    _controller.closeSession(session);
    _uiSessions.remove(session);
  }

  @override
  void dispose() {
    _homeDisposing = true;
    _controller.removeDisposeListener(_stopCare);
    _controller.removeListener(_onStateChanged);
    _care.removeListener(_onStateChanged);
    _stopCare();
    for (final session in _uiSessions.toList()) {
      _closeSession(session);
    }
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _jump() {
    _jumpTimer?.cancel();
    final sequence = ++_jumpSerial;
    setState(() => jumping = true);
    _jumpTimer = Timer(const Duration(milliseconds: 420), () {
      if (mounted &&
          sequence == _jumpSerial &&
          !_controller.isDisposed &&
          !_care.isDisposed) {
        setState(() => jumping = false);
      }
    });
  }

  CareLease? _react(
    String mood,
    String effect, {
    int durationMs = 1450,
    String heldItem = '',
    CareLease? lease,
  }) {
    final operation = lease ?? _startCare(_reactionAction);
    if (operation == null || !operation.isCurrent) return null;
    setState(() {
      petMood = mood;
      petEffect = effect;
      petHeldItem = heldItem;
    });
    operation.scheduleEnd(Duration(milliseconds: durationMs), onElapsed: () {
      if (mounted) {
        setState(() {
          petMood = 'normal';
          petEffect = '';
          petHeldItem = '';
        });
      }
    });
    return operation;
  }

  void reactToTap() {
    final lease = _startCare(_tapAction);
    if (lease == null) return;
    if (!lease.complete(commit: _controller.tapPet)) {
      lease.cancel();
      return;
    }
    setState(() => message = PetReaction.tapMessage(friendship));
    _tapExpressionCount += 1;
    final expression = FuwamaruExpressions.forTap(_tapExpressionCount);
    final effect = switch (expression) {
      'shy' => '💕',
      'surprised' => '✨',
      _ => '💖',
    };
    _react(expression, effect, lease: lease);
    _jump();
  }

  void reactToPetting() {
    final lease = _startCare(_petAction);
    if (lease == null) return;
    if (!lease.complete(commit: _controller.pet)) {
      lease.cancel();
      return;
    }
    final reaction = _pettingReactions.next();
    setState(() => message = reaction.message);
    _react(reaction.mood, '💕',
        lease: lease, durationMs: PettingReaction.duration.inMilliseconds);
  }

  Set<int> _cleared(String topic) => _appState.clearedFor(topic);
  int _reward(String topic, int level) => _controller.rewardFor(topic, level);
  int _rewardFor(int level) => _reward('かず', level);

  void _recordActivity(LearningSession session, int mistakes, int hints) {
    _controller.recordActivity(session, mistakes, hints);
  }

  void _openParentReport() {
    if (_care.isModalActive) return;
    _showStateDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('保護者向け まなびレポート'),
        content: SizedBox(
          width: 510,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('分野ごとの学習進捗',
                    style:
                        TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                for (final topic in LearningReport.topics) ...[
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(topic, style: const TextStyle(fontSize: 17)),
                        Text('${_cleared(topic).length}/3 レベル',
                            style: const TextStyle(fontSize: 16)),
                      ]),
                  const SizedBox(height: 5),
                  LinearProgressIndicator(
                      value: _cleared(topic).length / 3, minHeight: 9),
                  const SizedBox(height: 12),
                ],
                Text(
                    '合計 ${LearningReport.totalCleared([
                          for (final topic in LearningReport.topics)
                            _cleared(topic).length
                        ])} / ${LearningReport.topics.length * 3} レベル',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(height: 26),
                const Text('Prototype 10以降のクリア記録',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (final topic in LearningReport.topics)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(topic),
                          Text('${sessionCompletions[topic] ?? 0} 回'),
                        ]),
                  ),
                const SizedBox(height: 12),
                const Text('Prototype 11以降の学習サポート記録',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                for (final topic in LearningReport.topics)
                  Text(
                      '$topic：再選択 ${v11Mistakes[topic] ?? 0} 回 / ヒント ${v11Hints[topic] ?? 0} 回'),
                const SizedBox(height: 10),
                Text(latestTopic == null
                    ? '最近の記録：まだありません'
                    : '最近の記録：$latestTopic（${LearningReport.formatDate(latestActivity)}）'),
                const SizedBox(height: 12),
                const Text(
                    '※ レベルのクリア状況は従来のデータを含みます。回数と最近の記録はPrototype 10以降の完了分のみです。正答率や学習能力を評価するものではありません。',
                    style: TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('とじる'))
        ],
      ),
    );
  }

  void openLearning() {
    if (_care.isModalActive) return;
    if (!_canInteract) return;
    _react('thinking', '💭', durationMs: 2400);
    _showStateDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('なにを まなぶ？'),
        content: SizedBox(
          width: 510,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _progressSummary(),
              const SizedBox(height: 12),
              _subjectButton('🍎 かずを まなぼう', 'りんごを かぞえる', 'かず', dialogContext),
              const SizedBox(height: 8),
              _subjectButton(
                  '🔶 かたちを まなぼう', 'まる・さんかく・しかく', 'かたち', dialogContext),
              const SizedBox(height: 8),
              _subjectButton(
                  '🧺 なかまわけを しよう', 'いろや かたちで わける', 'なかまわけ', dialogContext),
              const SizedBox(height: 8),
              _subjectButton(
                  '🌷 おはなを ならべよう', 'つぎに くる おはな', 'ならびかた', dialogContext),
              const SizedBox(height: 8),
              _subjectButton('🔤 もじを まなぼう', 'あ行から わ行まで', 'もじ', dialogContext),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('おへやへ'))
        ],
      ),
    );
  }

  Widget _progressSummary() {
    const topics = LearningReport.topics;
    final total =
        topics.fold<int>(0, (sum, topic) => sum + _cleared(topic).length);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('まなびの きろく　$total / ${LearningReport.topics.length * 3} ★',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        for (final topic in topics)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(topic, style: const TextStyle(fontSize: 15)),
                  Text('${_cleared(topic).length} / 3',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                ]),
          ),
      ]),
    );
  }

  Widget _subjectButton(String title, String detail, String topic,
          BuildContext dialogContext) =>
      SizedBox(
        width: double.infinity,
        height: 76,
        child: FilledButton.tonal(
          onPressed: () {
            Navigator.pop(dialogContext);
            _openLevelSelection(topic);
          },
          child: Row(children: [
            Expanded(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title, style: const TextStyle(fontSize: 19)),
                  Text(detail, style: const TextStyle(fontSize: 14)),
                ])),
            Text('${_cleared(topic).length}/3',
                style: const TextStyle(fontSize: 17)),
          ]),
        ),
      );

  String _levelTitle(String topic, int level) => switch (topic) {
        'かず' => level == 1
            ? '1〜3'
            : level == 2
                ? '1〜5'
                : '1〜10',
        'かたち' => level == 1
            ? 'かたち'
            : level == 2
                ? 'いろと かたち'
                : 'おおきさ',
        'なかまわけ' => level == 1
            ? 'いろ'
            : level == 2
                ? 'かたち'
                : 'いろと かたち',
        'もじ' => level == 1
            ? 'おとを きいて えらぼう'
            : level == 2
                ? 'はじめの もじ'
                : 'もじを いれよう',
        _ => level == 1
            ? 'AB'
            : level == 2
                ? 'AAB・ABB'
                : 'ABC',
      };

  void _openLevelSelection(String topic) {
    _showStateDialog(
      context: context,
      builder: (dialogContext) {
        final cleared = _cleared(topic);
        return AlertDialog(
          title: Text('$topicを まなぼう'),
          content: SizedBox(
            width: 450,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('すきな レベルを えらんでね', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 12),
              for (var level = 1; level <= 3; level++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: SizedBox(
                    width: double.infinity,
                    height: 70,
                    child: FilledButton.tonal(
                      onPressed: level > 1 && !cleared.contains(level - 1)
                          ? null
                          : () {
                              Navigator.pop(dialogContext);
                              if (topic == 'かず') {
                                openCountingGame(level);
                              } else if (topic == 'かたち') {
                                openShapeGame(level);
                              } else if (topic == 'もじ') {
                                if (level == 1) {
                                  _openKanaRows();
                                } else {
                                  openHiraganaGame(level);
                                }
                              } else {
                                openChoiceGame(topic, level);
                              }
                            },
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                                child: Text(
                                    'LV$level  ${_levelTitle(topic, level)}',
                                    style: const TextStyle(fontSize: 18))),
                            Text(
                                level > 1 && !cleared.contains(level - 1)
                                    ? '🔒'
                                    : '${cleared.contains(level) ? '✓  ' : '★  '}🪙${_reward(topic, level)}',
                                style: const TextStyle(fontSize: 16)),
                          ]),
                    ),
                  ),
                ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  openLearning();
                },
                child: const Text('もどる'))
          ],
        );
      },
    );
  }

  void _complete(LearningSession session) {
    final result = _controller.completeLearning(session);
    if (result == null) return;
    final topic = session.topic, level = session.level;
    setState(() => message = '$topic LV$level できたね！ 🪙 ${result.amount} コイン！');
    _react('happy', '✨');
    _jump();
    _showReward(result.amount, level,
        subject: topic, firstClear: result.firstClear);
  }

  void openShapeGame(int level) {
    final session = _beginLearning('かたち', level);
    if (session == null) return;
    _showStateDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ShapeGameDialog(
        level: level,
        reward: _reward('かたち', level),
        onCompleted: () => _complete(session),
        onActivity: (mistakes, hints) =>
            _recordActivity(session, mistakes, hints),
      ),
    ).whenComplete(() => _closeSession(session));
  }

  void openChoiceGame(String topic, int level) {
    final session = _beginLearning(topic, level);
    if (session == null) return;
    _showStateDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => LearningChoiceGameDialog(
        topic: topic == 'なかまわけ' ? LearningTopic.sorting : LearningTopic.pattern,
        level: level,
        reward: _reward(topic, level),
        onCompleted: () => _complete(session),
        onActivity: (mistakes, hints) =>
            _recordActivity(session, mistakes, hints),
      ),
    ).whenComplete(() => _closeSession(session));
  }

  int _kanaRowReward(int row) => _controller.rowReward(row);

  void _openKanaRows() {
    _showStateDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('もじ LV1　ぎょうを えらぼう'),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('ひとつ できたら つぎの ぎょうへ！'),
                const SizedBox(height: 12),
                for (var row = 0;
                    row < HiraganaQuestionFactory.rows.length;
                    row++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: FilledButton.tonal(
                        onPressed: row > 0 && !kanaClearedRows.contains(row - 1)
                            ? null
                            : () {
                                Navigator.pop(dialogContext);
                                openHiraganaGame(1, rowIndex: row);
                              },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(HiraganaQuestionFactory.rowNames[row],
                                style: const TextStyle(fontSize: 19)),
                            Text(row > 0 && !kanaClearedRows.contains(row - 1)
                                ? '🔒'
                                : '${kanaClearedRows.contains(row) ? '✓ ' : ''}🪙${_kanaRowReward(row)}'),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('もどる')),
        ],
      ),
    );
  }

  void _recordKanaLetter(LearningSession session, String kana, bool firstTry,
      bool usedHint, int answerId) {
    _controller.recordKanaAnswer(session, kana, firstTry, usedHint,
        answerId: answerId);
  }

  void _completeKanaRow(LearningSession session) {
    final result = _controller.completeLearning(session);
    if (result == null) return;
    final row = session.row!;
    final amount = result.amount, firstRowClear = result.firstClear;
    setState(() => message =
        '${HiraganaQuestionFactory.rowNames[row]} できたね！ 🪙 $amount コイン！');
    _react('happy', '✨');
    _jump();
    _showStateDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(firstRowClear ? '🌟 はじめての クリア！' : '🎉 また できたね！'),
        content: Text(
          '${HiraganaQuestionFactory.rowNames[row]} クリア！\n'
          '🪙 ＋$amount コイン',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('おへやへ')),
          FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _openKanaRows();
              },
              child: const Text('つぎの ぎょうへ')),
        ],
      ),
    );
  }

  void openHiraganaGame(int level, {int rowIndex = 0}) {
    final session =
        _beginLearning('もじ', level, row: level == 1 ? rowIndex : null);
    if (session == null) return;
    var answerId = 0;
    _showStateDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => HiraganaGameDialog(
        level: level,
        rowIndex: rowIndex,
        reward: level == 1 ? _kanaRowReward(rowIndex) : _reward('もじ', level),
        onCompleted: () =>
            level == 1 ? _completeKanaRow(session) : _complete(session),
        onActivity: (mistakes, hints) =>
            _recordActivity(session, mistakes, hints),
        onLetterResult: (kana, firstTry, usedHint) =>
            _recordKanaLetter(session, kana, firstTry, usedHint, answerId++),
      ),
    ).whenComplete(() => _closeSession(session));
  }

  void openCountingGame(int level) {
    final session = _beginLearning('かず', level);
    if (session == null) return;
    final maxCount = level == 1
        ? 3
        : level == 2
            ? 5
            : 10;
    final target = _countRotation.next(
      () => _random.nextInt(maxCount) + 1,
      (value) => 'count:$level:$value',
    );
    final available = max(
        target + 2,
        level == 1
            ? 5
            : level == 2
                ? 7
                : 12);
    final selected = <int>{};
    var hint = false;
    var hintCounted = false;
    var hintUses = 0;
    var completing = false;

    _showStateDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text('かず LV$level　りんごを $targetこ えらぼう'),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('タップして えらんでね', style: TextStyle(fontSize: 18)),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(available, (index) {
                    final active = selected.contains(index);
                    return Semantics(
                      label: 'りんご ${index + 1} ${active ? '選択中' : '未選択'}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => update(() {
                          if (active) {
                            selected.remove(index);
                          } else if (selected.length < target) {
                            selected.add(index);
                          }
                        }),
                        child: Container(
                          width: 70,
                          height: 76,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color:
                                active ? const Color(0xFFFFE0A3) : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: active
                                    ? const Color(0xFFEA9E35)
                                    : const Color(0xFFE8D9BE),
                                width: 3),
                          ),
                          child: Text(active ? '✅' : '🍎',
                              style: const TextStyle(fontSize: 35)),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Text('${selected.length} / $target',
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.bold)),
                if (hint)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(children: [
                      const Text('ひとつずつ かぞえて みよう！',
                          style: TextStyle(fontSize: 17)),
                      Text(
                          List.generate(target, (i) => '${i + 1}')
                              .join('  ・  '),
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                const SizedBox(height: 4),
                Text('クリアでもらえる：🪙 ${_rewardFor(level)}',
                    style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => update(() {
                      selected.clear();
                      hint = false;
                    }),
                child: const Text('やりなおす')),
            TextButton(
                onPressed: () => update(() {
                      hint = true;
                      if (!hintCounted) {
                        hintUses++;
                        hintCounted = true;
                      }
                    }),
                child: const Text('ヒント')),
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('もどる')),
            FilledButton(
              onPressed: selected.length == target && !completing
                  ? () {
                      completing = true;
                      Navigator.pop(dialogContext);
                      _recordActivity(session, 0, hintUses);
                      final result = _controller.completeLearning(session);
                      if (result == null) return;
                      final firstClear = result.firstClear,
                          reward = result.amount;
                      setState(() => message = 'できたね！ 🪙 $reward コイン もらったよ！');
                      _react('happy', '🌟');
                      _jump();
                      _showReward(reward, level, firstClear: firstClear);
                    }
                  : null,
              child: const Text('できた！'),
            ),
          ],
        ),
      ),
    ).whenComplete(() => _closeSession(session));
  }

  void _showReward(int reward, int level,
      {String subject = 'かず', bool firstClear = false}) {
    final unlock = firstClear && level < 3;
    _showStateDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(firstClear ? '🌟 はじめての クリア！' : '🎉 また できたね！'),
        content: SizedBox(
          width: 430,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🎊', style: TextStyle(fontSize: 65)),
            const SizedBox(height: 8),
            Text('$subject  LV$level  クリア！',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEC2),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text('🪙 ＋$reward コイン',
                  style: const TextStyle(
                      fontSize: 25, fontWeight: FontWeight.bold)),
            ),
            if (unlock) ...[
              const SizedBox(height: 16),
              Text('🔓 LV${level + 1} が あいたよ！',
                  style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 10),
            const Text('ふわまるも よろこんでいるよ！', style: TextStyle(fontSize: 17)),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('おへやへ')),
          FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _openLevelSelection(subject);
              },
              child: const Text('つぎも まなぶ')),
        ],
      ),
    );
  }

  bool _owned(String id) => _controller.owned(id);

  void _buy(PetItem item, StateSetter refresh) {
    if (!_controller.purchase(item.id)) return;
    setState(() => message = '${item.name}を かったよ！');
    refresh(() {});
  }

  void openShop() {
    if (_care.isModalActive) return;
    if (!_canInteract) return;
    _showStateDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('🛍️ ふわまるの おみせ'),
          content: SizedBox(
            width: 490,
            height: 430,
            child: Column(children: [
              Text('🪙 $coins コイン', style: const TextStyle(fontSize: 23)),
              const SizedBox(height: 10),
              Expanded(
                  child: ListView(children: [
                for (final item in PetCatalog.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Text(item.emoji, style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(item.name,
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.bold)),
                            Text(item.description,
                                style: const TextStyle(fontSize: 12)),
                          ])),
                      FilledButton(
                        onPressed: coins >= item.price &&
                                !(item.permanent && _owned(item.id))
                            ? () => _buy(item, refresh)
                            : null,
                        child: Text(item.permanent && _owned(item.id)
                            ? 'もってる'
                            : '🪙 ${item.price}'),
                      ),
                    ]),
                  ),
              ])),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('おへやへ'))
          ],
        ),
      ),
    );
  }

  void playBall() => _playToy('ball');

  void _playToy(String toy) {
    if (!_canInteract || !_care.canStart(_toyAction)) return;
    if (!_owned(toy)) {
      setState(() => message = 'おもちゃは おみせで かえるよ！');
      return;
    }
    final lease = _startCare(_toyAction);
    if (lease == null) return;
    if (!lease.complete(commit: () => _controller.playToy(toy))) {
      lease.cancel();
      return;
    }
    setState(() => message = PetReaction.toyMessage(toy, friendship));
    _react('happy', PetReaction.toyEffect(toy), lease: lease);
    _jump();
  }

  void openToys() {
    if (!_canInteract) return;
    if (!_care.canStart(_toyAction)) return;
    _showStateDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
              title: const Text('🧸 なにで あそぶ？'),
              content: SizedBox(
                  width: 350,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _bigAction('⚽ ボールで あそぶ', hasBall, () {
                      Navigator.pop(dialogContext);
                      _playToy('ball');
                    }),
                    const SizedBox(height: 10),
                    _bigAction('🧸 くまさんと あそぶ', hasTeddy, () {
                      Navigator.pop(dialogContext);
                      _playToy('teddy');
                    }),
                  ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('もどる'))
              ],
            ));
  }

  Widget _bigAction(String title, bool enabled, VoidCallback action) =>
      SizedBox(
          width: double.infinity,
          height: 65,
          child: FilledButton.tonal(
              onPressed: enabled ? action : null,
              child: Text(enabled ? title : '$title（おみせで かえるよ）',
                  style: const TextStyle(fontSize: 16))));

  void openRoom() {
    if (_care.isModalActive) return;
    if (!_canInteract) return;
    _showStateDialog(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
              builder: (context, refresh) => AlertDialog(
                title: const Text('🏡 おへやを かざろう'),
                content: SizedBox(
                    width: 400,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('かざりを タップして きりかえよう',
                          style: TextStyle(fontSize: 16)),
                      const SizedBox(height: 12),
                      _roomToggle('🪴 おはな', hasPlant, plantPlaced, () {
                        if (!_controller.setRoomPlacement(
                            'plant', !plantPlaced)) {
                          return;
                        }
                        refresh(() {});
                      }),
                      _roomToggle('🧶 ラグ', hasRug, rugPlaced, () {
                        if (!_controller.setRoomPlacement('rug', !rugPlaced)) {
                          return;
                        }
                        refresh(() {});
                      }),
                      _roomToggle('💡 ランプ', hasLamp, lampPlaced, () {
                        if (!_controller.setRoomPlacement(
                            'lamp', !lampPlaced)) {
                          return;
                        }
                        refresh(() {});
                      }),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('おへやへ'))
                ],
              ),
            ));
  }

  Widget _roomToggle(
          String title, bool owned, bool placed, VoidCallback onTap) =>
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: SizedBox(
              width: double.infinity,
              height: 58,
              child: FilledButton.tonal(
                  onPressed: owned ? onTap : null,
                  child: Text(
                      !owned
                          ? '$title（まだ もってないよ）'
                          : '$title  ${placed ? '✓ かざってる' : 'かざる'}',
                      style: const TextStyle(fontSize: 17)))));

  Future<void> openBath() async {
    final lease = _startCare(_bathAction);
    if (lease == null) return;
    final session = _beginCare('bathing');
    if (session == null) {
      lease.cancel();
      return;
    }
    ModalRoute<dynamic>? route;
    lease.onRelease(() {
      _closeSession(session);
      if (!_homeDisposing &&
          mounted &&
          route?.isCurrent == true &&
          (lease.endReason == CareEndReason.cancelled ||
              lease.endReason == CareEndReason.disposed)) {
        route?.navigator?.removeRoute(route!);
      }
    });
    _cancelJump();
    setState(() {
      petMood = 'normal';
      petEffect = '';
      petHeldItem = '';
      jumping = false;
      message = 'おふろで きれいにしよう！';
    });
    try {
      await _showStateDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          route = ModalRoute.of(context);
          return BathingDialog(
              onCompleted: () => _completeBath(lease, session));
        },
      );
    } finally {
      if (lease.isCompleted) {
        lease.end();
      } else {
        lease.cancel();
      }
      if (mounted && _care.isLatestEnded(lease)) {
        setState(() => message =
            lease.isCompleted ? 'ぴかぴか！ おふろ きもちよかったよ！' : 'また いっしょに おふろに はいろうね！');
        if (lease.isCompleted) _react('happy', '✨');
      }
    }
  }

  void _completeBath(CareLease lease, CareSession session) {
    if (!_canInteract) return;
    lease.complete(commit: () => _controller.completeBath(session));
  }

  Future<void> openNap() async {
    final lease = _startCare(_napAction);
    if (lease == null) return;
    final session = _beginCare('napping');
    if (session == null) {
      lease.cancel();
      return;
    }
    ModalRoute<dynamic>? route;
    lease.onRelease(() {
      _closeSession(session);
      if (!_homeDisposing &&
          mounted &&
          route?.isCurrent == true &&
          (lease.endReason == CareEndReason.cancelled ||
              lease.endReason == CareEndReason.disposed)) {
        route?.navigator?.removeRoute(route!);
      }
    });
    _cancelJump();
    setState(() {
      petMood = 'normal';
      petEffect = '';
      petHeldItem = '';
      jumping = false;
      message = 'ふわまると のんびり おひるねしよう！';
    });
    try {
      await _showStateDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          route = ModalRoute.of(context);
          return NapDialog(
              reactions: _napWakeReactions,
              onCompleted: (message) => _completeNap(lease, session, message));
        },
      );
    } finally {
      if (lease.isCompleted) {
        lease.end();
      } else {
        lease.cancel();
      }
      if (mounted && _care.isLatestEnded(lease)) {
        if (!lease.isCompleted) setState(() => message = 'また のんびり おひるねしようね！');
        if (lease.isCompleted) _react('happy', '✨');
      }
    }
  }

  void _completeNap(CareLease lease, CareSession session, String wakeMessage) {
    if (!_canInteract) return;
    if (lease.complete(commit: () => _controller.completeNap(session))) {
      setState(() => message = wakeMessage);
    }
  }

  void openCare() {
    if (!_canInteract) return;
    if (_care.isModalActive) return;
    _showStateDialog(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
              builder: (context, refresh) => AlertDialog(
                title: const Text('🍽️ ふわまるの おせわ'),
                content: SizedBox(
                    width: 360,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      _careRow('🍎 りんご', apples, 'apple', dialogContext),
                      _careRow(
                          '🍓 いちご', strawberries, 'strawberry', dialogContext),
                      _careRow('🍰 ケーキ', cakes, 'cake', dialogContext),
                      const Divider(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 62,
                        child: FilledButton.tonal(
                          onPressed: !_care.canStart(_bathAction)
                              ? null
                              : () {
                                  Navigator.pop(dialogContext);
                                  openBath();
                                },
                          child: const Text('🛁 おふろ（むりょう）',
                              style: TextStyle(fontSize: 20)),
                        ),
                      ),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('もどる'))
                ],
              ),
            ));
  }

  Widget _careRow(
          String label, int count, String id, BuildContext dialogContext) =>
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: SizedBox(
              height: 62,
              width: double.infinity,
              child: FilledButton.tonal(
                  onPressed: count > 0
                      ? () {
                          Navigator.pop(dialogContext);
                          _feedItem(id);
                        }
                      : null,
                  child: Text('$label　× $count',
                      style: const TextStyle(fontSize: 20)))));

  void _feedItem(String id) {
    if (!_canInteract || !_care.canStart(_feedingAction)) return;
    if ((id == 'apple' && apples <= 0) ||
        (id == 'strawberry' && strawberries <= 0) ||
        (id == 'cake' && cakes <= 0)) {
      return;
    }
    final lease = _startCare(_feedingAction);
    if (lease == null) return;
    if (!lease.complete(commit: () => _controller.feed(id))) {
      lease.cancel();
      return;
    }
    setState(() => message = PetReaction.foodMessage(id, friendship));
    _react('eating', PetReaction.foodEffect(id),
        lease: lease, heldItem: id, durationMs: 2400);
    _jump();
  }

  void feed() => openCare();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _cream,
        body: SafeArea(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(children: [
                          HomeHeader(
                            coins: coins,
                            apples: apples,
                            friendship: friendship,
                            friendshipLabel:
                                PetCatalog.friendshipStage(friendship),
                            ink: _ink,
                            onParentReport: _openParentReport,
                          ),
                          const SizedBox(height: 16),
                          HomeRoom(
                            friendship: friendship,
                            friendshipLabel:
                                PetCatalog.friendshipStage(friendship),
                            hasPlant: hasPlant,
                            plantPlaced: plantPlaced,
                            hasRug: hasRug,
                            rugPlaced: rugPlaced,
                            hasLamp: hasLamp,
                            lampPlaced: lampPlaced,
                            jumping: jumping,
                            mood: petMood,
                            effect: petEffect,
                            heldItem: petHeldItem,
                            message: message,
                            pettingEnabled:
                                _canInteract && _care.canStart(_petAction),
                            onTap: reactToTap,
                            onPet: reactToPetting,
                          ),
                          const SizedBox(height: 20),
                          HomeMenu(
                            ink: _ink,
                            onLearning: openLearning,
                            onCare: feed,
                            onNap: openNap,
                            onShop: openShop,
                            onToys: openToys,
                            onRoom: openRoom,
                            napEnabled:
                                _canInteract && _care.canStart(_napAction),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
        ),
      );
}
