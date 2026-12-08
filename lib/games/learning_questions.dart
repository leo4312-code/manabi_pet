import 'dart:math';

import '../services/question_deck.dart';

class LearningQuestion {
  const LearningQuestion(
      this.prompt, this.visual, this.correct, this.options, this.hint,
      {this.example,
      this.audioAsset,
      this.supportsAudio = false,
      this.choiceIllustrations = const {}});

  final String prompt;
  final String visual;
  final List<String> options;
  final String correct;
  final String hint;
  final String? example;
  final String? audioAsset;
  final bool supportsAudio;
  final Map<String, String> choiceIllustrations;

  LearningQuestion shuffled(Random random) => LearningQuestion(
      prompt, visual, correct, options.toList()..shuffle(random), hint,
      example: example,
      audioAsset: audioAsset,
      supportsAudio: supportsAudio,
      choiceIllustrations: choiceIllustrations);
}

enum LearningTopic { sorting, pattern, counting }

class LearningQuestionFactory {
  LearningQuestionFactory([Random? random]) : _random = random ?? Random();
  final Random _random;
  final _decks = <(LearningTopic, int), QuestionDeck<LearningQuestion>>{};

  LearningQuestion create(LearningTopic topic, int level) {
    RangeError.checkValueInInterval(level, 1, 3);
    return _decks
        .putIfAbsent(
            (topic, level), () => QuestionDeck(_pool(topic, level), _random))
        .next()
        .shuffled(_random);
  }

  /// Returns the canonical (unshuffled) catalog for educational content audits.
  /// Not used for normal gameplay; any changes affect the catalog snapshot.
  static List<LearningQuestion> auditPool(LearningTopic topic, int level) {
    RangeError.checkValueInInterval(level, 1, 3);
    return List<LearningQuestion>.unmodifiable(_pool(topic, level));
  }

  static List<LearningQuestion> _pool(LearningTopic topic, int level) =>
      switch (topic) {
        LearningTopic.counting => _counting(level),
        LearningTopic.sorting => _sorting(level),
        LearningTopic.pattern => _patterns(level),
      };

  static String _objects(String item, int count) =>
      List.filled(count, item).join(' ');

  static LearningQuestion _number(
      String prompt, String visual, int answer, String hint,
      {required int low, required int high}) {
    final first = (answer - 1).clamp(low, high - 2);
    return LearningQuestion(prompt, visual, '$answer',
        List.generate(3, (i) => '${first + i}'), hint);
  }

  static List<LearningQuestion> _counting(int level) => [
        if (level < 3)
          for (final item in ['🍎', '⭐', '🌸'])
            for (var n = 1; n <= (level == 1 ? 5 : 10); n++)
              _number('いくつ あるかな？', _objects(item, n), n, 'ひとつずつ ゆびで さして かぞえよう！',
                  low: 1, high: level == 1 ? 5 : 10),
        if (level == 2)
          for (var first = 1; first <= 5; first++)
            for (var second = first + 1; second <= 9; second++)
              for (final askMore in [true, false])
                LearningQuestion(
                    askMore ? 'いちばん おおきい かずは？' : 'いちばん ちいさい かずは？',
                    '$first　$second　${second + 1}',
                    askMore ? '${second + 1}' : '$first',
                    ['$first', '$second', '${second + 1}'],
                    askMore ? 'おおい ほうの かずを さがそう！' : 'すくない ほうの かずを さがそう！'),
        if (level == 3)
          for (var first = 1; first <= 5; first++) ...[
            for (var add = 1; add <= 3; add++)
              _number('ふえると いくつ？',
                  '${_objects('🍎', first)}　＋　${_objects('🍎', add)}',
                  first + add,
                  'ひだりの りんごに、みぎの りんごを たして かぞえよう！',
                  low: 0, high: 8),
            for (var remove = 1; remove <= first; remove++)
              _number('へると いくつ？',
                  '${_objects('🍎', first)}　−　${_objects('🍎', remove)}',
                  first - remove,
                  'ひだりの りんごから、みぎの かずだけ とって かぞえよう！',
                  low: 0, high: 8),
          ],
      ];

  static const _groups = [
    ('くだもの', ['🍎', '🍌', '🍇']),
    ('どうぶつ', ['🐶', '🐱', '🐰']),
    ('のりもの', ['🚗', '🚃', '🚲']),
    ('おえかきに つかう もの', ['✏️', '🖍️', '🖌️']),
    ('ごはんを たべる ときに つかう もの', ['🥄', '🥢', '🍴']),
  ];
  static const _colorNames = ['あか', 'あお', 'きいろ'];
  static const _colorMarks = ['🔴', '🔵', '🟡'];
  static const _shapeNames = ['まる', 'さんかく', 'しかく'];
  static const _shapeMarks = ['●', '▲', '■'];

  static List<LearningQuestion> _sorting(int level) => [
        if (level <= 2)
          for (var g = level == 1 ? 0 : 3; g < (level == 1 ? 3 : 5); g++)
            for (var i = 0; i < 3; i++)
              for (final offset in [1, 2])
                LearningQuestion(
                  level == 1 ? 'おなじ なかまは どれ？' : '${_groups[g].$1}は どれ？',
                  _groups[g].$2[i],
                  _groups[g].$2[(i + offset) % 3],
                  [
                    _groups[g].$2[(i + offset) % 3],
                    _groups[(g + 1) % 5].$2[i],
                    _groups[(g + 2) % 5].$2[(i + offset) % 3],
                  ],
                  '${_groups[g].$1}を さがそう！',
                ),
        if (level == 2)
          for (var i = 0; i < 3; i++) ...[
            LearningQuestion('おなじ いろは どれ？', _colorMarks[i], _colorMarks[i],
                _colorMarks, 'いろだけを よく みよう！'),
            LearningQuestion('おなじ かたちは どれ？', _shapeMarks[i], _shapeMarks[i],
                _shapeMarks, 'かどの かずを よく みよう！'),
          ],
        if (level == 3) ...[
          for (var g = 0; g < 3; g++)
            for (var i = 0; i < 3; i++)
              LearningQuestion(
                  '${_groups[g].$1}の なかまじゃないのは？',
                  _groups[g].$2[i],
                  _groups[(g + 1) % 3].$2[i],
                  [
                    _groups[g].$2[(i + 1) % 3],
                    _groups[g].$2[(i + 2) % 3],
                    _groups[(g + 1) % 3].$2[i],
                  ],
                  '${_groups[g].$1}では ないものを ひとつ えらぼう！'),
          for (var c = 0; c < 3; c++)
            for (var s = 0; s < 3; s++)
              LearningQuestion(
                  '${_colorNames[c]} と ${_shapeNames[s]}の ペアは？',
                  '${_colorMarks[c]} ＋ ${_shapeMarks[s]}',
                  '${_colorMarks[c]}${_shapeMarks[s]}',
                  [
                    '${_colorMarks[c]}${_shapeMarks[s]}',
                    '${_colorMarks[(c + 1) % 3]}${_shapeMarks[s]}',
                    '${_colorMarks[c]}${_shapeMarks[(s + 1) % 3]}',
                  ],
                  'いろと かたちの りょうほうを みよう！'),
        ],
      ];

  static const _flowers = ['🌷', '🌻', '🌼', '🌸'];
  static const _orders = [
    [('AB', 2), ('AB', 3), ('ABC', 3)],
    [('AAB', 4), ('AAB', 5), ('ABB', 4), ('ABB', 5), ('AB', 4), ('AB', 5)],
    [('ABC', 5), ('ABAC', 6), ('AABC', 7), ('ABCC', 7)],
  ];

  static List<LearningQuestion> _patterns(int level) => [
        for (final (order, length) in _orders[level - 1])
          for (var seed = 0; seed < _flowers.length; seed++)
            for (final step in [1, 3]) _pattern(order, length, seed, step),
      ];

  static LearningQuestion _pattern(
      String order, int length, int seed, int step) {
    final flowers =
        List.generate(3, (i) => _flowers[(seed + i * step) % _flowers.length]);
    final cycle = [for (final letter in order.codeUnits) flowers[letter - 65]];
    return LearningQuestion(
        'つぎの おはなは どれ？',
        '${List.generate(length, (i) => cycle[i % cycle.length]).join(' ')}  ❓',
        cycle[length % cycle.length],
        flowers,
        'おてほんの ${cycle.length}この おはなを ひとかたまりにして、くりかえしを さがそう！',
        example: cycle.join(' '));
  }
}
