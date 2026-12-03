import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/services/learning_report.dart';

void main() {
  test('all level questions have exactly one correct answer', () {
    final factory = HiraganaQuestionFactory(Random(15));
    for (var level = 1; level <= 3; level++) {
      for (var i = 0; i < 100; i++) {
        final question = factory.create(level);
        expect(question.options.length, 3);
        expect(HiraganaQuestionFactory.kana, contains(question.audioKana));
        expect(question.options.toSet().length, 3);
        expect(question.options.where((o) => o == question.correct).length, 1);
        expect(HiraganaQuestionFactory.kana.contains(question.correct), isTrue);
      }
    }
  });

  test('all 46 basic hiragana are available for sound questions', () {
    expect(HiraganaQuestionFactory.kana.length, 46);
    expect(HiraganaQuestionFactory.kana.toSet().length, 46);
    expect(HiraganaQuestionFactory.kana,
        containsAll(['あ', 'か', 'し', 'つ', 'ふ', 'を', 'ん']));
  });

  test('level one pairs the visible letter with its sound', () {
    final factory = HiraganaQuestionFactory(Random(24));
    for (var i = 0; i < 50; i++) {
      final q = factory.create(1);
      expect(q.visual, q.correct);
      expect(q.prompt, 'おとを きいて おなじ もじを えらぼう！');
      expect(q.audioKana, q.correct);
    }
  });

  test('level two asks for a letter using audio only', () {
    final factory = HiraganaQuestionFactory(Random(25));
    for (var i = 0; i < 50; i++) {
      final q = factory.create(2);
      expect(q.visual.runes.length, lessThan(5));
      expect(q.visual, '🔊');
      expect(q.prompt, 'こえを きいて えらぼう！');
    }
  });

  test('LV1 ten rows cover all 46 letters exactly once', () {
    final factory = HiraganaQuestionFactory(Random(11));
    final all = <String>[];
    expect(HiraganaQuestionFactory.rows.length, 10);
    for (var row = 0; row < HiraganaQuestionFactory.rows.length; row++) {
      final questions = factory.createRowSession(row);
      final expected = HiraganaQuestionFactory.rows[row];
      expect(questions.length, expected.length);
      expect(questions.map((q) => q.correct).toSet(), expected.toSet());
      expect(questions.map((q) => q.correct).toSet().length, questions.length);
      for (final q in questions) {
        expect(q.audioKana, q.correct);
        expect(q.options.toSet(), expected.toSet());
        expect(q.visual, q.correct);
        expect(q.prompt, 'おとを きいて おなじ もじを えらぼう！');
      }
      all.addAll(expected);
    }
    expect(all.length, 46);
    expect(all.toSet(), HiraganaQuestionFactory.kana.toSet());
  });

  test('LV1 question and option order varies between attempts', () {
    final factory = HiraganaQuestionFactory(Random(89));
    final sessions = List.generate(12, (_) => factory.createRowSession(0));
    final orders = sessions.map((s) => s.map((q) => q.correct).join()).toSet();
    final choices =
        sessions.expand((s) => s.map((q) => q.options.join())).toSet();
    expect(orders.length, greaterThan(1));
    expect(choices.length, greaterThan(1));
  });

  test('invalid row indices are rejected', () {
    final factory = HiraganaQuestionFactory(Random(1));
    expect(() => factory.createRowSession(-1), throwsRangeError);
    expect(() => factory.createRowSession(10), throwsRangeError);
  });

  test('invalid learning levels are rejected', () {
    final factory = HiraganaQuestionFactory(Random(1));
    expect(() => factory.create(0), throwsRangeError);
    expect(() => factory.create(4), throwsRangeError);
  });

  test('kana topic has independent persistence key', () {
    expect(LearningReport.key('もじ'), 'kana');
    expect(LearningReport.topics.length, 5);
  });
}

// LV1 stage test: all five (or three) letters appear exactly once per play.
// Tests use deterministic seeds to prevent accidental sequential learning.
