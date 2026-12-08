import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/games/learning_questions.dart';
import 'package:manabi_pet/games/shape_questions.dart';

void main() {
  const expected = <String, List<int>>{
    'かず': [15, 90, 30],
    'かたち': [18, 19, 18],
    'なかまわけ': [18, 18, 18],
    'ならびかた': [24, 48, 32],
  };

  test('educational content inventory has exactly 348 canonical questions',
      () {
    var total = 0;
    for (final (topic, label) in [
      (LearningTopic.counting, 'かず'),
      (LearningTopic.sorting, 'なかまわけ'),
      (LearningTopic.pattern, 'ならびかた'),
    ]) {
      for (var level = 1; level <= 3; level++) {
        final pool = LearningQuestionFactory.auditPool(topic, level);
        expect(pool.length, expected[label]![level - 1],
            reason: '$label LV$level');
        for (final (index, q) in pool.indexed) {
          expect(q.options, hasLength(3), reason: '$label LV$level #$index');
          expect(q.options.toSet(), hasLength(3),
              reason: '$label LV$level #$index repeated choices');
          expect(q.options, contains(q.correct),
              reason: '$label LV$level #$index missing answer');
          expect(q.prompt, isNotEmpty);
          expect(q.visual, isNotEmpty);
          expect(q.hint, isNotEmpty);
        }
        total += pool.length;
      }
    }
    for (var level = 1; level <= 3; level++) {
      final pool = ShapeQuestionFactory.auditPool(level);
      expect(pool.length, expected['かたち']![level - 1],
          reason: 'かたち LV$level');
      for (final (index, q) in pool.indexed) {
        expect(q.choices, hasLength(3), reason: 'かたち LV$level #$index');
        expect(q.choices.toSet(), hasLength(3),
            reason: 'かたち LV$level #$index repeated choices');
        expect(q.correct, inInclusiveRange(0, 2),
            reason: 'かたち LV$level #$index missing answer');
        expect(q.prompt, isNotEmpty);
        expect(q.hint, isNotEmpty);
      }
      total += pool.length;
    }
    expect(total, 348);
  });
}
