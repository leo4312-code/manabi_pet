import 'support/full_entitlements.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/model/app_state.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/controlled_app_store.dart';
import 'support/fake_app_store.dart';
import 'support/inspect_save_data.dart';
import 'support/legacy_persistence_fixtures.dart';

void main() {
  for (final name in ['empty', 'full', 'partial']) {
    test('controller restores and re-saves old $name fixture without migration',
        () async {
      final input = legacyFixture(name, 'input');
      SharedPreferences.setMockInitialValues(input);
      final c = AppController(SharedPreferencesAppStore());
      await c.initialize();
      expect(inspectSaveData(c.state), legacyInitialState(name));
      final prefs = await SharedPreferences.getInstance();
      expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, input);
      c.retrySave();
      await c.flush();
      final expected = legacyFixture(name, 'after_tap')
        ..['friendship'] = c.state.friendship;
      expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, expected);
      c.dispose();
    });
  }

  test('AppState shares immutable save values and defensively copies updates',
      () {
    final levels = <int>{1};
    final counts = <String, int>{'あ': 2};
    final s = AppState(clearedLevels: levels, kanaAttempts: counts);
    levels.add(2);
    counts['あ'] = 99;
    expect(s.coins, 20);
    expect(s.apples, 1);
    expect(s.clearedLevels, {1});
    expect(s.kanaAttempts, {'あ': 2});
    expect(s.toSaveData(), same(s));
    expect(() => s.clearedLevels.add(3), throwsUnsupportedError);
    expect(() => s.kanaAttempts.clear(), throwsUnsupportedError);
    final next = s.copyWith(coins: 9);
    expect(next.coins, 9);
    expect(s.coins, 20);
    expect(inspectSaveData(AppState.fromSaveData(s)), inspectSaveData(s));
  });

  test(
      'initialization is cached and all commands are blocked until loading ends',
      () async {
    final load = Completer<AppSaveData>();
    final store = FakeAppStore(AppSaveData(), loadResult: load.future);
    final c = AppController(store);
    final first = c.initialize(), second = c.initialize();
    expect(first, same(second));
    expect(store.loadCalls, 1);
    expect(c.pet(), isFalse);
    expect(c.purchase('apple'), isFalse);
    expect(c.feed('apple'), isFalse);
    expect(c.playToy('ball'), isFalse);
    expect(c.setRoomPlacement('plant', true), isFalse);
    expect(c.beginCare('bathing'), isNull);
    expect(c.beginLearning('かず', 1), isNull);
    expect(c.retrySave(), isFalse);
    load.complete(AppSaveData(coins: 50));
    await first;
    expect(c.isLoading, isFalse);
    expect(c.state.coins, 50);
    expect(store.saves, isEmpty);
    c.dispose();
  });

  test('load failure never enables commands or saves fallback values',
      () async {
    final load = Completer<AppSaveData>();
    final store = FakeAppStore(AppSaveData(), loadResult: load.future);
    final c = AppController(store);
    final error = StateError('load failed');
    final future = c.initialize();
    load.completeError(error);
    await expectLater(future, throwsA(same(error)));
    expect(c.loadError, same(error));
    expect(c.isLoading, isTrue);
    expect(c.pet(), isFalse);
    expect(store.saves, isEmpty);
    c.dispose();
  });

  test(
      'insufficient balance rejects purchase; valid purchase updates wallet and stock once',
      () async {
    final store = FakeAppStore(AppSaveData(coins: 19));
    final c = AppController(store);
    await c.initialize();
    var notifications = 0;
    c.addListener(() => notifications++);
    expect(c.purchase('ball'), isFalse);
    expect(c.purchase('unknown'), isFalse);
    expect(c.state.coins, 19);
    expect(notifications, 0);
    expect(c.purchase('apple'), isTrue);
    expect(c.state.coins, 14);
    expect(c.state.apples, 2);
    expect(notifications, 1);
    await c.flush();
    expect(store.saves.length, 1);
    c.dispose();
  });

  test('permanent purchase cannot charge twice while saving', () async {
    final store = ControlledAppStore(AppSaveData(coins: 100));
    final c = AppController(store);
    await c.initialize();
    expect(c.purchase('ball'), isTrue);
    expect(c.purchase('ball'), isFalse);
    expect(c.state.coins, 80);
    expect(c.state.hasBall, isTrue);
    await drainMicrotasks();
    expect(store.started.length, 1);
    store.acknowledgements.single.complete();
    await c.flush();
    expect(store.completed.length, 1);
    c.dispose();
  });

  for (final food in ['apple', 'strawberry', 'cake']) {
    test(
        'food $food consumes existing stock and awards the meal friendship value',
        () async {
      final store = FakeAppStore(
          AppSaveData(apples: 2, strawberries: 2, cakes: 2, friendship: 10));
      final c = AppController(store);
      await c.initialize();
      expect(c.feed(food), isTrue);
      expect(c.feed(food), isTrue);
      expect(c.feed(food), isFalse);
      expect(c.state.friendship, food == 'cake' ? 22 : 18);
      expect(
          switch (food) {
            'apple' => c.state.apples,
            'strawberry' => c.state.strawberries,
            _ => c.state.cakes
          },
          0);
      await c.flush();
      expect(store.saves.length, 2);
      c.dispose();
    });
  }

  test('toys require ownership and add two or three without consuming items',
      () async {
    final empty = AppController(FakeAppStore(AppSaveData()));
    await empty.initialize();
    expect(empty.playToy('ball'), isFalse);
    empty.dispose();
    final c =
        AppController(FakeAppStore(AppSaveData(hasBall: true, hasTeddy: true)));
    await c.initialize();
    expect(c.playToy('ball'), isTrue);
    expect(c.playToy('teddy'), isTrue);
    expect(c.state.friendship, 5);
    expect(c.state.hasBall, isTrue);
    expect(c.state.hasTeddy, isTrue);
    await c.flush();
    c.dispose();
  });

  test(
      'furniture placement requires ownership and unchanged values do not save',
      () async {
    final store = FakeAppStore(AppSaveData(hasPlant: true, plantPlaced: false));
    final c = AppController(store);
    await c.initialize();
    expect(c.setRoomPlacement('lamp', true), isFalse);
    expect(c.setRoomPlacement('plant', true), isTrue);
    expect(c.setRoomPlacement('plant', true), isFalse);
    expect(c.state.plantPlaced, isTrue);
    await c.flush();
    expect(store.saves.length, 1);
    c.dispose();
  });

  for (final level in [1, 2, 3]) {
    test('LV$level first/repeat/48-hour reward rounding remains unchanged',
        () async {
      var now = DateTime(2026, 12, 1);
      final c = AppController(FakeAppStore(AppSaveData()),
          entitlements: fullEntitlements(), now: () => now);
      await c.initialize();
      int complete() =>
          c.completeLearning(c.beginLearning('かず', level)!)!.amount;
      final first = complete();
      expect(first, level * 10);
      final repeat = complete();
      expect(repeat, (level * 10 * 0.25).round());
      now = now.add(const Duration(hours: 47, minutes: 59));
      expect(complete(), repeat);
      now = now.add(const Duration(hours: 48));
      expect(complete(), level * 5);
      expect(c.state.sessionCompletions['かず'], 4);
      expect(c.state.lastCleared[level], now);
      await c.flush();
      c.dispose();
    });
  }

  test(
      'each learning field records reward, levels, mistakes and hints atomically',
      () async {
    final store = FakeAppStore(AppSaveData());
    final c = AppController(store);
    await c.initialize();
    final snapshots = <AppState>[];
    c.addListener(() => snapshots.add(c.state));
    for (final topic in ['かず', 'かたち', 'なかまわけ', 'ならびかた', 'もじ']) {
      final session = c.beginLearning(topic, 1)!;
      c.recordActivity(session, 2, 1);
      expect(c.recordActivity(session, 99, 99), isFalse);
      final result = c.completeLearning(session)!;
      expect(result.amount, 10);
      expect(c.state.clearedFor(topic), {1});
      expect(c.state.lastClearedFor(topic).keys, {1});
      expect(c.state.v11Mistakes[topic], 2);
      expect(c.state.v11Hints[topic], 1);
      expect(c.state.sessionCompletions[topic], 1);
      expect(c.state.latestTopic, topic);
      expect(c.completeLearning(session), isNull);
    }
    expect(snapshots.length, 5);
    expect(c.state.coins, 70);
    await c.flush();
    expect(store.saves.length, 5);
    c.dispose();
  });

  test(
      'kana rows keep independent rewards and unlock LV1 after experiencing a row',
      () async {
    var now = DateTime(2026, 12, 1);
    final c = AppController(FakeAppStore(AppSaveData()),
        entitlements: fullEntitlements(), now: () => now);
    await c.initialize();
    int complete(int row) =>
        c.completeLearning(c.beginLearning('もじ', 1, row: row)!)!.amount;
    expect(complete(0), 10);
    expect(c.state.kanaClearedLevels, {1});
    expect(c.state.kanaClearedRows, {0});
    expect(complete(1), 10);
    expect(complete(0), 3);
    now = now.add(const Duration(hours: 48));
    expect(complete(0), 5);
    expect(c.state.kanaClearedRows, {0, 1});
    expect(c.state.kanaRowLastCleared[0], now);
    expect(c.state.kanaLastCleared[1], now);
    await c.flush();
    c.dispose();
  });

  test(
      'kana answer IDs deduplicate callbacks without dropping repeated letters; cancel retains history',
      () async {
    final store = FakeAppStore(AppSaveData());
    final c = AppController(store);
    await c.initialize();
    final session = c.beginLearning('もじ', 1, row: 0)!;
    expect(c.recordKanaAnswer(session, 'あ', true, false, answerId: 1), isTrue);
    expect(c.recordKanaAnswer(session, 'あ', true, false, answerId: 1), isFalse);
    expect(c.recordKanaAnswer(session, 'あ', false, true, answerId: 2), isTrue);
    c.closeSession(session);
    expect(c.completeLearning(session), isNull);
    expect(c.recordKanaAnswer(session, 'い', true, false, answerId: 3), isFalse);
    expect(c.state.kanaAttempts, {'あ': 2});
    expect(c.state.kanaFirstTryCorrect, {'あ': 1});
    expect(c.state.kanaHintUses, {'あ': 1});
    expect(c.state.sessionCompletions['もじ'] ?? 0, 0);
    expect(c.state.coins, 20);
    await c.flush();
    expect(store.saves.length, 2);
    c.dispose();
  });

  test(
      'foreign and wrong-kind receipts cannot award or consume a valid session',
      () async {
    final a = AppController(FakeAppStore(AppSaveData()));
    final b = AppController(FakeAppStore(AppSaveData()));
    await a.initialize();
    await b.initialize();
    final session = a.beginCare('bathing')!;
    expect(b.completeBath(session), isFalse);
    expect(a.completeNap(session), isFalse);
    b.closeSession(session);
    expect(a.completeBath(session), isTrue);
    expect(a.completeBath(session), isFalse);
    await a.flush();
    a.dispose();
    b.dispose();
  });

  test('friendship saturates at 100 for all care commands', () async {
    final c = AppController(FakeAppStore(
        AppSaveData(friendship: 99, hasBall: true, hasTeddy: true, apples: 3)));
    await c.initialize();
    c.tapPet();
    c.pet();
    c.feed('apple');
    c.playToy('ball');
    c.playToy('teddy');
    c.completeBath(c.beginCare('bathing')!);
    c.completeNap(c.beginCare('napping')!);
    expect(c.state.friendship, 100);
    await c.flush();
    c.dispose();
  });

  test(
      'unchanged friendship still preserves save timing without redundant display notifications',
      () async {
    final store = FakeAppStore(AppSaveData(friendship: 100));
    final c = AppController(store);
    await c.initialize();
    var notifications = 0;
    c.addListener(() => notifications++);
    expect(c.pet(), isTrue);
    await c.flush();
    expect(notifications, 0);
    expect(store.saves.length, 1);
    c.dispose();
  });

  test(
      'activity stays pending until completion instead of exposing partially updated learning state',
      () async {
    final store = FakeAppStore(AppSaveData());
    final c = AppController(store);
    await c.initialize();
    final session = c.beginLearning('かたち', 1)!;
    c.recordActivity(session, 2, 1);
    expect(c.state.v11Mistakes['かたち'] ?? 0, 0);
    expect(store.saves, isEmpty);
    c.closeSession(session);
    await c.flush();
    expect(store.saves, isEmpty);
    c.dispose();
  });

  for (final kind in ['bathing', 'napping']) {
    test('$kind completes once even while the save acknowledgment is pending',
        () async {
      final store = ControlledAppStore(AppSaveData());
      final c = AppController(store);
      await c.initialize();
      final session = c.beginCare(kind)!;
      bool finish() =>
          kind == 'bathing' ? c.completeBath(session) : c.completeNap(session);
      expect(finish(), isTrue);
      expect(finish(), isFalse);
      await drainMicrotasks();
      expect(store.started.length, 1);
      expect(c.state.friendship, kind == 'bathing' ? 6 : 5);
      store.acknowledgements.single.complete();
      await c.flush();
      c.dispose();
    });
  }

  test('updates remain immediate and saves start strictly in order', () async {
    final store = ControlledAppStore(AppSaveData());
    final c = AppController(store);
    await c.initialize();
    c.pet();
    c.purchase('apple');
    c.tapPet();
    expect(c.state.friendship, 2);
    expect(c.state.coins, 15);
    expect(c.state.apples, 2);
    await drainMicrotasks();
    expect(store.started.length, 1);
    final flushed = c.flush();
    for (var i = 0; i < 3; i++) {
      expect(store.started.length, i + 1);
      store.acknowledgements[i].complete();
      await drainMicrotasks();
    }
    await flushed;
    expect(store.completed.map((s) => s.friendship), [1, 1, 2]);
    expect(store.completed.map((s) => s.coins), [20, 15, 15]);
    expect(store.data.friendship, 2);
    c.dispose();
  });

  test('listener reentry cannot enqueue a newer state before the older state',
      () async {
    final store = FakeAppStore(AppSaveData());
    final c = AppController(store);
    await c.initialize();
    c.addListener(() {
      if (c.state.friendship == 1) c.pet();
    });
    c.pet();
    await c.flush();
    expect(store.saves.map((s) => s.friendship), [1, 2]);
    c.dispose();
  });

  test('a failed save is surfaced and does not stop the next accepted write',
      () async {
    final store = ControlledAppStore(AppSaveData());
    final c = AppController(store);
    await c.initialize();
    c.pet();
    await drainMicrotasks();
    final error = StateError('write failed');
    store.acknowledgements[0].completeError(error);
    await expectLater(c.flush(), throwsA(same(error)));
    expect(c.lastSaveError, same(error));
    c.pet();
    await drainMicrotasks();
    expect(store.started.length, 2);
    store.acknowledgements[1].complete();
    await c.flush();
    expect(store.data.friendship, 2);
    expect(c.lastSaveError, isNull);
    c.dispose();
  });

  test('rapid taps react while saving at most one point per three seconds',
      () async {
    var now = DateTime.utc(2026);
    final store = FakeAppStore(AppSaveData(friendship: 19));
    final controller = AppController(store, now: () => now);
    await controller.initialize();
    for (var tap = 0; tap < 20; tap++) {
      expect(controller.tapPet(), isTrue);
      now = now.add(const Duration(milliseconds: 100));
    }
    expect(controller.state.friendship, 20);
    now = now.add(const Duration(milliseconds: 999));
    expect(controller.tapPet(), isTrue);
    expect(controller.state.friendship, 20);
    now = now.add(const Duration(milliseconds: 1));
    expect(controller.tapPet(), isTrue);
    await controller.flush();
    expect(store.saves.map((save) => save.friendship), [20, 21]);
    controller.dispose();
  });

  test('retrying persistence never repeats a completed reward', () async {
    final store = ControlledAppStore(AppSaveData());
    final c = AppController(store);
    await c.initialize();
    final session = c.beginCare('bathing')!;
    c.completeBath(session);
    await drainMicrotasks();
    store.acknowledgements[0].completeError(StateError('write failed'));
    await expectLater(c.flush(), throwsStateError);
    expect(c.completeBath(session), isFalse);
    expect(c.retrySave(), isTrue);
    await drainMicrotasks();
    store.acknowledgements[1].complete();
    await c.flush();
    expect(c.state.friendship, 6);
    expect(store.data.friendship, 6);
    c.dispose();
  });

  test(
      'disposed controller ignores late load results and cannot accept commands',
      () async {
    final load = Completer<AppSaveData>();
    final store = FakeAppStore(AppSaveData(), loadResult: load.future);
    final c = AppController(store);
    var notifications = 0;
    c.addListener(() => notifications++);
    final future = c.initialize();
    c.dispose();
    load.complete(AppSaveData(coins: 99));
    await future;
    expect(c.state.coins, 20);
    expect(notifications, 0);
    expect(c.pet(), isFalse);
    expect(c.beginCare('bathing'), isNull);
    await c.initialize();
    expect(store.loadCalls, 1);
  });

  for (final fails in [false, true]) {
    test(
        'accepted save settles after dispose without notifications; failure=$fails',
        () async {
      final store = ControlledAppStore(AppSaveData());
      final c = AppController(store);
      await c.initialize();
      var notifications = 0;
      c.addListener(() => notifications++);
      c.pet();
      await drainMicrotasks();
      expect(notifications, 1);
      c.dispose();
      if (fails) {
        store.acknowledgements.single.completeError(StateError('late failure'));
        await expectLater(c.flush(), throwsStateError);
      } else {
        store.acknowledgements.single.complete();
        await c.flush();
        expect(store.data.friendship, 1);
      }
      expect(notifications, 1);
      expect(c.retrySave(), isFalse);
    });
  }

  test('closed learning and care receipts cannot mutate a later session',
      () async {
    final c = AppController(FakeAppStore(AppSaveData()));
    await c.initialize();
    final old = c.beginCare('bathing')!;
    c.closeSession(old);
    final next = c.beginCare('bathing')!;
    expect(c.completeBath(old), isFalse);
    expect(c.completeBath(next), isTrue);
    final lesson = c.beginLearning('かず', 1)!;
    c.closeSession(lesson);
    expect(c.completeLearning(lesson), isNull);
    expect(c.state.coins, 20);
    await c.flush();
    c.dispose();
  });
}
