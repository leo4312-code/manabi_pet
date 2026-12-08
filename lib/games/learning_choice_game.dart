import '../features/learning/english/english_audio_button.dart';
import '../widgets/activity_surface.dart';
import '../core/audio/audio_service.dart';
import '../features/audio/audio_scope.dart';
import 'package:material_ui/material_ui.dart';
import 'learning_questions.dart';

export 'learning_questions.dart';

class LearningChoiceGameDialog extends StatefulWidget {
  const LearningChoiceGameDialog(
      {super.key,
      required this.topic,
      required this.level,
      required this.reward,
      required this.onCompleted,
      this.onActivity,
      this.onAnswer,
      this.factory})
      : questionProvider = null;

  const LearningChoiceGameDialog.english({
    super.key,
    required this.level,
    required this.reward,
    required this.onCompleted,
    required this.questionProvider,
    this.onActivity,
    this.onAnswer,
  })  : topic = null,
        factory = null;
  final LearningTopic? topic;
  final LearningQuestion Function()? questionProvider;
  final LearningQuestionFactory? factory;
  final int level;
  final int reward;
  final VoidCallback onCompleted;
  final void Function(int mistakes, int hints)? onActivity;
  final void Function(int question, bool correct)? onAnswer;

  @override
  State<LearningChoiceGameDialog> createState() =>
      _LearningChoiceGameDialogState();
}

class _LearningChoiceGameDialogState extends State<LearningChoiceGameDialog> {
  late final factory = widget.factory ?? LearningQuestionFactory();
  int mistakes = 0;
  int hintsUsed = 0;
  bool hintCounted = false;

  int get _roundCount => widget.topic == LearningTopic.counting ? 1 : 3;
  LearningQuestion _nextQuestion() =>
      widget.questionProvider?.call() ??
      factory.create(widget.topic!, widget.level);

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
    widget.onAnswer?.call(round, option == question.correct);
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
    if (round == _roundCount) {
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

  Widget _answerContent(String option) {
    if (question.choiceIllustrations[option] case final image?) {
      return Image.asset(
        image,
        width: 72,
        height: 72,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => Text(option),
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(option,
          style: TextStyle(
            fontSize: widget.topic == null && widget.level > 1 ? 22 : 47,
          )),
    );
  }

  Widget _questionVisual() {
    // Keep the canonical question text unchanged for learning records and
    // auditing. A stable five-per-row layout avoids shrinking ten objects
    // into one tiny horizontal line on compact screens.
    if (widget.topic == LearningTopic.counting &&
        widget.level == 2 &&
        question.prompt == 'いくつ あるかな？') {
      final objects = question.visual.split(' ');
      return Column(
        key: const Key('counting-five-per-row'),
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var start = 0; start < objects.length; start += 5)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final object in objects.skip(start).take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(object, style: const TextStyle(fontSize: 36)),
                  ),
              ],
            ),
        ],
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(question.visual,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 44)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final success = selected == question.correct;
    final title = switch (widget.topic) {
      LearningTopic.sorting => 'なかまわけ',
      LearningTopic.pattern => 'おはなを ならべよう',
      LearningTopic.counting => 'かず',
      null => 'えいご',
    };
    return ActivityDialog(
      palette: ActivityPalette.learning,
      title: Text('$title LV${widget.level}　$round / $_roundCount'),
      content: SizedBox(
        width: 550,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(question.prompt,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            if (question.example case final example?)
              Text('おてほん　$example',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF5E4),
                  borderRadius: BorderRadius.circular(18)),
              child: _questionVisual(),
            ),
            if (question.supportsAudio)
              EnglishAudioButton(
                  key: ValueKey(round), asset: question.audioAsset),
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
                          child: _answerContent(option),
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
            child: Text(round == _roundCount ? 'できた！' : 'つぎへ')),
      ],
    );
  }
}
