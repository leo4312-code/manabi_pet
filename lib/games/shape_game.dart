import '../widgets/activity_surface.dart';
import '../core/audio/audio_service.dart';
import '../features/audio/audio_scope.dart';
import 'dart:math';
import 'shape_questions.dart';
import 'package:material_ui/material_ui.dart';

/// Three short questions per session, using simple large tap targets.
/// The game does not penalize wrong guesses or requests for hints.
class ShapeGameDialog extends StatefulWidget {
  const ShapeGameDialog({
    super.key,
    required this.level,
    required this.reward,
    required this.onCompleted,
    this.onActivity,
    this.onAnswer,
    this.factory,
  });

  final int level;
  final ShapeQuestionFactory? factory;
  final int reward;
  final VoidCallback onCompleted;
  final void Function(int mistakes, int hints)? onActivity;
  final void Function(int question, bool correct)? onAnswer;

  @override
  State<ShapeGameDialog> createState() => _ShapeGameDialogState();
}

class _ShapeGameDialogState extends State<ShapeGameDialog> {
  late final _factory = widget.factory ?? ShapeQuestionFactory();
  int mistakes = 0;
  int hintsUsed = 0;
  bool _hintCounted = false;

  ShapeQuestion _newQuestion() => _factory.create(widget.level);

  void _requestHint() {
    setState(() {
      _showHint = true;
      if (!_hintCounted) {
        hintsUsed++;
        _hintCounted = true;
      }
    });
  }

  late ShapeQuestion _question;
  int _round = 1;
  int? _selected;
  bool _showHint = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _question = _newQuestion();
  }

  void _select(int index) {
    if (_finishing) {
      return;
    }
    widget.onAnswer?.call(_round, index == _question.correct);
    AudioScope.cue(context,
        index == _question.correct ? SoundCue.success : SoundCue.error);
    setState(() {
      _selected = index;
      if (index != _question.correct) {
        mistakes++;
        _showHint = true;
        if (!_hintCounted) {
          hintsUsed++;
          _hintCounted = true;
        }
      }
    });
  }

  void _advance() {
    if (_selected != _question.correct || _finishing) {
      return;
    }
    if (_round == 3) {
      _finishing = true;
      Navigator.of(context).pop();
      widget.onActivity?.call(mistakes, hintsUsed);
      widget.onCompleted();
    } else {
      setState(() {
        _round++;
        _selected = null;
        _showHint = false;
        _hintCounted = false;
        _question = _newQuestion();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final success = _selected == _question.correct;
    return ActivityDialog(
      palette: ActivityPalette.learning,
      title: Text('かたち LV${widget.level}　$_round / 3'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_question.prompt,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < _question.choices.length; i++)
                  Semantics(
                    button: true,
                    label: 'えらぶ ${i + 1}',
                    child: InkWell(
                      onTap: () => _select(i),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 132,
                        height: 142,
                        decoration: BoxDecoration(
                          color: _selected == i
                              ? const Color(0xFFFFE9BB)
                              : Colors.white,
                          border: Border.all(
                            color: _selected == i
                                ? const Color(0xFFD5A251)
                                : const Color(0xFFD7DFDF),
                            width: 3,
                          ),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        alignment: Alignment.center,
                        child: CustomPaint(
                          size: const Size(100, 100),
                          painter: _ShapePainter(_question.choices[i]),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (success)
              const Text('やったね！',
                  style: TextStyle(fontSize: 22, color: Color(0xFF287E61))),
            if (_showHint && !success)
              Text(_question.hint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 19)),
            const SizedBox(height: 12),
            Text('ぜんぶ できたら 🪙 ${widget.reward}',
                style: const TextStyle(fontSize: 17)),
          ]),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('もどる')),
        TextButton(onPressed: _requestHint, child: const Text('ヒント')),
        FilledButton(
          onPressed: success ? _advance : null,
          child: Text(_round == 3 ? 'できた！' : 'つぎへ'),
        ),
      ],
    );
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.choice);
  final ShapeChoice choice;

  @override
  void paint(Canvas canvas, Size size) {
    final color = switch (choice.color) {
      ShapeColor.red => const Color(0xFFE58C92),
      ShapeColor.blue => const Color(0xFF79B0DE),
      ShapeColor.green => const Color(0xFF89C9A4),
    };
    final brush = Paint()..color = color;
    final outline = Paint()
      ..color = const Color(0xFF5B727C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final second = choice.second;
    final extent = min(size.width, size.height);
    if (second == null) {
      _drawShape(
          canvas,
          choice.shape,
          size.center(Offset.zero),
          extent * (choice.size == ShapeSize.small ? .24 : .39),
          choice.turns,
          brush,
          outline);
    } else {
      _drawShape(
          canvas,
          choice.shape,
          Offset(size.width * .25, size.height * .5),
          extent * .18,
          0,
          brush,
          outline);
      _drawShape(canvas, second, Offset(size.width * .75, size.height * .5),
          extent * .18, 0, brush, outline);
    }
  }

  void _drawShape(Canvas canvas, ShapeType shape, Offset center, double r,
      int turns, Paint brush, Paint outline) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(turns * pi / 2);
    final path = Path();
    switch (shape) {
      case ShapeType.circle:
        path.addOval(Rect.fromCircle(center: Offset.zero, radius: r));
      case ShapeType.square:
        path.addRRect(RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2),
          const Radius.circular(5),
        ));
      case ShapeType.triangle:
        path.moveTo(0, -r);
        path.lineTo(r, r);
        path.lineTo(-r, r);
        path.close();
    }
    canvas.drawPath(path, brush);
    canvas.drawPath(path, outline);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
      oldDelegate.choice != choice;
}
