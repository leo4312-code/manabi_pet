import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/learning/english/english_questions.dart';
import 'package:manabi_pet/games/hiragana_game.dart';

void main() {
  test('all 46 kana use guidance rather than an answer-revealing hint', () {
    final factory = HiraganaQuestionFactory();
    for (var level = 1; level <= 3; level++) {
      for (final kana in HiraganaQuestionFactory.kana) {
        final question = factory.forKana(level, kana);
        expect(question.hint, isNotEmpty, reason: 'LV$level $kana');
        expect(question.hint, isNot('$kana を さがしてみよう！'),
            reason: 'LV$level $kana');
        if (level == 1) {
          expect(question.hint, contains('かたち'));
        } else if (level == 2) {
          expect(question.hint, contains('おと'));
        } else {
          expect(question.hint, contains('ちがい'));
        }
      }
    }
  });

  test('English hints never explicitly identify the correct Japanese label',
      () {
    final rows =
        (jsonDecode(File('tools/english_tts/catalog.json').readAsStringSync())
                as List)
            .cast<Map<String, dynamic>>();
    final clips = [
      for (final row in rows)
        EnglishClip(
          id: row['id'] as String,
          text: row['text'] as String,
          label: row['label'] as String,
          level: row['level'] as int,
        ),
    ];
    final bundled = {for (final clip in clips) 'assets/${clip.asset}'};
    final factory = EnglishQuestions(clips, bundled);
    for (final level in [1, 2, 3]) {
      final seen = <String>{};
      final count = clips.where((clip) => clip.level == level).length;
      for (var i = 0; i < count; i++) {
        final question = factory.next(level);
        expect(seen.add(question.visual), isTrue);
        expect(question.hint, isNotEmpty);
        // A one-character Japanese answer can occur incidentally inside
        // guidance words (e.g., "き" in "きいて"). Reject direct reveal patterns.
        expect(question.hint, isNot('さがすのは ${question.correct} だよ'),
            reason: 'LV$level ${question.visual}');
        expect(question.hint, isNot(contains('せいかいは ${question.correct}')),
            reason: 'LV$level ${question.visual}');
      }
    }
  });
}
