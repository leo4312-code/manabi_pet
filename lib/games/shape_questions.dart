import 'dart:math';

import '../services/question_deck.dart';

enum ShapeType { circle, triangle, square }

enum ShapeColor { red, blue, green }

enum ShapeSize { small, large }

typedef ShapeChoice = ({
  ShapeType shape,
  ShapeColor color,
  ShapeSize size,
  int turns,
  ShapeType? second,
});

class ShapeQuestion {
  const ShapeQuestion(this.choices, this.answer, this.prompt, this.hint);

  final List<ShapeChoice> choices;
  final ShapeChoice answer;
  final String prompt;
  final String hint;

  int get correct => choices.indexOf(answer);

  ShapeQuestion shuffled(Random random) =>
      ShapeQuestion(choices.toList()..shuffle(random), answer, prompt, hint);
}

class ShapeQuestionFactory {
  ShapeQuestionFactory([Random? random]) : _random = random ?? Random();
  final Random _random;
  final _decks = <int, QuestionDeck<ShapeQuestion>>{};

  static const _names = ['まる', 'さんかく', 'しかく'];
  static const _colors = ['あかい', 'あおい', 'みどりの'];
  static const _directions = ['うえ', 'みぎ', 'した', 'ひだり'];
  static const _corners = ['かどは ないよ', 'かどが 3つ あるよ', 'かどが 4つ あるよ'];

  ShapeQuestion create(int level) {
    RangeError.checkValueInInterval(level, 1, 3);
    return _decks
        .putIfAbsent(level, () => QuestionDeck(_pool(level), _random))
        .next()
        .shuffled(_random);
  }

  /// Returns the canonical (unshuffled) catalog for educational content audits.
  /// Not used for normal gameplay.
  static List<ShapeQuestion> auditPool(int level) {
    RangeError.checkValueInInterval(level, 1, 3);
    return List<ShapeQuestion>.unmodifiable(_pool(level));
  }

  static ShapeChoice _choice(ShapeType shape, ShapeColor color,
          {ShapeSize size = ShapeSize.large,
          int turns = 0,
          ShapeType? second}) =>
      (shape: shape, color: color, size: size, turns: turns, second: second);

  static ShapeQuestion _question(
          List<ShapeChoice> options, String prompt, String hint) =>
      ShapeQuestion(options, options.first, prompt, hint);

  static List<ShapeQuestion> _pool(int level) => [
        if (level == 1)
          for (final target in ShapeType.values)
            for (final color in ShapeColor.values)
              for (final size in ShapeSize.values)
                _question([
                  _choice(target, color, size: size),
                  for (final shape in ShapeType.values)
                    if (shape != target) _choice(shape, color, size: size),
                ], '${_names[target.index]}を みつけよう！', _corners[target.index]),
        if (level == 2) ...[
          for (final target in ShapeType.values)
            for (final size in ShapeSize.values)
              _question([
                _choice(target, ShapeColor.blue, size: size),
                _choice(target, ShapeColor.blue,
                    size: ShapeSize.values[1 - size.index]),
                _choice(
                    ShapeType.values[(target.index + 1) % 3], ShapeColor.blue,
                    size: size),
              ], "${size == ShapeSize.small ? 'ちいさい' : 'おおきい'} ${_names[target.index]}は どれ？",
                  'おなじ かたちの おおきさを くらべよう！'),
          for (final target in ShapeType.values)
            for (final color in ShapeColor.values)
              _question([
                _choice(target, color),
                for (final other in ShapeColor.values)
                  if (other != color) _choice(target, other),
              ], '${_colors[color.index]} ${_names[target.index]}は どれ？',
                  'いろに ちゅうもくして みよう！'),
          for (var turns = 0; turns < 4; turns++)
            _question([
              _choice(ShapeType.triangle, ShapeColor.green, turns: turns),
              for (final offset in [1, 2])
                _choice(ShapeType.triangle, ShapeColor.green,
                    turns: (turns + offset) % 4),
            ], '${_directions[turns]}を むく さんかくは？', 'さんかくの とがった さきを みよう！'),
        ],
        if (level == 3)
          for (final first in ShapeType.values)
            for (final second in ShapeType.values)
              if (first != second)
                for (final color in ShapeColor.values)
                  _question([
                    _choice(first, color, second: second),
                    _choice(second, color, second: first),
                    _choice(first, color,
                        second: ShapeType.values.singleWhere(
                            (shape) => shape != first && shape != second)),
                  ], '${_names[first.index]}の つぎに ${_names[second.index]}が あるのは？',
                      'ひだりから かたちの じゅんばんを みよう！'),
      ];
}
