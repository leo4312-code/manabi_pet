import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/model/outfit.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/features/care/dressing/art.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/features/home/room_layout.dart';
import 'package:manabi_pet/services/pet_catalog.dart';
import 'package:manabi_pet/services/growth_reaction.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app_store.dart';
import 'support/full_entitlements.dart';

void main() {
  final additions = PetCatalog.items.where((item) => item.fullOnly).toList();

  test('expanded purchases, outfits and placement survive reload', () async {
    SharedPreferences.setMockInitialValues({
      SaveKeys.coins: 1000,
      SaveKeys.hasPlant: true,
      SaveKeys.alternateFurniture: ['plant'],
      SaveKeys.outfit: ['pinkRibbon'],
      SaveKeys.friendship: 51,
    });
    final store = SharedPreferencesAppStore();
    final full = AppController(store, entitlements: fullEntitlements());
    await full.initialize();
    expect(full.state.petRoomPosition, PetRoomPosition.roaming);
    expect(full.state.roomSpot(RoomFurniture.plant), RoomSpot.alternate);
    expect(full.state.outfit[OutfitSlot.ribbon], Accessory.pinkRibbon);
    expect(full.setAccessory(OutfitSlot.hat, Accessory.crown), isFalse);
    expect(
        full.arrangeFurniture(RoomFurniture.bed, RoomSpot.original), isFalse);
    for (final item in additions) {
      expect(full.purchase(item.id), isTrue, reason: item.id);
      expect(full.purchase(item.id), isFalse, reason: item.id);
    }
    expect(full.state.coins,
        1000 - additions.fold(0, (n, item) => n + item.price));
    expect(full.setAccessory(OutfitSlot.hat, Accessory.crown), isTrue);
    expect(full.setAccessory(OutfitSlot.hat, Accessory.knitHat), isTrue);
    expect(full.setAccessory(OutfitSlot.shoulders, Accessory.scarf), isTrue);
    expect(full.setAccessory(OutfitSlot.shoulders, Accessory.cape), isTrue);
    expect(full.setAccessory(OutfitSlot.hat, Accessory.starClip), isFalse);
    expect(full.setAccessory(OutfitSlot.ribbon, Accessory.starClip), isTrue);
    expect(full.arrangeFurniture(RoomFurniture.curtains, RoomSpot.alternate),
        isFalse);
    expect(full.arrangeFurniture(RoomFurniture.curtains, RoomSpot.original),
        isTrue);
    expect(
        full.arrangeFurniture(RoomFurniture.bed, RoomSpot.alternate), isTrue);
    expect(full.setPetRoomPosition(PetRoomPosition.right), isTrue);
    await full.flush();
    full.dispose();

    final free = AppController(store);
    await free.initialize();
    expect(free.canEquip(Accessory.knitHat), isFalse);
    expect(free.arrangeFurniture(RoomFurniture.bed, null), isFalse);
    expect(free.setPetRoomPosition(PetRoomPosition.roaming), isFalse);
    expect(free.purchase('crown'), isFalse);
    expect(free.state.petRoomPosition, PetRoomPosition.right);
    free.dispose();

    final restored = AppController(store, entitlements: fullEntitlements());
    await restored.initialize();
    expect(restored.state.outfit, {
      OutfitSlot.hat: Accessory.knitHat,
      OutfitSlot.ribbon: Accessory.starClip,
      OutfitSlot.shoulders: Accessory.cape,
    });
    expect(restored.state.friendship, 51);
    expect(restored.state.ownedExpansion,
        additions.map((item) => item.id).toSet());
    expect(restored.state.roomSpot(RoomFurniture.plant), RoomSpot.alternate);
    expect(restored.state.roomSpot(RoomFurniture.curtains), RoomSpot.original);
    expect(restored.state.roomSpot(RoomFurniture.bed), RoomSpot.alternate);
    expect(restored.setAccessory(OutfitSlot.shoulders, null), isTrue);
    expect(restored.arrangeFurniture(RoomFurniture.curtains, null), isTrue);
    expect(restored.arrangeFurniture(RoomFurniture.bed, null), isTrue);
    expect(restored.setPetRoomPosition(PetRoomPosition.roaming), isTrue);
    await restored.flush();
    final cleared = await store.load();
    expect(cleared.roomSpot(RoomFurniture.bed), isNull);
    expect(cleared.outfit.containsKey(OutfitSlot.shoulders), isFalse);
    expect(cleared.petRoomPosition, PetRoomPosition.roaming);
    restored.dispose();
  });

  test('normal edition cannot buy or equip expansion items', () async {
    final controller = AppController(FakeAppStore(AppSaveData(coins: 1000)));
    await controller.initialize();
    for (final item in additions) {
      expect(controller.purchase(item.id), isFalse, reason: item.id);
    }
    expect(controller.setAccessory(OutfitSlot.ribbon, Accessory.flowerRibbon),
        isFalse);
    expect(controller.state.coins, 1000);
    controller.dispose();
  });

  testWidgets('all new item images decode with transparent corners',
      (tester) async {
    await tester.runAsync(() async {
      expect(additions, hasLength(10));
      for (final item in additions) {
        final data = await rootBundle.load(item.asset!);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        final pixels = (await frame.image.toByteData())!;
        expect(frame.image.width, greaterThan(100));
        expect(pixels.getUint8(3), 0, reason: item.id);
        frame.image.dispose();
        codec.dispose();
      }
      for (final item in Accessory.values.where((item) => item.purchased)) {
        expect(
            additions.singleWhere((product) => product.id == item.name).asset,
            accessoryAsset(item));
      }
    });
  });

  test('furniture slots keep clear lanes except for furnishings on the rug',
      () {
    final items = RoomFurniture.values
        .where((item) => item != RoomFurniture.rug)
        .toList();
    for (var bits = 0; bits < (1 << items.length); bits++) {
      final layout = RoomLayout(const Size(320, 160),
          furniture: items.toSet(),
          alternateFurniture: {
            for (var i = 0; i < items.length; i++)
              if (items[i].hasAlternate && bits & (1 << i) != 0) items[i],
          });
      for (var i = 0; i < items.length; i++) {
        final bounds = layout.furnitureBounds(items[i]);
        expect(bounds.left >= 0 && bounds.right <= 320, isTrue);
        expect(bounds.top >= 0 && bounds.bottom <= 160, isTrue);
        for (final other in items.skip(i + 1)) {
          expect(bounds.overlaps(layout.furnitureBounds(other)), isFalse,
              reason: '${items[i]} and $other');
        }
      }
    }
  });

  testWidgets('shop purchase enables the crown in the dressing dialog',
      (tester) async {
    final store = FakeAppStore(AppSaveData(coins: 100));
    await tester.pumpWidget(
        ManabiPetApp(store: store, entitlements: fullEntitlements()));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.openShop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final crown = find.text('おうかん');
    await tester.scrollUntilVisible(crown, 180,
        scrollable: find
            .descendant(
                of: find.byType(ListView), matching: find.byType(Scrollable))
            .first);
    final buy = find.widgetWithText(FilledButton, '🪙 55');
    await tester.ensureVisible(buy);
    await tester.tap(buy);
    await tester.pump();
    expect(home.controller.state.coins, 45);
    expect(home.controller.owned('crown'), isTrue);
    await tester.tap(find.text('おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    home.careFeatures.dressing.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final chip = find.byKey(const ValueKey(Accessory.crown));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pump();
    expect(home.controller.state.outfit[OutfitSlot.hat], Accessory.crown);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('expanded layers share the character canvas during reactions',
      (tester) async {
    for (final motion in [
      GrowthReaction.jump,
      GrowthReaction.roll,
      GrowthReaction.tilt
    ]) {
      await tester.pumpWidget(MaterialApp(
        home: Center(
            child: Fuwamaru(
          grounded: true,
          mood: 'happy',
          growthMotion: (motion.index, motion),
          outfit: const {
            OutfitSlot.hat: Accessory.crown,
            OutfitSlot.shoulders: Accessory.cape,
          },
        )),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      final body = find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage)
              .assetName
              .endsWith('fuwamaru_happy.png'));
      for (final item in [Accessory.crown, Accessory.cape]) {
        final layer = find.byWidgetPredicate(
            (widget) => widget is AccessoryLayer && widget.item == item);
        expect(tester.getRect(layer), tester.getRect(body));
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in [const Size(390, 720), const Size(1024, 768)]) {
    testWidgets('$size room positions and new furniture work during editing',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = FakeAppStore(AppSaveData(ownedExpansion: {'bed'}));
      await tester.pumpWidget(
          ManabiPetApp(store: store, entitlements: fullEntitlements()));
      await tester.pump();
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      final pet = find.byKey(const ValueKey('home-room-pet'));
      final center = tester.getCenter(pet).dx;
      home.openRoom();
      await tester.pump();

      Future<void> choose(String key) async {
        final chip = find.byKey(ValueKey(key));
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pump();
      }

      await choose('decorate-pet-left');
      expect(tester.getCenter(pet).dx, lessThan(center));
      await choose('decorate-bed');
      await choose('decorate-spot-original');
      expect(find.byKey(const ValueKey('home-room-bed')), findsOneWidget);
      await choose('decorate-pet-right');
      final right = tester.getCenter(pet).dx;
      expect(right, greaterThan(center));
      final done = find.text('おへやへ');
      await tester.ensureVisible(done);
      await tester.tap(done);
      await tester.pump();
      await tester.pump(const Duration(seconds: 20));
      expect(tester.getCenter(pet).dx, right);
      expect(home.controller.state.petRoomPosition, PetRoomPosition.right);
      home.openRoom();
      await tester.pump();
      await choose('decorate-pet-roaming');
      expect(home.controller.state.petRoomPosition, PetRoomPosition.roaming);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
