import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/games/learning_choice_game.dart';

void main() {
  test('all generated visual choice questions have one correct option', () {
    final factory = LearningQuestionFactory(Random(2026));
    for (final topic in LearningTopic.values) {
      for (var level = 1; level <= 3; level++) {
        for (var i = 0; i < 100; i++) {
          final q = factory.create(topic, level);
          expect(q.options.length, 3);
          expect(q.options.toSet().length, 3);
          expect(q.options.where((x) => x == q.correct).length, 1);
          expect(q.prompt.isNotEmpty, isTrue);
          expect(q.visual.isNotEmpty, isTrue);
        }
      }
    }
  });

  test('invalid difficulty is rejected', () {
    final factory = LearningQuestionFactory(Random(1));
    expect(() => factory.create(LearningTopic.sorting, 0), throwsRangeError);
    expect(() => factory.create(LearningTopic.pattern, 4), throwsRangeError);
  });
}
