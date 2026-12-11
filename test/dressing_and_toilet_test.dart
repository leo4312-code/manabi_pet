import 'package:manabi_pet/services/growth_reaction.dart';
import 'support/full_entitlements.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/model/outfit.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/features/care/dressing/art.dart';
import 'package:manabi_pet/features/care/toilet/toilet_dialog.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app_store.dart';

Future<void> frame(WidgetTester tester, [int ms = 350]) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
}

Future<void> select(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await frame(tester);
}

void main() {
  test('legacy preferences, outfit restore and removing last item', () async {
    SharedPreferences.setMockInitialValues({
      SaveKeys.coins: 38,
      SaveKeys.friendship: 22,
      SaveKeys.clearedLevels: ['1'],
    });
    final store = SharedPreferencesAppStore();
    final first = AppController(store, entitlements: fullEntitlements());
    await first.initialize();
    expect(first.state.outfit, isEmpty);
    expect(first.setAccessory(OutfitSlot.hat, Accessory.pinkRibbon), isFalse);
    expect(first.setAccessory(OutfitSlot.hat, Accessory.beret), isTrue);
    expect(first.setAccessory(OutfitSlot.hat, Accessory.pointedHat), isTrue);
    expect(first.setAccessory(OutfitSlot.ribbon, Accessory.blueRibbon), isTrue);
    await first.flush();
    first.dispose();

    final restarted = AppController(store, entitlements: fullEntitlements());
    await restarted.initialize();
    expect(restarted.state.outfit, {
      OutfitSlot.hat: Accessory.pointedHat,
      OutfitSlot.ribbon: Accessory.blueRibbon,
    });
    expect(restarted.state.coins, 38);
    expect(restarted.state.friendship, 22);
    expect(restarted.state.clearedLevels, {1});
    restarted.setAccessory(OutfitSlot.hat, null);
    restarted.setAccessory(OutfitSlot.ribbon, null);
    await restarted.flush();
    expect((await store.load()).outfit, isEmpty);
    restarted.dispose();
  });

  testWidgets('all accessory and toilet sprites are packaged PNGs',
      (tester) async {
    await tester.runAsync(() async {
      for (final path in [
        ...Accessory.values
            .where((item) => !item.purchased)
            .map(accessoryAsset),
        for (final name in [
          'toilet',
          'fuwamaru_sitting',
          'flush_button',
          'fuwamaru_washing',
          'sink_faucet',
          'water_drops',
          'soap_bubbles',
        ])
          'assets/toilet/$name.png',
      ]) {
        final data = await rootBundle.load(path);
        expect(data.getUint32(0), 0x89504e47, reason: path);
        expect((data.getUint32(16), data.getUint32(20)), (724, 724),
            reason: path);
      }
    });
  });

  testWidgets('standing expressions and motions move outfit with the body',
      (tester) async {
    Finder asset(String path) => find.byWidgetPredicate((widget) =>
        widget is Image && (widget.image as AssetImage).assetName == path);
    final hat = asset(accessoryAsset(Accessory.beret));
    final ribbon = asset(accessoryAsset(Accessory.pinkRibbon));
    for (final mood in ['normal', 'happy', 'shy', 'surprised', 'thinking']) {
      for (final reaction in GrowthReaction.values) {
        await tester.pumpWidget(MaterialApp(
          home: Center(
            child: Fuwamaru(
              mood: mood,
              growthMotion: (reaction.index, reaction),
              outfit: const {
                OutfitSlot.hat: Accessory.beret,
                OutfitSlot.ribbon: Accessory.pinkRibbon,
              },
            ),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 250));
        final sprite = reaction == GrowthReaction.joy ? 'happy' : mood;
        final body = asset('assets/characters/fuwamaru_$sprite.png');
        expect(tester.getRect(hat), tester.getRect(body));
        expect(tester.getRect(ribbon), tester.getRect(body));
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('feeding keeps the outfit and cake shows a heart',
      (tester) async {
    const outfit = {
      OutfitSlot.hat: Accessory.beret,
      OutfitSlot.ribbon: Accessory.pinkRibbon,
      OutfitSlot.pouch: Accessory.flowerPouch,
    };
    final store = FakeAppStore(
        AppSaveData(apples: 1, strawberries: 1, cakes: 1, outfit: outfit));
    await tester.pumpWidget(
        ManabiPetApp(entitlements: fullEntitlements(), store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));

    for (final food in ['apple', 'strawberry', 'cake']) {
      home.careFeatures.feeding.feed(food);
      await frame(tester);
      final pet = find.byType(Fuwamaru);
      final body = find.descendant(
        of: pet,
        matching: find.byWidgetPredicate((widget) =>
            widget is Image &&
            (widget.image as AssetImage).assetName ==
                'assets/characters/fuwamaru_eating_$food.png'),
      );
      expect(body, findsOneWidget);
      for (final item in outfit.values) {
        final layer = find.descendant(
          of: pet,
          matching: find.byWidgetPredicate(
              (widget) => widget is AccessoryLayer && widget.item == item),
        );
        expect(tester.getRect(layer), tester.getRect(body));
      }
      if (food == 'cake') {
        expect(find.descendant(of: pet, matching: find.text('💖')),
            findsOneWidget);
        expect(
            find.descendant(of: pet, matching: find.text('🍰')), findsNothing);
      }
      await tester.pump(const Duration(seconds: 3));
      expect(home.controller.state.outfit, outfit);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'narrow dressing preview switches, removes and retains items during meals',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 680));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(
        ManabiPetApp(entitlements: fullEntitlements(), store: store));
    await frame(tester);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.petting.tap();
    await tester.pump();
    expect(home.petMood, isNot('normal'));
    final initialFriendship = home.controller.state.friendship;
    await select(tester, find.text('おせわ'));
    await select(tester, find.text('🎀 きせかえ'));
    expect(home.petMood, 'normal');
    final dialog = find.byType(AlertDialog);
    Finder item(Accessory item) => find.byKey(ValueKey(item));
    Iterable<String> previewAssets() => tester
        .widgetList<Image>(
            find.descendant(of: dialog, matching: find.byType(Image)))
        .map((image) => (image.image as AssetImage).assetName);
    await select(tester, item(Accessory.beret));
    expect(previewAssets(), contains(accessoryAsset(Accessory.beret)));
    await select(tester, item(Accessory.strawHat));
    await select(tester, item(Accessory.blueRibbon));
    await select(tester, item(Accessory.bearPouch));
    expect(
        previewAssets(),
        containsAllInOrder([
          'assets/characters/fuwamaru_normal.png',
          accessoryAsset(Accessory.bearPouch),
          accessoryAsset(Accessory.strawHat),
          accessoryAsset(Accessory.blueRibbon),
        ]));
    expect(previewAssets(), isNot(contains(accessoryAsset(Accessory.beret))));
    await select(tester, find.byKey(const ValueKey(OutfitSlot.ribbon)));
    expect(
        previewAssets(), isNot(contains(accessoryAsset(Accessory.blueRibbon))));
    expect(home.controller.state.friendship, initialFriendship);
    expect(home.controller.state.coins, 20);
    await select(tester, find.text('おへやへ'));
    expect(find.byType(Fuwamaru), findsOneWidget);
    expect(tester.widget<Fuwamaru>(find.byType(Fuwamaru)).outfit.values,
        unorderedEquals([Accessory.strawHat, Accessory.bearPouch]));
    home.careFeatures.feeding.feed('apple');
    await frame(tester);
    expect(
        tester
            .widgetList<Image>(find.byType(Image))
            .map((image) => (image.image as AssetImage).assetName),
        contains(accessoryAsset(Accessory.strawHat)));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'toilet flow rejects out of order and repeated taps, then awards once',
      (tester) async {
    final store = FakeAppStore(AppSaveData(friendship: 10));
    await tester.pumpWidget(
        ManabiPetApp(entitlements: fullEntitlements(), store: store));
    await frame(tester);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    final features = home.careFeatures;
    await select(tester, find.text('おせわ'));
    await select(tester, find.text('🚽 トイレ'));
    expect(find.text('トイレに すわったよ'), findsOneWidget);
    expect(find.text('みずを ながす'), findsNothing);
    expect(find.text('てを あらう'), findsNothing);
    await features.bathing.open();
    await features.napping.open();
    features.feeding.feed('apple');
    expect(home.controller.state.apples, 1);

    final flush = find.text('みずを ながす');
    final wash = find.text('てを あらう');
    Future<void> runFlow() async {
      await tester.pump(ToiletDialog.sittingDuration);
      await tester.tap(flush);
      await tester.tap(flush);
      await tester.pump();
      expect(wash, findsNothing);
      await tester.pump(ToiletDialog.flushDuration);
      expect(flush, findsNothing);
      await tester.tap(wash);
      await tester.tap(wash);
      await tester.pump();
      expect(find.text('じょうずに できたね！'), findsNothing);
      await tester.pump(ToiletDialog.washDuration);
      expect(find.text('じょうずに できたね！'), findsOneWidget);
    }

    await runFlow();
    expect(home.controller.state.friendship, 14);
    expect(home.controller.state.coins, 20);
    await tester.pump(const Duration(seconds: 3));
    expect(home.controller.state.friendship, 14);
    await select(tester, find.text('おへやへ'));
    expect(find.byType(ToiletDialog), findsNothing);
    features.toilet.open();
    await frame(tester);
    await tester.pump(ToiletDialog.sittingDuration);
    await tester.tap(flush);
    await tester.pump();
    await tester.pump(ToiletDialog.flushDuration);
    await tester.tap(wash);
    await tester.pump();
    await select(tester, find.text('おへやへ'));
    await tester.pump(ToiletDialog.washDuration);
    expect(home.controller.state.friendship, 14);

    features.toilet.open();
    await frame(tester);
    await runFlow();
    expect(home.controller.state.friendship, 18);
    await select(tester, find.text('おへやへ'));
    features.feeding.feed('apple');
    await frame(tester);
    expect(home.controller.state.apples, 0);
    await features.toilet.open();
    expect(find.byType(ToiletDialog), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
