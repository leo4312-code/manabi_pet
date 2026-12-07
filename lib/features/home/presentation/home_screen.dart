import '../../learning/english/english_questions.dart';
import '../../care/feeding/food_request_bubble.dart';
import '../../entitlements/full_unlock_dialog.dart';
import '../../learning/presentation/parent_learning_report.dart';
import '../application/free_roaming_controller.dart';
import '../room_layout.dart';
import 'widgets/room_decoration_panel.dart';
import '../../../widgets/activity_surface.dart';
import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import '../../audio/audio_settings_panel.dart';
import 'dart:async';
import 'package:manabi_pet/app/care_feature_registry.dart';
import 'package:manabi_pet/core/model/app_state.dart';
import 'package:manabi_pet/features/care/care_feature.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/persistence/app_store.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/games/shape_game.dart';
import 'package:manabi_pet/games/shape_questions.dart';
import 'package:manabi_pet/games/learning_choice_game.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/services/pet_catalog.dart';
import 'package:manabi_pet/services/growth_reaction.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'package:manabi_pet/services/learning_report.dart';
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
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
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
  final _learningQuestions = LearningQuestionFactory();
  final _shapeQuestions = ShapeQuestionFactory();
  final _kanaFactory = HiraganaQuestionFactory();

  bool jumping = false;
  String petMood = 'normal';
  String petEffect = '';
  String petHeldItem = '';
  int _jumpSerial = 0;
  Timer? _jumpTimer;
  static const _reactionAction = CareAction('reaction', CarePolicy.incidental);
  (int, GrowthReaction)? _growthMotion;
  late final CareFeatureRegistry careFeatures;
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
    careFeatures = CareFeatureRegistry(CareContext(
      controller: _controller,
      coordinator: _care,
      context: () => context,
      canInteract: () => _canInteract,
      isMounted: () => mounted,
      isDisposing: () => _homeDisposing,
      begin: _startCare,
      showDialog: _showStateDialog,
      resetPresentation: _resetCarePresentation,
      setMessage: (value) => setState(() => message = value),
      react: _react,
      jump: _jump,
      animateReaction: _animateGrowthReaction,
    ));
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
    if (!_canInteract || !_controller.entitlements.allowsCare(action.id)) {
      return null;
    }
    final lease = _care.begin(action);
    if (lease != null) {
      _ownedLeases.add(lease);
      lease.onRelease(() => _ownedLeases.remove(lease));
    }
    return lease;
  }

  void _resetCarePresentation(String value) {
    _cancelJump();
    setState(() {
      petMood = 'normal';
      petEffect = '';
      petHeldItem = '';
      jumping = false;
      message = value;
    });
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
    bool learning = false,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      routeSettings:
          learning ? const RouteSettings(name: learningAudioRoute) : null,
      builder: (dialogContext) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => builder(context),
      ),
    );
  }

  LearningSession? _beginLearning(String topic, int level, {int? row}) {
    if (!mounted) return null;
    final session = _controller.beginLearning(topic, level, row: row);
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

  void _animateGrowthReaction(CareLease lease, GrowthReaction reaction) {
    if (!lease.isCurrent) return;
    final motion = (lease.id, reaction);
    setState(() => _growthMotion = motion);
    lease.onRelease(() {
      if (mounted && !_homeDisposing && _growthMotion == motion) {
        setState(() => _growthMotion = null);
      }
    });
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

  Set<int> _cleared(String topic) => _appState.clearedFor(topic);
  int _reward(String topic, int level) => _controller.rewardFor(topic, level);

  void _recordActivity(LearningSession session, int mistakes, int hints) {
    _controller.recordActivity(session, mistakes, hints);
  }

  void _openParentReport() {
    if (_care.isModalActive) return;
    _showStateDialog(
      context: context,
      builder: (dialogContext) => ParentLearningReport(
        data: _appState,
        fullAccess: _controller.entitlements.isFull,
        onFullEdition: () => showDialog<void>(
          context: dialogContext,
          builder: (_) =>
              FullUnlockDialog(entitlements: _controller.entitlements),
        ),
        onAudioSettings: () {
          AudioScope.cue(dialogContext, SoundCue.tap);
          showDialog<void>(
            context: dialogContext,
            builder: (_) => AudioSettingsPanel(controller: _controller),
          );
        },
      ),
    );
  }

  Future<EnglishQuestions>? _englishQuestions;

  void openLearning() {
    if (_care.isModalActive) return;
    if (!_canInteract) return;
    _react('thinking', '💭', durationMs: 2400);
    _showStateDialog(
      learning: true,
      context: context,
      builder: (dialogContext) => ActivityDialog(
        palette: ActivityPalette.learning,
        headerArt: 'assets/backgrounds/study_room.jpg',
        title: const Text('なにを まなぶ？'),
        content: SizedBox(
          width: 510,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _progressSummary(),
              const SizedBox(height: 12),
              _subjectButton('🍎 かずを まなぼう', 'かぞえる・くらべる', 'かず', dialogContext),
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
              const SizedBox(height: 8),
              _subjectButton(
                  '🔠 えいごを まなぼう', 'アルファベット・えいごの ことば', 'えいご', dialogContext),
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
        child: FilledButton.tonal(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 76)),
          onPressed: () {
            Navigator.pop(dialogContext);
            _openLevelSelection(topic);
          },
          child: Row(children: [
            Expanded(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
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
        'かず' => ['1〜5', '1〜10・くらべる', 'ふえる・へる'][level - 1],
        'かたち' => ['かたち', 'おおきさ・むき', 'かたちの くみあわせ'][level - 1],
        'なかまわけ' => ['おなじ なかま', 'いろ・かたち・つかいかた', 'なかまはずれ・くみあわせ'][level - 1],
        'えいご' => ['アルファベット', 'みぢかな ことば', 'もっと ことば'][level - 1],
        'もじ' => ['もじと おと', 'おとを きいて えらぼう', 'にている もじ・ふくしゅう'][level - 1],
        _ => ['2〜3この ならび', '4〜5この きまり', 'きまりの つづき'][level - 1],
      };

  void _openLevelSelection(String topic) {
    _showStateDialog(
      learning: true,
      context: context,
      builder: (dialogContext) {
        final cleared = _cleared(topic);
        return ActivityDialog(
          palette: ActivityPalette.learning,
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
                      onPressed:
                          !_controller.entitlements.allowsLearning(level) ||
                                  (level > 1 && !cleared.contains(level - 1))
                              ? null
                              : () {
                                  Navigator.pop(dialogContext);
                                  if (topic == 'かず') {
                                    openCountingGame(level);
                                  } else if (topic == 'かたち') {
                                    openShapeGame(level);
                                  } else if (topic == 'もじ') {
                                    _openKanaRows(level: level);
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
                                !_controller.entitlements.allowsLearning(level)
                                    ? '🔒 完全版'
                                    : level > 1 && !cleared.contains(level - 1)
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
            if (topic == 'えいご')
              const Text('イラスト：Twemoji（CC BY 4.0）',
                  style: TextStyle(fontSize: 12)),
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
      learning: true,
      context: context,
      barrierDismissible: false,
      builder: (_) => ShapeGameDialog(
        factory: _shapeQuestions,
        level: level,
        reward: _reward('かたち', level),
        onCompleted: () => _complete(session),
        onAnswer: (question, correct) =>
            _controller.recordLearningAnswer(session, question, correct),
        onActivity: (mistakes, hints) =>
            _recordActivity(session, mistakes, hints),
      ),
    ).whenComplete(() => _closeSession(session));
  }

  void openChoiceGame(String topic, int level) {
    if (topic == 'えいご') {
      openEnglishGame(level);
      return;
    }
    final session = _beginLearning(topic, level);
    if (session == null) return;
    _showStateDialog(
      learning: true,
      context: context,
      barrierDismissible: false,
      builder: (_) => LearningChoiceGameDialog(
        topic: switch (topic) {
          'かず' => LearningTopic.counting,
          'なかまわけ' => LearningTopic.sorting,
          _ => LearningTopic.pattern,
        },
        factory: _learningQuestions,
        level: level,
        reward: _reward(topic, level),
        onCompleted: () => _complete(session),
        onAnswer: (question, correct) =>
            _controller.recordLearningAnswer(session, question, correct),
        onActivity: (mistakes, hints) =>
            _recordActivity(session, mistakes, hints),
      ),
    ).whenComplete(() => _closeSession(session));
  }

  void openEnglishGame(int level) {
    final session = _beginLearning('えいご', level);
    if (session == null) return;
    final catalog = _englishQuestions ??=
        EnglishQuestions.load(DefaultAssetBundle.of(context));
    _showStateDialog(
      learning: true,
      context: context,
      barrierDismissible: false,
      builder: (_) => FutureBuilder<EnglishQuestions>(
        future: catalog,
        builder: (context, snapshot) {
          if (snapshot.data case final questions?) {
            return LearningChoiceGameDialog.english(
              level: level,
              reward: _reward('えいご', level),
              questionProvider: () => questions.next(level),
              onCompleted: () => _complete(session),
              onAnswer: (question, correct) =>
                  _controller.recordLearningAnswer(session, question, correct),
              onActivity: (mistakes, hints) =>
                  _recordActivity(session, mistakes, hints),
            );
          }
          return ActivityDialog(
            palette: ActivityPalette.learning,
            title: const Text('えいご'),
            content: snapshot.hasError
                ? const Text('もんだいが よみこめなかったよ')
                : const Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: CircularProgressIndicator()),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('もどる')),
            ],
          );
        },
      ),
    ).whenComplete(() => _closeSession(session));
  }

  int _kanaRowReward(int row) => _controller.rowReward(row);

  void _openKanaRows({int level = 1}) {
    if (!_controller.entitlements.allowsLearning(level)) return;
    _showStateDialog(
      learning: true,
      context: context,
      builder: (dialogContext) => ActivityDialog(
        palette: ActivityPalette.learning,
        title: Text('もじ LV$level　ぎょうを えらぼう'),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(level > 1
                    ? 'すきな ぎょうで れんしゅうしよう！'
                    : _controller.entitlements.isFull
                        ? 'ひとつ できたら つぎの ぎょうへ！'
                        : 'あぎょうを れんしゅう できるよ。'),
                const SizedBox(height: 12),
                if (level > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        openHiraganaGame(level);
                      },
                      child: const Text('ぜんぶの もじ'),
                    ),
                  ),
                for (var row = 0;
                    row < HiraganaQuestionFactory.rows.length;
                    row++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: FilledButton.tonal(
                        onPressed: !_controller.entitlements
                                    .allowsLearning(level, kanaRow: row) ||
                                (level == 1 &&
                                    row > 0 &&
                                    !kanaClearedRows.contains(row - 1))
                            ? null
                            : () {
                                Navigator.pop(dialogContext);
                                openHiraganaGame(level, rowIndex: row);
                              },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(HiraganaQuestionFactory.rowNames[row],
                                style: const TextStyle(fontSize: 19)),
                            Text(!_controller.entitlements
                                    .allowsLearning(level, kanaRow: row)
                                ? '🔒 完全版'
                                : level == 1 &&
                                        row > 0 &&
                                        !kanaClearedRows.contains(row - 1)
                                    ? '🔒'
                                    : level == 1
                                        ? '${kanaClearedRows.contains(row) ? '✓ ' : ''}🪙${_kanaRowReward(row)}'
                                        : '🪙${_reward('もじ', level)}'),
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
    AudioScope.cue(context, SoundCue.coin);
    final row = session.row!;
    final amount = result.amount, firstRowClear = result.firstClear;
    setState(() => message =
        '${HiraganaQuestionFactory.rowNames[row]} できたね！ 🪙 $amount コイン！');
    _react('happy', '✨');
    _jump();
    _showStateDialog(
      learning: true,
      context: context,
      builder: (dialogContext) => ActivityDialog(
        palette: ActivityPalette.learning,
        title: Text(firstRowClear ? '🌟 はじめての クリア！' : '🎉 また できたね！'),
        content: Text(
          '${HiraganaQuestionFactory.rowNames[row]} クリア！\n'
          '🪙 ＋$amount コイン',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('おへやへ')),
          if (_controller.entitlements.isFull)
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

  void openHiraganaGame(int level, {int? rowIndex}) {
    if (level == 1) rowIndex ??= 0;
    final session =
        _beginLearning('もじ', level, row: level == 1 ? rowIndex : null);
    if (session == null) return;
    var answerId = 0;
    var selectionId = 0;
    _showStateDialog(
      learning: true,
      context: context,
      barrierDismissible: false,
      builder: (_) => HiraganaGameDialog(
        level: level,
        rowIndex: rowIndex,
        progress: _appState,
        questionFactory: _kanaFactory,
        reward: level == 1 ? _kanaRowReward(rowIndex!) : _reward('もじ', level),
        onCompleted: () =>
            level == 1 ? _completeKanaRow(session) : _complete(session),
        onActivity: (mistakes, hints) =>
            _recordActivity(session, mistakes, hints),
        onLetterResult: (kana, firstTry, usedHint) =>
            _recordKanaLetter(session, kana, firstTry, usedHint, answerId++),
        onAnswer: (kana, question, correct) => _controller.recordKanaAttempt(
            session, kana, correct,
            answerId: selectionId++, question: question),
      ),
    ).whenComplete(() => _closeSession(session));
  }

  void openCountingGame(int level) => openChoiceGame('かず', level);

  void _showReward(int reward, int level,
      {String subject = 'かず', bool firstClear = false}) {
    AudioScope.cue(context, SoundCue.coin);
    final unlock = firstClear &&
        level < 3 &&
        _controller.entitlements.allowsLearning(level + 1);
    _showStateDialog(
      learning: true,
      context: context,
      builder: (dialogContext) => ActivityDialog(
        palette: ActivityPalette.learning,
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
    AudioScope.cue(context, SoundCue.purchase);
    setState(() => message = '${item.name}を かったよ！');
    refresh(() {});
  }

  void openShop() {
    if (_care.isModalActive) return;
    if (!_canInteract) return;
    _showStateDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => ActivityDialog(
          palette: ActivityPalette.shop,
          headerArt: 'assets/backgrounds/home_room.jpg',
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
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: ActivityPalette.shop.tint),
                    ),
                    child: Row(children: [
                      if (item.asset case final path?)
                        Image.asset(path,
                            width: 42,
                            height: 42,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true)
                      else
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
                                style: const TextStyle(fontSize: 14)),
                          ])),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: (!item.fullOnly ||
                                    _controller.entitlements.isFull) &&
                                coins >= item.price &&
                                !(item.permanent && _owned(item.id))
                            ? () => _buy(item, refresh)
                            : null,
                        child: Text(
                            item.fullOnly && !_controller.entitlements.isFull
                                ? '🔒 完全版'
                                : item.permanent && _owned(item.id)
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

  static const _decorateAction =
      CareAction('room-decoration', CarePolicy.exclusiveModal);

  bool get _decorating => _care.active?.action == _decorateAction;

  void openRoom() {
    final active = _care.active;
    if (!_canInteract ||
        ModalRoute.isCurrentOf(context) != true ||
        (active != null && active.action != FreeRoamingController.action)) {
      return;
    }
    _startCare(_decorateAction);
  }

  void _arrangeFurniture(RoomFurniture item, RoomSpot? spot) {
    if (_decorating) _controller.arrangeFurniture(item, spot);
  }

  void _positionPet(PetRoomPosition position) {
    if (_decorating) _controller.setPetRoomPosition(position);
  }

  void _finishDecorating() {
    if (_decorating) _care.active?.end();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_decorating,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _finishDecorating();
        },
        child: Scaffold(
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
                          padding: EdgeInsets.all(
                              constraints.maxWidth < 600 ? 12 : 20),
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
                              careCoordinator: _care,
                              roamingEnabled: _canInteract && !_decorating,
                              decorating: _decorating,
                              petPosition: _controller.entitlements.isFull
                                  ? _appState.petRoomPosition
                                  : PetRoomPosition.roaming,
                              // Leave vertical space for the header and menu.
                              maxSceneHeight: constraints.maxHeight * .50,
                              friendship: friendship,
                              friendshipLabel:
                                  PetCatalog.friendshipStage(friendship),
                              furniture: {
                                for (final item in RoomFurniture.values)
                                  if ((!item.expanded ||
                                          _controller.entitlements.isFull) &&
                                      _appState.roomSpot(item) != null)
                                    item,
                              },
                              alternateFurniture:
                                  _controller.entitlements.isFull
                                      ? _appState.alternateFurniture
                                      : const {},
                              jumping: jumping,
                              growthMotion: _growthMotion,
                              mood: petMood,
                              effect: petEffect,
                              heldItem: petHeldItem,
                              outfit: {
                                for (final entry in _appState.outfit.entries)
                                  if (_controller.entitlements
                                      .allowsAccessory(entry.value))
                                    entry.key: entry.value,
                              },
                              message: message,
                              wrapMessage: (label) => FoodRequestBubble(
                                controller: _controller,
                                visible: _canInteract &&
                                    ModalRoute.isCurrentOf(context) == true &&
                                    petMood == 'normal' &&
                                    !jumping,
                                isCareIdle: () => _care.active == null,
                                child: label,
                              ),
                              pettingEnabled: careFeatures.petting.enabled,
                              onTap: careFeatures.petting.tap,
                              onPet: careFeatures.petting.stroke,
                            ),
                            const SizedBox(height: 20),
                            if (_decorating)
                              RoomDecorationPanel(
                                data: _appState,
                                onArrange: _arrangeFurniture,
                                onPetPosition: _controller.entitlements.isFull
                                    ? _positionPet
                                    : null,
                                allowAlternate: _controller.entitlements.isFull,
                                onDone: _finishDecorating,
                              )
                            else
                              HomeMenu(
                                ink: _ink,
                                onLearning: openLearning,
                                onCare: careFeatures.openMenu,
                                nap: careFeatures.napping.shortcut,
                                onShop: openShop,
                                toys: careFeatures.playing.shortcut,
                                onRoom: openRoom,
                              ),
                          ]),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      );
}
