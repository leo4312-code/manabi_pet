import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/legacy_save_codec.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/services/learning_report.dart';

import 'support/inspect_save_data.dart';
import 'support/legacy_persistence_fixtures.dart';

void main() {
  const codec = LegacySaveCodec();
  for (final name in ['empty', 'full', 'partial']) {
    test('decode $name matches all 33 fields captured from the old app', () {
      expect(inspectSaveData(codec.decode(legacyFixture(name, 'input'))),
          legacyInitialState(name));
    });
    test('encode $name matches the old writer, including omitted keys', () {
      final input = legacyFixture(name, 'input');
      final data = codec.decode(input);
      final expected = legacyFixture(name, 'after_tap')
        ..['friendship'] = data.friendship;
      expect({...input, ...codec.encode(data)}, expected);
    });
  }

  test('manifest is exactly the 64 regular legacy keys', () {
    final keys = legacyFixture('full', 'input').keys.toSet()
      ..remove('legacy_custom_key')
      ..remove('last_clear_99');
    expect(keys.length, 64);
    expect(SaveKeys.all, keys);
  });

  test('topic and row schema matches the unchanged learning definitions', () {
    expect(SaveKeys.topicIds, {
      for (final topic in LearningReport.topics)
        topic: LearningReport.key(topic),
    });
    expect(SaveKeys.rows.length, HiraganaQuestionFactory.rows.length);
  });

  test(
      'default writer omits missing dates, latest activity and transient state',
      () {
    final expected = legacyFixture('empty', 'after_tap')..['friendship'] = 0;
    expect(codec.encode(AppSaveData()), expected);
    expect(expected.length, 37);
  });

  test('wrong preference types are not silently converted or repaired', () {
    for (final raw in <Map<String, Object>>[
      {'coins': '20'},
      {'has_ball': 1},
      {
        'cleared_levels': [1]
      },
      {'kana_letter_attempts_v1': 42},
    ]) {
      expect(() => codec.decode(raw), throwsA(isA<TypeError>()));
    }
  });

  test('save data copies collections and forbids changes to its values', () {
    final levels = <int>{1};
    final counts = <String, int>{'あ': 3};
    final dates = <int, DateTime>{1: DateTime(2026, 12, 1)};
    final data = AppSaveData(
        clearedLevels: levels, kanaAttempts: counts, lastCleared: dates);
    levels.add(2);
    counts['あ'] = 99;
    dates.clear();
    expect(data.clearedLevels, {1});
    expect(data.kanaAttempts, {'あ': 3});
    expect(data.lastCleared[1], DateTime(2026, 12, 1));
    expect(() => data.clearedLevels.add(3), throwsUnsupportedError);
    expect(() => data.kanaAttempts['あ'] = 5, throwsUnsupportedError);
    expect(() => data.lastCleared.clear(), throwsUnsupportedError);
  });

  test('changing an encoded list cannot mutate the save snapshot', () {
    final data = AppSaveData(clearedLevels: {1});
    final encoded = codec.encode(data);
    expect(() => encoded['coins'] = 999, throwsUnsupportedError);
    (encoded['cleared_levels'] as List<String>).add('9');
    expect(codec.encode(data)['cleared_levels'], ['1']);
  });

  test('old clear records do not invent completion counts or recent activity',
      () {
    final data = codec.decode({
      'cleared_levels': ['1', '2'],
      'last_clear_2': '2026-11-20T00:00:00.000',
    });
    expect(data.sessionCompletions.values, everyElement(0));
    expect(data.v11Mistakes.values, everyElement(0));
    expect(data.v11Hints.values, everyElement(0));
    expect(data.latestActivity, isNull);
    expect(data.latestTopic, isNull);
  });
}
