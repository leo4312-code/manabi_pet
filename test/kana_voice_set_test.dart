import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/services/kana_catalog.dart';
import 'package:manabi_pet/services/kana_voice_set.dart';

void main() {
  final rows = (jsonDecode(
    File('tools/japanese_tts/catalog.json').readAsStringSync(),
  ) as List)
      .cast<Map<String, dynamic>>();
  final paths = [
    for (final row in rows)
      'assets/audio/japanese_tts_08_full_adjusted/${row['id']}.wav',
  ];

  test('all 46 kana questions resolve to the manifest filename in both banks',
      () {
    expect(rows, hasLength(46));
    expect(rows.map((row) => row['text']).toSet(), KanaCatalog.kana.toSet());
    expect(paths.toSet(), hasLength(46));
    final factory = HiraganaQuestionFactory();
    for (final row in rows) {
      final kana = row['text'] as String;
      final name = '${row['id']}.wav';
      for (final level in [1, 2, 3]) {
        final question = factory.forKana(level, kana);
        final old = KanaVoiceSet.legacy.forKana(question.audioKana)!;
        final adjusted = KanaVoiceSet.adjusted.forKana(question.audioKana)!;
        expect(old.path, 'audio/hiragana/$name', reason: kana);
        expect(old.volume, KanaCatalog.volumeFor(kana), reason: kana);
        expect(adjusted.path, 'audio/japanese_tts_08_full_adjusted/$name',
            reason: kana);
        expect(adjusted.volume, 1.0);
      }
    }
  });

  test('new bank needs opt-in and complete coverage, otherwise use legacy', () {
    expect(KanaVoiceSet.select(paths, useAdjusted: false), KanaVoiceSet.legacy);
    expect(
        KanaVoiceSet.select(paths, useAdjusted: true), KanaVoiceSet.adjusted);
    for (final absent in paths) {
      expect(
        KanaVoiceSet.select(paths.where((path) => path != absent),
            useAdjusted: true),
        KanaVoiceSet.legacy,
        reason: absent,
      );
    }
    expect(KanaVoiceSet.select([], useAdjusted: true), KanaVoiceSet.legacy);
  });
}
