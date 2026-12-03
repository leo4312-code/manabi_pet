import '../widgets/activity_surface.dart';
import '../core/audio/audio_service.dart';
import '../features/audio/audio_scope.dart';
import 'dart:math';
import '../services/question_rotation.dart';
import 'package:material_ui/material_ui.dart';

/// A visual multiple-choice learning question. Correct answer is stored by ID,
/// so options remain valid after shuffling.
class LearningQuestion {
  const LearningQuestion(
      {required this.prompt,
      required this.visual,
      required this.options,
      required this.correct,
      required this.hint});
  final String prompt;
  final String visual;
  final List<String> options;
  final String correct;
  final String hint;
}

enum LearningTopic { sorting, pattern }

class LearningQuestionFactory {
  LearningQuestionFactory([Random? random]) : random = random ?? Random();
  final Random random;
  static const colors = ['🔴', '🔵', '🟡'];
  static const shapes = ['●', '▲', '■'];

  LearningQuestion create(LearningTopic topic, int level) {
    if (level < 1 || level > 3) throw RangeError.range(level, 1, 3);
    return topic == LearningTopic.sorting ? _sorting(level) : _pattern(level);
  }

  LearningQuestion _sorting(int level) {
    // Answering by attributes rather than drag and drop is intentional.
    if (level == 1) {
      final target = colors[random.nextInt(colors.length)];
      final options = colors.toList()..shuffle(random);
      return LearningQuestion(
          prompt: 'おなじ いろは どれ？',
          visual: target,
          options: options,
          correct: target,
          hint: 'うえの いろと おなじ ものを さがそう！');
    }
    if (level == 2) {
      final target = shapes[random.nextInt(shapes.length)];
      final options = shapes.toList()..shuffle(random);
      return LearningQuestion(
          prompt: 'おなじ かたちは どれ？',
          visual: target,
          options: options,
          correct: target,
          hint: 'まる・さんかく・しかくを よくみてね！');
    }
    // Level 3 explicitly combines color and shape: identical shape alone is insufficient.
    final ci = random.nextInt(colors.length);
    final si = random.nextInt(shapes.length);
    final color = ['あか', 'あお', 'きいろ'][ci];
    final shape = ['まる', 'さんかく', 'しかく'][si];
    final correct = '${colors[ci]}${shapes[si]}';
    final options = <String>[
      correct,
      '${colors[(ci + 1) % 3]}${shapes[si]}',
      '${colors[ci]}${shapes[(si + 1) % 3]}',
    ]..shuffle(random);
    return LearningQuestion(
        prompt: '$colorの $shapeは どれ？',
        visual: correct,
        options: options,
        correct: correct,
        hint: 'いろと かたちの りょうほうを みてね！');
  }

  LearningQuestion _pattern(int level) {
    final symbols = ['🌷', '🌻', '🌼', '🌸', '🌺']..shuffle(random);
    final a = symbols[0], b = symbols[1], c = symbols[2];
    late List<String> sequence;
    late String answer;
    if (level == 1) {
      sequence = [a, b, a, b];
      answer = a; // ABAB A
    } else if (level == 2) {
      if (random.nextBool()) {
        sequence = [a, a, b, a, a];
        answer = b;
      } else {
        sequence = [a, b, b, a, b];
        answer = b;
      }
    } else {
      sequence = [a, b, c, a, b];
      answer = c; // ABCAB C
    }
    final options = [a, b, c]..shuffle(random);
    return LearningQuestion(
        prompt: 'つぎの おはなは どれ？',
        visual: '${sequence.join('  ')}  ❓',
        options: options,
        correct: answer,
        hint: 'おなじ ならびが くりかえされているよ！');
  }
}

class LearningChoiceGameDialog extends StatefulWidget {
  const LearningChoiceGameDialog(
      {super.key,
      required this.topic,
      required this.level,
      required this.reward,
      required this.onCompleted,
      this.onActivity});
  final LearningTopic topic;
  final int level;
  final int reward;
  final VoidCallback onCompleted;
  final void Function(int mistakes, int hints)? onActivity;

  @override
  State<LearningChoiceGameDialog> createState() =>
      _LearningChoiceGameDialogState();
}

class _LearningChoiceGameDialogState extends State<LearningChoiceGameDialog> {
  final factory = LearningQuestionFactory();
  final QuestionRotation rotation = QuestionRotation();
  int mistakes = 0;
  int hintsUsed = 0;
  bool hintCounted = false;

  LearningQuestion _nextQuestion() => rotation.next(
      () => factory.create(widget.topic, widget.level),
      (q) => '${q.prompt}|${q.visual}|${q.correct}');

  void _showHelp() {
    setState(() {
      hint = true;
      if (!hintCounted) {
        hintsUsed++;
        hintCounted = true;
      }
    });
  }

  void _choose(String option) {
    if (finishing) {
      return;
    }
    AudioScope.cue(context,
        option == question.correct ? SoundCue.success : SoundCue.error);
    setState(() {
      selected = option;
      if (option != question.correct) {
        mistakes++;
        hint = true;
        if (!hintCounted) {
          hintsUsed++;
          hintCounted = true;
        }
      }
    });
  }

  late LearningQuestion question;
  int round = 1;
  String? selected;
  bool hint = false;
  bool finishing = false;

  @override
  void initState() {
    super.initState();
    question = _nextQuestion();
  }

  void next() {
    if (selected != question.correct || finishing) {
      return;
    }
    if (round == 3) {
      finishing = true;
      Navigator.of(context).pop();
      widget.onActivity?.call(mistakes, hintsUsed);
      widget.onCompleted();
    } else {
      setState(() {
        round++;
        question = _nextQuestion();
        selected = null;
        hint = false;
        hintCounted = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final success = selected == question.correct;
    final title =
        widget.topic == LearningTopic.sorting ? 'なかまわけ' : 'おはなを ならべよう';
    return ActivityDialog(
      palette: ActivityPalette.learning,
      title: Text('$title LV${widget.level}　$round / 3'),
      content: SizedBox(
        width: 550,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(question.prompt,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF5E4),
                  borderRadius: BorderRadius.circular(18)),
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(question.visual,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 44))),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final option in question.options)
                  Semantics(
                      button: true,
                      label: option,
                      child: InkWell(
                        onTap: () => _choose(option),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 130,
                          height: 112,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: selected == option
                                  ? const Color(0xFFFFE4AF)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: selected == option
                                      ? const Color(0xFFE4AB57)
                                      : const Color(0xFFD4D9D9),
                                  width: 3)),
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(option,
                                  style: const TextStyle(fontSize: 47))),
                        ),
                      )),
              ],
            ),
            const SizedBox(height: 12),
            if (success)
              const Text('よく みつけたね！',
                  style: TextStyle(fontSize: 22, color: Color(0xFF287E61))),
            if (hint && !success)
              Text(question.hint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Text('ぜんぶ できたら 🪙 ${widget.reward}',
                style: const TextStyle(fontSize: 17)),
          ]),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('もどる')),
        TextButton(onPressed: _showHelp, child: const Text('ヒント')),
        FilledButton(
            onPressed: success ? next : null,
            child: Text(round == 3 ? 'できた！' : 'つぎへ')),
      ],
    );
  }
}
