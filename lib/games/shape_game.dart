import '../widgets/activity_surface.dart';
import '../core/audio/audio_service.dart';
import '../features/audio/audio_scope.dart';
import 'dart:math';
import '../services/question_rotation.dart';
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
  });

  final int level;
  final int reward;
  final VoidCallback onCompleted;
  final void Function(int mistakes, int hints)? onActivity;

  @override
  State<ShapeGameDialog> createState() => _ShapeGameDialogState();
}

enum _ShapeType { circle, triangle, square }

enum _ShapeColor { red, blue, green }

enum _ShapeSize { small, large }

class _Choice {
  const _Choice(this.shape, this.color, this.size);
  final _ShapeType shape;
  final _ShapeColor color;
  final _ShapeSize size;
}

class _Question {
  const _Question(this.choices, this.correct, this.prompt);
  final List<_Choice> choices;
  final int correct;
  final String prompt;
}

class _ShapeGameDialogState extends State<ShapeGameDialog> {
  final Random _random = Random();
  final QuestionRotation _rotation = QuestionRotation();
  int mistakes = 0;
  int hintsUsed = 0;
  bool _hintCounted = false;

  _Question _newQuestion() => _rotation.next(
        _makeQuestion,
        (q) =>
            '${q.prompt}|${q.choices[q.correct].shape}|${q.choices[q.correct].color}|${q.choices[q.correct].size}',
      );

  String get _helpText {
    if (widget.level == 1) {
      if (_question.prompt.contains('まる')) return 'まるには かどが ないよ';
      if (_question.prompt.contains('さんかく')) return 'さんかくには かどが 3つ あるよ';
      return 'しかくには かどが 4つ あるよ';
    }
    if (widget.level == 2) return 'いろに ちゅうもくして みよう！';
    return 'おおきさを くらべて みよう！';
  }

  void _requestHint() {
    setState(() {
      _showHint = true;
      if (!_hintCounted) {
        hintsUsed++;
        _hintCounted = true;
      }
    });
  }

  late _Question _question;
  int _round = 1;
  int? _selected;
  bool _showHint = false;
  bool _finishing = false;

  static const _names = {
    _ShapeType.circle: 'まる',
    _ShapeType.triangle: 'さんかく',
    _ShapeType.square: 'しかく',
  };
  static const _colors = {
    _ShapeColor.red: 'あかい',
    _ShapeColor.blue: 'あおい',
    _ShapeColor.green: 'みどりの',
  };

  @override
  void initState() {
    super.initState();
    _question = _newQuestion();
  }

  _Choice _choice(_ShapeType shape, _ShapeColor color, _ShapeSize size) =>
      _Choice(shape, color, size);

  _Question _makeQuestion() {
    final types = _ShapeType.values.toList()..shuffle(_random);
    final colors = _ShapeColor.values.toList()..shuffle(_random);
    final sizes = _ShapeSize.values.toList()..shuffle(_random);

    late List<_Choice> options;
    late String prompt;
    if (widget.level == 1) {
      options = [
        for (final type in types)
          _choice(type, _ShapeColor.blue, _ShapeSize.large),
      ];
      prompt = '${_names[types[0]]}を みつけよう！';
    } else if (widget.level == 2) {
      // All choices share a shape. Color is the discriminating feature.
      final type = types[0];
      options = [
        for (final color in colors) _choice(type, color, _ShapeSize.large),
      ];
      prompt = '${_colors[colors[0]]} ${_names[type]}は どれ？';
    } else {
      // Two choices share the shape, but only one has the requested size.
      final type = types[0];
      options = [
        _choice(type, _ShapeColor.blue, sizes[0]),
        _choice(type, _ShapeColor.blue, sizes[1]),
        _choice(types[1], _ShapeColor.blue, sizes[0]),
      ];
      prompt =
          '${sizes[0] == _ShapeSize.small ? 'ちいさい' : 'おおきい'} ${_names[type]}は どれ？';
    }
    // Correct answer initially index 0; shuffle while retaining its identity.
    final correctChoice = options.first;
    options.shuffle(_random);
    return _Question(options, options.indexOf(correctChoice), prompt);
  }

  void _select(int index) {
    if (_finishing) {
      return;
    }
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
              Text(_helpText,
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
  final _Choice choice;

  @override
  void paint(Canvas canvas, Size size) {
    final color = switch (choice.color) {
      _ShapeColor.red => const Color(0xFFE58C92),
      _ShapeColor.blue => const Color(0xFF79B0DE),
      _ShapeColor.green => const Color(0xFF89C9A4),
    };
    final brush = Paint()..color = color;
    final outline = Paint()
      ..color = const Color(0xFF5B727C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final r = min(size.width, size.height) *
        (choice.size == _ShapeSize.small ? 0.24 : 0.39);
    final c = Offset(size.width / 2, size.height / 2);
    final Path path = Path();
    switch (choice.shape) {
      case _ShapeType.circle:
        path.addOval(Rect.fromCircle(center: c, radius: r));
      case _ShapeType.square:
        path.addRRect(RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: r * 2, height: r * 2),
          const Radius.circular(5),
        ));
      case _ShapeType.triangle:
        path.moveTo(c.dx, c.dy - r);
        path.lineTo(c.dx + r, c.dy + r);
        path.lineTo(c.dx - r, c.dy + r);
        path.close();
    }
    canvas.drawPath(path, brush);
    canvas.drawPath(path, outline);
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
      oldDelegate.choice != choice;
}
