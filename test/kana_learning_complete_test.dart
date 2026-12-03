import 'support/full_entitlements.dart';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/model/app_state.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/legacy_save_codec.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/services/kana_catalog.dart';
import 'package:manabi_pet/services/kana_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app_store.dart';

void main() {
  test('all 46 letters work in every level; LV3 offers a similar letter', () {
    final factory = HiraganaQuestionFactory(Random(5));
    for (final kana in KanaCatalog.kana) {
      for (var level = 1; level <= 3; level++) {
        final q = factory.forKana(level, kana);
        expect(q.correct, kana);
        expect(q.audioKana, kana);
        expect(q.options, hasLength(3));
        expect(q.options.toSet(), hasLength(3));
        expect(q.options.where((option) => option == kana), hasLength(1));
        expect(q.visual, level == 1 ? kana : '🔊');
        if (level == 3) {
          final similar = HiraganaQuestionFactory.similarGroups
              .where((group) => group.contains(kana))
              .expand((group) => group)
              .where((letter) => letter != kana);
          expect(q.options.any(similar.contains), isTrue, reason: kana);
        }
      }
    }
  });

  test('audio-only questions never offer both お and を', () {
    final factory = HiraganaQuestionFactory(Random(10));
    for (final kana in ['お', 'を']) {
      for (final level in [2, 3]) {
        for (var i = 0; i < 20; i++) {
          final q = factory.forKana(level, kana);
          expect(q.options.contains('お') && q.options.contains('を'), isFalse);
        }
      }
    }
  });

  test(
      'every level supports rows without duplicate questions or boundary repeats',
      () {
    final factory = HiraganaQuestionFactory(Random(3));
    for (var level = 1; level <= 3; level++) {
      for (var row = 0; row < 10; row++) {
        final first = factory.createRowSession(row, level: level);
        final second = factory.createRowSession(row, level: level);
        expect(first.map((q) => q.correct).toSet(), hasLength(first.length));
        expect(first.every((q) => KanaCatalog.rows[row].contains(q.correct)),
            isTrue);
        expect(second.first.correct, isNot(first.last.correct));
        expect(first.length, level == 1 ? KanaCatalog.rows[row].length : 3);
      }
    }
  });

  test('LV3 prioritizes saved mistakes and keeps other letters available', () {
    final factory = HiraganaQuestionFactory(Random(17));
    final data = AppSaveData(kanaWrongAnswers: {'ぬ': 20});
    final seen = <String, int>{};
    for (var i = 0; i < 200; i++) {
      for (final q in factory.createSession(3, progress: data)) {
        seen.update(q.correct, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    expect(seen['ぬ']!, greaterThan(100));
    expect(seen.keys, containsAll(KanaCatalog.kana));
    expect(
        KanaProgress.reviewWeight(
            AppSaveData(kanaWrongAnswers: {'あ': 1 << 60}), 'あ'),
        25);
  });

  test(
      'legacy assisted practice is useful for review without inventing wrong counts',
      () {
    final old =
        AppSaveData(kanaAttempts: {'ね': 5}, kanaFirstTryCorrect: {'ね': 1});
    expect(KanaProgress.reviewWeight(old, 'ね'),
        greaterThan(KanaProgress.reviewWeight(old, 'あ')));
    expect(KanaProgress.status(old, 'ね'), KanaPracticeStatus.review);
    expect(old.kanaWrongAnswers, isEmpty);
  });

  test(
      'report distinguishes untouched, practicing, review and independent success',
      () {
    final data = AppSaveData(
        kanaCorrectAnswers: {'い': 1, 'う': 1, 'え': 4, 'お': 4},
        kanaWrongAnswers: {'う': 3},
        kanaFirstTryCorrect: {'え': 4});
    expect(KanaProgress.status(data, 'あ'), KanaPracticeStatus.unpracticed);
    expect(KanaProgress.status(data, 'い'), KanaPracticeStatus.practicing);
    expect(KanaProgress.status(data, 'う'), KanaPracticeStatus.review);
    expect(KanaProgress.status(data, 'え'), KanaPracticeStatus.confident);
    expect(KanaProgress.status(data, 'お'), KanaPracticeStatus.practicing,
        reason: 'assisted successes alone do not show independent recognition');
  });

  test('new history round trips without changing the old default writer', () {
    const codec = LegacySaveCodec();
    final original = AppSaveData(
        coins: 37,
        kanaClearedLevels: {1, 2},
        kanaAttempts: {'あ': 3},
        kanaCorrectAnswers: {'あ': 2},
        kanaWrongAnswers: {'ぬ': 1});
    final restored =
        AppState.fromSaveData(codec.decode(codec.encode(original)));
    expect(restored.coins, 37);
    expect(restored.kanaClearedLevels, {1, 2});
    expect(restored.kanaAttempts, {'あ': 3});
    expect(restored.kanaCorrectAnswers, {'あ': 2});
    expect(restored.kanaWrongAnswers, {'ぬ': 1});
    expect(restored.copyWith().hasSameValues(restored), isTrue);
    expect(restored.copyWith(kanaWrongAnswers: {}).hasSameValues(restored),
        isFalse);
    expect(
        codec
            .encode(AppSaveData())
            .keys
            .toSet()
            .intersection(SaveKeys.kanaHistory),
        isEmpty);
    expect(() => restored.kanaWrongAnswers['ぬ'] = 9, throwsUnsupportedError);
    expect(
        codec.decode({SaveKeys.kanaWrongAnswers: '{broken'}).kanaWrongAnswers,
        isEmpty);
    expect(codec.decode({SaveKeys.kanaCorrectAnswers: 4}).kanaCorrectAnswers,
        isEmpty);
    expect(
        codec.decode({SaveKeys.kanaWrongAnswers: '{"あ":-3}'}).kanaWrongAnswers,
        isEmpty);
  });

  test(
      'correct and wrong selections save immediately and survive cancelled practice',
      () async {
    final store = FakeAppStore(AppSaveData(coins: 30, kanaClearedLevels: {1}));
    final controller = AppController(store, entitlements: fullEntitlements());
    await controller.initialize();
    final session = controller.beginLearning('もじ', 2)!;
    expect(
        controller.recordKanaAttempt(session, 'ぬ', false, answerId: 0), isTrue);
    expect(controller.recordKanaAttempt(session, 'ぬ', false, answerId: 0),
        isFalse);
    expect(
        controller.recordKanaAttempt(session, 'ぬ', true, answerId: 1), isTrue);
    controller.closeSession(session);
    expect(
        controller.recordKanaAttempt(session, 'ぬ', true, answerId: 2), isFalse);
    await controller.flush();
    expect(store.saves, hasLength(2));
    expect(store.saves.last.kanaWrongAnswers, {'ぬ': 1});
    expect(store.saves.last.kanaCorrectAnswers, {'ぬ': 1});
    expect(controller.state.coins, 30);
    expect(controller.state.kanaClearedLevels, {1});
    expect(controller.state.sessionCompletions['もじ'] ?? 0, 0);
    controller.dispose();
  });

  test('preferences restore new counters and retain existing rewards and keys',
      () async {
    SharedPreferences.setMockInitialValues({
      'coins': 77,
      'kana_cleared_levels': ['1', '2'],
      'other_saved_key': true
    });
    final store = SharedPreferencesAppStore();
    final controller = AppController(store, entitlements: fullEntitlements());
    await controller.initialize();
    final session = controller.beginLearning('もじ', 3)!;
    controller.recordKanaAttempt(session, 'ね', false, answerId: 0);
    controller.recordKanaAttempt(session, 'ね', true, answerId: 1);
    await controller.flush();
    final restored = await store.load();
    expect(restored.kanaWrongAnswers, {'ね': 1});
    expect(restored.kanaCorrectAnswers, {'ね': 1});
    expect(restored.coins, 77);
    expect(restored.kanaClearedLevels, {1, 2});
    expect((await SharedPreferences.getInstance()).getBool('other_saved_key'),
        isTrue);
    controller.dispose();
  });
}
