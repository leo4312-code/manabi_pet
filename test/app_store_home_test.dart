import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart'
    show HomeScreenState;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/legacy_save_codec.dart';
import 'package:manabi_pet/main.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/games/shape_game.dart';
import 'package:manabi_pet/features/care/bathing/bathing_dialog.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/features/care/napping/nap_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bathing_gestures.dart';
import 'support/fake_app_store.dart';
import 'support/inspect_save_data.dart';
import 'support/legacy_persistence_fixtures.dart';
import 'support/napping_actions.dart';

void main() {
  const codec = LegacySaveCodec();

  testWidgets('FakeStore restores every field and bypasses SharedPreferences',
      (tester) async {
    SharedPreferences.setMockInitialValues({'sentinel': 'untouched'});
    final store = FakeAppStore(codec.decode(legacyFixture('full', 'input')));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    expect(inspectSaveData(home), legacyInitialState('full'));
    expect(store.loadCalls, 1);
    expect(store.saves, isEmpty);
    home.careFeatures.petting.tap();
    await tester.pump();
    expect(store.saves.length, 1);
    final expected = legacyInitialState('full')..['friendship'] = 34;
    expect(inspectSaveData(store.saves.single), expected);
    expect(() => home.clearedLevels.add(9), throwsUnsupportedError);
    expect(store.saves.single.clearedLevels, isNot(contains(9)));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final dynamic restored = tester.state(find.byType(HomeScreen));
    expect(inspectSaveData(restored), expected);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'sentinel'});
    expect(prefs.getString('sentinel'), 'untouched');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('asynchronous loading keeps the original loading screen',
      (tester) async {
    final result = Completer<AppSaveData>();
    final store = FakeAppStore(AppSaveData(), loadResult: result.future);
    await tester.pumpWidget(ManabiPetApp(store: store));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(Fuwamaru), findsNothing);
    expect(store.saves, isEmpty);
    result.complete(codec.decode(legacyFixture('full', 'input')));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    expect(inspectSaveData(home), legacyInitialState('full'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('late loading after disposal does not update the screen or save',
      (tester) async {
    final result = Completer<AppSaveData>();
    final store = FakeAppStore(AppSaveData(), loadResult: result.future);
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pumpWidget(const SizedBox.shrink());
    result.complete(AppSaveData(coins: 55));
    await tester.pump();
    expect(store.saves, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending save does not delay a tap update or merge save calls',
      (tester) async {
    final ack = Completer<void>();
    final store = FakeAppStore(AppSaveData(), saveAck: ack.future);
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.petting.tap();
    home.careFeatures.petting.stroke();
    await tester.pump();
    expect(home.friendship, 2);
    expect(store.saves.map((data) => data.friendship), [1]);
    ack.complete();
    await home.controller.flush();
    expect(store.saves.map((data) => data.friendship), [1, 2]);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('feeding saves once at the existing inventory/friendship update',
      (tester) async {
    final store = FakeAppStore(AppSaveData(friendship: 10));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    await tester.tap(find.text('おせわ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(store.saves, isEmpty);
    await tester.tap(find.text('🍎 りんご　× 1'));
    await tester.pump();
    expect(store.saves.length, 1);
    expect(store.saves.single.apples, 0);
    expect(store.saves.single.friendship, 14);
    expect(store.saves.single.coins, 20);
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'cancelled care never saves, completed bath and nap save once each',
      (tester) async {
    final store = FakeAppStore(AppSaveData(friendship: 10));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    for (final nap in [false, true]) {
      if (nap) {
        home.careFeatures.napping.open();
      } else {
        home.careFeatures.bathing.open();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('やめて おへやへ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(store.saves, isEmpty);
    home.careFeatures.bathing.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await rubBath(tester);
    await tester.tap(find.text('🚿 シャワーを あびる'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2400));
    await rubBath(tester);
    tester.widget<BathingDialog>(find.byType(BathingDialog)).onCompleted();
    await tester.pump();
    expect(store.saves.length, 1);
    expect(store.saves.single.friendship, 16);
    await tester.tap(find.text('おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await startNapFromHome(tester);
    await wakeNap(tester);
    tester.widget<NapDialog>(find.byType(NapDialog)).onCompleted('duplicate');
    await tester.pump();
    expect(store.saves.length, 2);
    expect(store.saves.last.friendship, 21);
    await returnFromNap(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('purchase saves its existing coin and stock changes once',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.openShop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(store.saves, isEmpty);
    await tester.tap(find.text('🪙 5'));
    await tester.pump();
    expect(store.saves.length, 1);
    expect(store.saves.single.coins, 15);
    expect(store.saves.single.apples, 2);
    await tester.tap(find.text('おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'learning completion saves reward, progress and support records together',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.openShapeGame(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final dialog = tester.widget<ShapeGameDialog>(find.byType(ShapeGameDialog));
    Navigator.of(tester.element(find.byType(ShapeGameDialog))).pop();
    dialog.onActivity!(2, 1);
    dialog.onCompleted();
    await tester.pump();
    expect(store.saves.length, 1);
    final data = store.saves.single;
    expect(data.coins, 30);
    expect(data.shapeClearedLevels, {1});
    expect(data.shapeLastCleared.keys, {1});
    expect(data.sessionCompletions['かたち'], 1);
    expect(data.v11Mistakes['かたち'], 2);
    expect(data.v11Hints['かたち'], 1);
    expect(data.latestTopic, 'かたち');
    expect(data.latestActivity, isNotNull);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'kana answers save before session completion and survive cancellation',
      (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final channels = <MethodChannel>[
      const MethodChannel('xyz.luan/audioplayers'),
      const MethodChannel('xyz.luan/audioplayers.global'),
      const MethodChannel('xyz.luan/audioplayers.global/events'),
    ];
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['playerId'];
          final events = MethodChannel('xyz.luan/audioplayers/events/$id');
          channels.add(events);
          messenger.setMockMethodCallHandler(events, (_) async => null);
        }
        return null;
      });
    }
    addTearDown(() {
      for (final channel in channels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.openHiraganaGame(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final dialog =
        tester.widget<HiraganaGameDialog>(find.byType(HiraganaGameDialog));
    dialog.onLetterResult!('あ', true, false);
    dialog.onLetterResult!('い', false, true);
    await tester.pump();
    expect(store.saves.length, 2);
    expect(store.saves.last.kanaAttempts, {'あ': 1, 'い': 1});
    expect(store.saves.last.kanaFirstTryCorrect, {'あ': 1});
    expect(store.saves.last.kanaHintUses, {'い': 1});
    expect(store.saves.last.sessionCompletions['もじ'] ?? 0, 0);
    expect(store.saves.last.coins, 20);
    await tester.tap(find.text('もどる'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(store.saves.length, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
