import 'dart:math';
import 'dart:convert';

import 'games/shape_game.dart';
import 'games/learning_choice_game.dart';
import 'games/hiragana_game.dart';
import 'services/reward_service.dart';
import 'services/pet_catalog.dart';
import 'services/pet_reaction.dart';
import 'services/pet_animation_gate.dart';
import 'services/fuwamaru_expressions.dart';
import 'services/learning_report.dart';
import 'services/question_rotation.dart';
import 'services/petting_service.dart';
import 'services/nap_session.dart';
import 'widgets/fuwamaru.dart';
import 'widgets/pet_interaction.dart';
import 'widgets/bathing_dialog.dart';
import 'widgets/nap_dialog.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const ManabiPetApp());

class ManabiPetApp extends StatelessWidget {
  const ManabiPetApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'まなびペット',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true, colorSchemeSeed: const Color(0xFF8CCFD3)),
        home: const HomeScreen(),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _cream = Color(0xFFFFF8EC);
  static const _ink = Color(0xFF514E4B);
  final _random = Random();
  final QuestionRotation _countRotation = QuestionRotation();
  final PettingReactions _pettingReactions = PettingReactions();

  int coins = 20;
  int friendship = 0;
  int apples = 1;
  int strawberries = 0;
  int cakes = 0;
  bool jumping = false;
  bool hasBall = false;
  bool hasPlant = false;
  bool hasTeddy = false;
  bool hasRug = false;
  bool hasLamp = false;
  bool plantPlaced = true;
  bool rugPlaced = false;
  bool lampPlaced = false;
  String petMood = 'normal';
  String petEffect = '';
  String petHeldItem = '';
  int _reactionSerial = 0;
  int _jumpSerial = 0;
  final PetAnimationGate _animationGate = PetAnimationGate();
  bool _bathingActive = false;
  bool _bathRewarded = false;
  final NapWakeReactions _napWakeReactions = NapWakeReactions();
  bool _nappingActive = false;
  bool _napRewarded = false;
  int _tapExpressionCount = 0;
  bool loading = true;
  String message = 'ふわまるを タップしたり なでたりしてね！';
  // Completion counts are collected from Prototype 10 onward only.
  final Map<String, int> sessionCompletions = {};
  // From Prototype 11 onward: completed sessions only, not historical inference.
  final Map<String, int> v11Mistakes = {};
  final Map<String, int> v11Hints = {};
  String? latestTopic;
  DateTime? latestActivity;

  // Cleared stages are persisted as keys 1..3. Review rewards remain available.
  final Set<int> clearedLevels = {};
  final Map<int, DateTime> lastCleared = {};
  final Set<int> shapeClearedLevels = {};
  final Map<int, DateTime> shapeLastCleared = {};
  final Set<int> sortingClearedLevels = {};
  final Map<int, DateTime> sortingLastCleared = {};
  final Set<int> patternClearedLevels = {};
  final Set<int> kanaClearedLevels = {};
  final Set<int> kanaClearedRows = {};
  final Map<int, DateTime> kanaRowLastCleared = {};
  // Per-kana quiz history, separate from the level-clear reward state.
  final Map<String, int> kanaAttempts = {};
  final Map<String, int> kanaFirstTryCorrect = {};
  final Map<String, int> kanaHintUses = {};
  final Map<int, DateTime> kanaLastCleared = {};
  final Map<int, DateTime> patternLastCleared = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }
    setState(() {
      coins = prefs.getInt('coins') ?? 20;
      friendship = prefs.getInt('friendship') ?? 0;
      apples = prefs.getInt('apples') ?? 1;
      strawberries = prefs.getInt('strawberries') ?? 0;
      cakes = prefs.getInt('cakes') ?? 0;
      hasBall = prefs.getBool('has_ball') ?? false;
      hasPlant = prefs.getBool('has_plant') ?? false;
      hasTeddy = prefs.getBool('has_teddy') ?? false;
      hasRug = prefs.getBool('has_rug') ?? false;
      hasLamp = prefs.getBool('has_lamp') ?? false;
      plantPlaced = prefs.getBool('plant_placed') ?? hasPlant;
      rugPlaced = prefs.getBool('rug_placed') ?? false;
      lampPlaced = prefs.getBool('lamp_placed') ?? false;
      clearedLevels
        ..clear()
        ..addAll(prefs
                .getStringList('cleared_levels')
                ?.map(int.tryParse)
                .whereType<int>() ??
            <int>[]);
      lastCleared.clear();
      for (var level = 1; level <= 3; level++) {
        final raw = prefs.getString('last_clear_$level');
        final date = raw == null ? null : DateTime.tryParse(raw);
        if (date != null) {
          lastCleared[level] = date;
        }
      }
      shapeClearedLevels
        ..clear()
        ..addAll(prefs
                .getStringList('shape_cleared_levels')
                ?.map(int.tryParse)
                .whereType<int>() ??
            <int>[]);
      shapeLastCleared.clear();
      for (var level = 1; level <= 3; level++) {
        final raw = prefs.getString('shape_last_clear_$level');
        final date = raw == null ? null : DateTime.tryParse(raw);
        if (date != null) {
          shapeLastCleared[level] = date;
        }
      }
      sortingClearedLevels
        ..clear()
        ..addAll(prefs
                .getStringList('sorting_cleared_levels')
                ?.map(int.tryParse)
                .whereType<int>() ??
            <int>[]);
      patternClearedLevels
        ..clear()
        ..addAll(prefs
                .getStringList('pattern_cleared_levels')
                ?.map(int.tryParse)
                .whereType<int>() ??
            <int>[]);
      kanaClearedLevels
        ..clear()
        ..addAll(prefs
                .getStringList('kana_cleared_levels')
                ?.map(int.tryParse)
                .whereType<int>() ??
            <int>[]);
      kanaClearedRows
        ..clear()
        ..addAll(prefs
                .getStringList('kana_lv1_cleared_rows')
                ?.map(int.tryParse)
                .whereType<int>() ??
            <int>[]);
      kanaRowLastCleared.clear();
      for (var row = 0; row < HiraganaQuestionFactory.rows.length; row++) {
        final d = DateTime.tryParse(
          prefs.getString('kana_lv1_row_last_clear_$row') ?? '',
        );
        if (d != null) {
          kanaRowLastCleared[row] = d;
        }
      }
      void loadKanaCounts(String key, Map<String, int> target) {
        target.clear();
        final raw = prefs.getString(key);
        if (raw == null) {
          return;
        }
        try {
          final parsed = jsonDecode(raw);
          if (parsed is Map<String, dynamic>) {
            for (final entry in parsed.entries) {
              if (entry.value is int) {
                target[entry.key] = entry.value as int;
              }
            }
          }
        } catch (_) {
          // Keep existing save files usable even if learning history is corrupt.
        }
      }

      loadKanaCounts('kana_letter_attempts_v1', kanaAttempts);
      loadKanaCounts('kana_letter_first_try_v1', kanaFirstTryCorrect);
      loadKanaCounts('kana_letter_hints_v1', kanaHintUses);
      kanaLastCleared.clear();
      for (var level = 1; level <= 3; level++) {
        final d =
            DateTime.tryParse(prefs.getString('kana_last_clear_$level') ?? '');
        if (d != null) {
          kanaLastCleared[level] = d;
        }
      }
      sortingLastCleared.clear();
      patternLastCleared.clear();
      for (var level = 1; level <= 3; level++) {
        final sortDate = DateTime.tryParse(
            prefs.getString('sorting_last_clear_$level') ?? '');
        final patternDate = DateTime.tryParse(
            prefs.getString('pattern_last_clear_$level') ?? '');
        if (sortDate != null) {
          sortingLastCleared[level] = sortDate;
        }
        if (patternDate != null) {
          patternLastCleared[level] = patternDate;
        }
      }
      for (final topic in LearningReport.topics) {
        sessionCompletions[topic] =
            prefs.getInt('v10_completions_${LearningReport.key(topic)}') ?? 0;
        v11Mistakes[topic] =
            prefs.getInt('v11_mistakes_${LearningReport.key(topic)}') ?? 0;
        v11Hints[topic] =
            prefs.getInt('v11_hints_${LearningReport.key(topic)}') ?? 0;
      }
      latestTopic = prefs.getString('v10_latest_topic');
      latestActivity =
          DateTime.tryParse(prefs.getString('v10_latest_activity') ?? '');
      loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('coins', coins);
    await prefs.setInt('friendship', friendship);
    await prefs.setInt('apples', apples);
    await prefs.setInt('strawberries', strawberries);
    await prefs.setInt('cakes', cakes);
    for (final topic in LearningReport.topics) {
      await prefs.setInt('v10_completions_${LearningReport.key(topic)}',
          sessionCompletions[topic] ?? 0);
      await prefs.setInt(
          'v11_mistakes_${LearningReport.key(topic)}', v11Mistakes[topic] ?? 0);
      await prefs.setInt(
          'v11_hints_${LearningReport.key(topic)}', v11Hints[topic] ?? 0);
    }
    if (latestTopic != null) {
      await prefs.setString('v10_latest_topic', latestTopic!);
    }
    if (latestActivity != null) {
      await prefs.setString(
          'v10_latest_activity', latestActivity!.toIso8601String());
    }
    await prefs.setBool('has_ball', hasBall);
    await prefs.setBool('has_plant', hasPlant);
    await prefs.setBool('has_teddy', hasTeddy);
    await prefs.setBool('has_rug', hasRug);
    await prefs.setBool('has_lamp', hasLamp);
    await prefs.setBool('plant_placed', plantPlaced);
    await prefs.setBool('rug_placed', rugPlaced);
    await prefs.setBool('lamp_placed', lampPlaced);
    await prefs.setStringList(
        'cleared_levels', clearedLevels.map((v) => '$v').toList());
    await prefs.setStringList(
        'shape_cleared_levels', shapeClearedLevels.map((v) => '$v').toList());
    await prefs.setStringList('sorting_cleared_levels',
        sortingClearedLevels.map((v) => '$v').toList());
    await prefs.setStringList('pattern_cleared_levels',
        patternClearedLevels.map((v) => '$v').toList());
    await prefs.setStringList(
        'kana_cleared_levels', kanaClearedLevels.map((v) => '$v').toList());
    await prefs.setStringList(
        'kana_lv1_cleared_rows', kanaClearedRows.map((v) => '$v').toList());
    for (final entry in kanaRowLastCleared.entries) {
      await prefs.setString('kana_lv1_row_last_clear_${entry.key}',
          entry.value.toIso8601String());
    }
    await prefs.setString('kana_letter_attempts_v1', jsonEncode(kanaAttempts));
    await prefs.setString(
        'kana_letter_first_try_v1', jsonEncode(kanaFirstTryCorrect));
    await prefs.setString('kana_letter_hints_v1', jsonEncode(kanaHintUses));
    for (final entry in lastCleared.entries) {
      await prefs.setString(
          'last_clear_${entry.key}', entry.value.toIso8601String());
    }
    for (final entry in shapeLastCleared.entries) {
      await prefs.setString(
          'shape_last_clear_${entry.key}', entry.value.toIso8601String());
    }
    for (final entry in sortingLastCleared.entries) {
      await prefs.setString(
          'sorting_last_clear_${entry.key}', entry.value.toIso8601String());
    }
    for (final entry in patternLastCleared.entries) {
      await prefs.setString(
          'pattern_last_clear_${entry.key}', entry.value.toIso8601String());
    }
    for (final entry in kanaLastCleared.entries) {
      await prefs.setString(
          'kana_last_clear_${entry.key}', entry.value.toIso8601String());
    }
  }

  void _jump() {
    final sequence = ++_jumpSerial;
    setState(() => jumping = true);
    Future.delayed(const Duration(milliseconds: 420), () {
      if (mounted && sequence == _jumpSerial) {
        setState(() => jumping = false);
      }
    });
  }

  // Care animations cannot be interrupted by incidental reactions. A newer
  // care animation may replace the current one. The serial prevents an older
  // completion callback from clearing the new care action prematurely.
  void _react(
    String mood,
    String effect, {
    int durationMs = 1450,
    String heldItem = '',
    bool isCare = false,
  }) {
    if (_bathingActive || _nappingActive) return;
    if (!_animationGate.canStart(isCare: isCare)) {
      return;
    }
    if (isCare) {
      _animationGate.startCare();
    }
    final sequence = ++_reactionSerial;
    setState(() {
      petMood = mood;
      petEffect = effect;
      petHeldItem = heldItem;
    });
    Future.delayed(Duration(milliseconds: durationMs), () {
      if (!mounted || sequence != _reactionSerial) {
        return;
      }
      _animationGate.finishCare();
      setState(() {
        petMood = 'normal';
        petEffect = '';
        petHeldItem = '';
      });
    });
  }

  void reactToTap() {
    // Ignore accidental taps while Fuwamaru is eating. Keep both the food
    // image and its message visible until the care animation finishes.
    if (_animationGate.isCareActive) {
      return;
    }
    setState(() {
      friendship = (friendship + 1).clamp(0, 100).toInt();
      message = PetReaction.tapMessage(friendship);
    });
    _tapExpressionCount += 1;
    final expression = FuwamaruExpressions.forTap(_tapExpressionCount);
    final effect = switch (expression) {
      'shy' => '💕',
      'surprised' => '✨',
      _ => '💖',
    };
    _react(expression, effect);
    _jump();
    _save();
  }

  void reactToPetting() {
    if (_animationGate.isCareActive) return;
    final reaction = _pettingReactions.next();
    setState(() {
      friendship = (friendship + 1).clamp(0, 100).toInt();
      message = reaction.message;
    });
    // Keep the existing idle motion; repeated strokes should not restart jumps.
    _react(reaction.mood, '💕',
        durationMs: PettingReaction.duration.inMilliseconds);
    _save();
  }

  Set<int> _cleared(String topic) => switch (topic) {
        'かたち' => shapeClearedLevels,
        'なかまわけ' => sortingClearedLevels,
        'ならびかた' => patternClearedLevels,
        'もじ' => kanaClearedLevels,
        _ => clearedLevels,
      };

  Map<int, DateTime> _lastCleared(String topic) => switch (topic) {
        'かたち' => shapeLastCleared,
        'なかまわけ' => sortingLastCleared,
        'ならびかた' => patternLastCleared,
        'もじ' => kanaLastCleared,
        _ => lastCleared,
      };

  int _reward(String topic, int level) => RewardService.calculate(
        level: level,
        completed: _cleared(topic).contains(level),
        lastCompleted: _lastCleared(topic)[level],
        now: DateTime.now(),
      );

  int _rewardFor(int level) => _reward('かず', level);

  void _recordActivity(String topic, int mistakes, int hints) {
    v11Mistakes[topic] = (v11Mistakes[topic] ?? 0) + mistakes;
    v11Hints[topic] = (v11Hints[topic] ?? 0) + hints;
  }

  void _recordCompletion(String topic) {
    sessionCompletions[topic] = (sessionCompletions[topic] ?? 0) + 1;
    latestTopic = topic;
    latestActivity = DateTime.now();
  }

  void _openParentReport() {
    showDialog<void>(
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
    _react('thinking', '💭', durationMs: 2400);
    showDialog<void>(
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
    final cleared = _cleared(topic);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
      ),
    );
  }

  void _complete(String topic, int level) {
    final firstClear = !_cleared(topic).contains(level);
    final amount = _reward(topic, level);
    setState(() {
      _recordCompletion(topic);
      coins += amount;
      _cleared(topic).add(level);
      _lastCleared(topic)[level] = DateTime.now();
      message = '$topic LV$level できたね！ 🪙 $amount コイン！';
    });
    _react('happy', '✨');
    _jump();
    _save();
    _showReward(amount, level, subject: topic, firstClear: firstClear);
  }

  void openShapeGame(int level) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ShapeGameDialog(
        level: level,
        reward: _reward('かたち', level),
        onCompleted: () => _complete('かたち', level),
        onActivity: (mistakes, hints) =>
            _recordActivity('かたち', mistakes, hints),
      ),
    );
  }

  void openChoiceGame(String topic, int level) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => LearningChoiceGameDialog(
        topic: topic == 'なかまわけ' ? LearningTopic.sorting : LearningTopic.pattern,
        level: level,
        reward: _reward(topic, level),
        onCompleted: () => _complete(topic, level),
        onActivity: (mistakes, hints) =>
            _recordActivity(topic, mistakes, hints),
      ),
    );
  }

  int _kanaRowReward(int row) => RewardService.calculate(
        level: 1,
        completed: kanaClearedRows.contains(row),
        lastCompleted: kanaRowLastCleared[row],
        now: DateTime.now(),
      );

  void _openKanaRows() {
    showDialog<void>(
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

  void _recordKanaLetter(String kana, bool firstTry, bool usedHint) {
    kanaAttempts[kana] = (kanaAttempts[kana] ?? 0) + 1;
    if (firstTry) {
      kanaFirstTryCorrect[kana] = (kanaFirstTryCorrect[kana] ?? 0) + 1;
    }
    if (usedHint) {
      kanaHintUses[kana] = (kanaHintUses[kana] ?? 0) + 1;
    }
    _save();
  }

  void _completeKanaRow(int row) {
    final amount = _kanaRowReward(row);
    final firstRowClear = !kanaClearedRows.contains(row);
    setState(() {
      _recordCompletion('もじ');
      coins += amount;
      kanaClearedRows.add(row);
      kanaRowLastCleared[row] = DateTime.now();
      // Retain pre-existing level progress. LV2 is enabled once LV1 was
      // experienced, while each subsequent row unlocks in order.
      kanaClearedLevels.add(1);
      kanaLastCleared[1] = DateTime.now();
      message =
          '${HiraganaQuestionFactory.rowNames[row]} できたね！ 🪙 $amount コイン！';
    });
    _react('happy', '✨');
    _jump();
    _save();
    showDialog<void>(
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
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => HiraganaGameDialog(
        level: level,
        rowIndex: rowIndex,
        reward: level == 1 ? _kanaRowReward(rowIndex) : _reward('もじ', level),
        onCompleted: () =>
            level == 1 ? _completeKanaRow(rowIndex) : _complete('もじ', level),
        onActivity: (mistakes, hints) => _recordActivity('もじ', mistakes, hints),
        onLetterResult: _recordKanaLetter,
      ),
    );
  }

  void openCountingGame(int level) {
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

    showDialog<void>(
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
                      final firstClear = !clearedLevels.contains(level);
                      final reward = _rewardFor(level);
                      Navigator.pop(dialogContext);
                      setState(() {
                        _recordActivity('かず', 0, hintUses);
                        _recordCompletion('かず');
                        coins += reward;
                        clearedLevels.add(level);
                        lastCleared[level] = DateTime.now();
                        message = 'できたね！ 🪙 $reward コイン もらったよ！';
                      });
                      _react('happy', '🌟');
                      _jump();
                      _save();
                      _showReward(reward, level, firstClear: firstClear);
                    }
                  : null,
              child: const Text('できた！'),
            ),
          ],
        ),
      ),
    );
  }

  void _showReward(int reward, int level,
      {String subject = 'かず', bool firstClear = false}) {
    final unlock = firstClear && level < 3;
    showDialog<void>(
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

  bool _owned(String id) => switch (id) {
        'ball' => hasBall,
        'teddy' => hasTeddy,
        'plant' => hasPlant,
        'rug' => hasRug,
        'lamp' => hasLamp,
        _ => false,
      };

  void _buy(PetItem item, StateSetter refresh) {
    if (coins < item.price || (item.permanent && _owned(item.id))) {
      return;
    }
    setState(() {
      coins -= item.price;
      switch (item.id) {
        case 'apple':
          apples++;
        case 'strawberry':
          strawberries++;
        case 'cake':
          cakes++;
        case 'ball':
          hasBall = true;
        case 'teddy':
          hasTeddy = true;
        case 'plant':
          hasPlant = true;
          plantPlaced = true;
        case 'rug':
          hasRug = true;
          rugPlaced = true;
        case 'lamp':
          hasLamp = true;
          lampPlaced = true;
      }
      message = '${item.name}を かったよ！';
    });
    refresh(() {});
    _save();
  }

  void openShop() {
    showDialog<void>(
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
    if (_animationGate.isCareActive) return;
    if (!_owned(toy)) {
      setState(() => message = 'おもちゃは おみせで かえるよ！');
      return;
    }
    setState(() {
      friendship =
          (friendship + (toy == 'teddy' ? 3 : 2)).clamp(0, 100).toInt();
      message = PetReaction.toyMessage(toy, friendship);
    });
    _react('happy', PetReaction.toyEffect(toy));
    _jump();
    _save();
  }

  void openToys() {
    if (_animationGate.isCareActive) return;
    showDialog<void>(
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
    showDialog<void>(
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
                        setState(() => plantPlaced = !plantPlaced);
                        refresh(() {});
                        _save();
                      }),
                      _roomToggle('🧶 ラグ', hasRug, rugPlaced, () {
                        setState(() => rugPlaced = !rugPlaced);
                        refresh(() {});
                        _save();
                      }),
                      _roomToggle('💡 ランプ', hasLamp, lampPlaced, () {
                        setState(() => lampPlaced = !lampPlaced);
                        refresh(() {});
                        _save();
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
    if (_bathingActive || _nappingActive || _animationGate.isCareActive) return;
    _animationGate.startCare();
    // Invalidate an older reaction timer so it cannot unlock an active bath.
    _reactionSerial++;
    _jumpSerial++;
    setState(() {
      _bathingActive = true;
      _bathRewarded = false;
      petMood = 'normal';
      petEffect = '';
      petHeldItem = '';
      jumping = false;
      message = 'おふろで きれいにしよう！';
    });
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => BathingDialog(onCompleted: _completeBath),
      );
    } finally {
      _animationGate.finishCare();
      if (mounted) {
        setState(() {
          _bathingActive = false;
          message =
              _bathRewarded ? 'ぴかぴか！ おふろ きもちよかったよ！' : 'また いっしょに おふろに はいろうね！';
        });
        if (_bathRewarded) _react('happy', '✨');
      }
    }
  }

  void _completeBath() {
    if (!mounted || !_bathingActive || _bathRewarded) return;
    setState(() {
      _bathRewarded = true;
      friendship = (friendship + 3).clamp(0, 100).toInt();
    });
    _save();
  }

  Future<void> openNap() async {
    if (_bathingActive || _nappingActive || _animationGate.isCareActive) return;
    _animationGate.startCare();
    // A previous reaction must not unlock the nap when its timer finishes.
    _reactionSerial++;
    _jumpSerial++;
    setState(() {
      _nappingActive = true;
      _napRewarded = false;
      petMood = 'normal';
      petEffect = '';
      petHeldItem = '';
      jumping = false;
      message = 'ふわまると のんびり おひるねしよう！';
    });
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => NapDialog(
          reactions: _napWakeReactions,
          onCompleted: _completeNap,
        ),
      );
    } finally {
      _animationGate.finishCare();
      if (mounted) {
        setState(() {
          _nappingActive = false;
          if (!_napRewarded) message = 'また のんびり おひるねしようね！';
        });
        if (_napRewarded) _react('happy', '✨');
      }
    }
  }

  void _completeNap(String wakeMessage) {
    if (!mounted || !_nappingActive || _napRewarded) return;
    setState(() {
      _napRewarded = true;
      friendship = (friendship + 2).clamp(0, 100).toInt();
      message = wakeMessage;
    });
    _save();
  }

  void openCare() {
    if (_bathingActive || _nappingActive) return;
    showDialog<void>(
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
                          onPressed: _animationGate.isCareActive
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
    if (_bathingActive || _nappingActive) return;
    if ((id == 'apple' && apples <= 0) ||
        (id == 'strawberry' && strawberries <= 0) ||
        (id == 'cake' && cakes <= 0)) {
      return;
    }
    setState(() {
      switch (id) {
        case 'apple':
          apples--;
          break;
        case 'strawberry':
          strawberries--;
          break;
        case 'cake':
          cakes--;
          break;
      }
      friendship = (friendship + (id == 'cake' ? 5 : 3)).clamp(0, 100).toInt();
      message = PetReaction.foodMessage(id, friendship);
    });
    _react('eating', PetReaction.foodEffect(id),
        heldItem: id, durationMs: 2400, isCare: true);
    _jump();
    _save();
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
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('まなびペット',
                                    style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: _ink)),
                                Flexible(
                                    child: Wrap(
                                        alignment: WrapAlignment.end,
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                      _pill('🪙 $coins'),
                                      _pill('🍎 $apples'),
                                      _pill(
                                          '❤️ ${PetCatalog.friendshipStage(friendship)}  $friendship'),
                                      Tooltip(
                                          message: '保護者向け：長押しして開く',
                                          child: GestureDetector(
                                            onLongPress: _openParentReport,
                                            child: _pill('🔒 おとな'),
                                          )),
                                    ])),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _cozyRoom(),
                            const SizedBox(height: 20),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 16,
                              runSpacing: 12,
                              children: [
                                _menuButton('📚', 'まなぶ', openLearning,
                                    const Color(0xFFFFD5A2)),
                                _menuButton(
                                    '🍎', 'おせわ', feed, const Color(0xFFFFCFCF)),
                                _menuButton('🌙', 'おひるね', openNap,
                                    const Color(0xFFE6DDF5),
                                    enabled: !_animationGate.isCareActive),
                                _menuButton('🛍️', 'おみせ', openShop,
                                    const Color(0xFFCEE9CF)),
                                _menuButton('⚽', 'あそぶ', openToys,
                                    const Color(0xFFDCD4FF)),
                                _menuButton('🏡', 'おへや', openRoom,
                                    const Color(0xFFFFE7B3)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      );

  Widget _cozyRoom() => Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 320),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFDEF1F7), Color(0xFFF7EFE3)],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFC7E2E8), width: 3),
        ),
        child: Column(children: [
          const Text('ふわまるの おへや',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF668A89))),
          const SizedBox(height: 4),
          Text('⭐ ${PetCatalog.friendshipStage(friendship)}',
              style: const TextStyle(fontSize: 15, color: Color(0xFF668A89))),
          SizedBox(
            width: double.infinity,
            height: 225,
            child: Stack(alignment: Alignment.bottomCenter, children: [
              // Decorations are independent of the pet; they respect previous
              // ownership and placement flags stored in shared_preferences.
              if (hasLamp && lampPlaced)
                const Positioned(
                    top: 2,
                    left: 16,
                    child: Text('💡', style: TextStyle(fontSize: 43))),
              if (hasPlant && plantPlaced)
                const Positioned(
                    bottom: 22,
                    right: 12,
                    child: Text('🪴', style: TextStyle(fontSize: 47))),
              if (hasRug && rugPlaced)
                Positioned(
                    bottom: 0,
                    child: Container(
                      width: 238,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8C7E4),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                            color: const Color(0xFFD5ACD1), width: 2),
                      ),
                    )),
              PetInteraction(
                onTap: reactToTap,
                onPet: reactToPetting,
                pettingEnabled: !_animationGate.isCareActive,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutBack,
                  transform: Matrix4.translationValues(0, jumping ? -20 : 0, 0),
                  child: Fuwamaru(
                    mood: petMood,
                    effect: petEffect,
                    friendship: friendship,
                    heldItem: petHeldItem,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, color: Color(0xFF6A6563))),
        ]),
      );

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      );

  Widget _menuButton(
          String emoji, String label, VoidCallback onPressed, Color color,
          {bool enabled = true}) =>
      SizedBox(
        width: 170,
        height: 94,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: _ink,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
          onPressed: enabled ? onPressed : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 30)),
              Text(label,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
}
