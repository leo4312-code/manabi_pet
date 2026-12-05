import 'support/full_entitlements.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/features/home/room_layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app_store.dart';

void main() {
  test('legacy flags and alternate spots survive reload without changing coins',
      () async {
    SharedPreferences.setMockInitialValues({
      SaveKeys.coins: 44,
      SaveKeys.hasPlant: true, // Original saves inferred placement for flowers.
      SaveKeys.hasLamp: true,
      SaveKeys.lampPlaced: false,
      SaveKeys.rugPlaced: true, // Ignore visibility for an unowned item.
    });
    final store = SharedPreferencesAppStore();
    var controller = AppController(store, entitlements: fullEntitlements());
    await controller.initialize();

    expect(controller.state.roomSpot(RoomFurniture.plant), RoomSpot.original);
    expect(controller.state.roomSpot(RoomFurniture.lamp), isNull);
    expect(controller.state.roomSpot(RoomFurniture.rug), isNull);
    expect(controller.arrangeFurniture(RoomFurniture.rug, RoomSpot.alternate),
        isFalse);
    expect(controller.arrangeFurniture(RoomFurniture.plant, RoomSpot.alternate),
        isTrue);
    expect(controller.arrangeFurniture(RoomFurniture.lamp, RoomSpot.original),
        isTrue);
    await controller.flush();
    controller.dispose();

    controller = AppController(store, entitlements: fullEntitlements());
    await controller.initialize();
    expect(controller.state.roomSpot(RoomFurniture.plant), RoomSpot.alternate);
    expect(controller.state.roomSpot(RoomFurniture.lamp), RoomSpot.original);
    expect(controller.arrangeFurniture(RoomFurniture.plant, null), isTrue);
    await controller.flush();
    controller.dispose();

    final restored = await store.load();
    expect(restored.roomSpot(RoomFurniture.plant), isNull);
    expect(restored.hasPlant, isTrue);
    expect(restored.coins, 44);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(SaveKeys.plantPlaced), isFalse);
    expect(prefs.getStringList(SaveKeys.alternateFurniture), isEmpty);
  });

  test('all eight placement combinations use separate furniture lanes', () {
    final legacy = RoomFurniture.values.where((item) => !item.expanded);
    for (var bits = 0; bits < 8; bits++) {
      final layout = RoomLayout(const Size(320, 160),
          furniture: legacy.toSet(),
          alternateFurniture: {
            for (final item in legacy)
              if ((bits & (1 << item.index)) != 0) item,
          });
      final bounds = legacy.map(layout.furnitureBounds).toList();
      for (var a = 0; a < bounds.length; a++) {
        for (var b = a + 1; b < bounds.length; b++) {
          expect(bounds[a].overlaps(bounds[b]), isFalse);
        }
      }
    }
  });

  for (final size in [const Size(390, 720), const Size(1024, 768)]) {
    testWidgets('place, move and remove live in ${size.width} × ${size.height}',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = FakeAppStore(AppSaveData(coins: 42, hasLamp: true));
      await tester.pumpWidget(
          ManabiPetApp(entitlements: fullEntitlements(), store: store));
      await tester.pump();
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      final lamp = find.byKey(const ValueKey('home-room-lamp'));

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pump();
      }

      await tap(find.text('もようがえ'));
      expect(find.text('おせわ'), findsNothing);
      final rug = find.byKey(const ValueKey('decorate-rug'));
      expect(tester.widget<ChoiceChip>(rug).onSelected, isNull);
      await tap(find.byKey(const ValueKey('decorate-lamp')));
      await tap(find.byKey(const ValueKey('decorate-spot-original')));
      final original = tester.getRect(lamp);
      await tap(find.byKey(const ValueKey('decorate-spot-alternate')));
      expect(tester.getRect(lamp).center.dx, greaterThan(original.center.dx));
      expect(tester.getRect(lamp).bottom, greaterThan(original.bottom));
      await tap(find.byKey(const ValueKey('decorate-spot-remove')));
      expect(lamp, findsNothing);
      expect(home.coins, 42);
      expect(home.hasLamp, isTrue);
      expect(store.saves, hasLength(3));
      await tap(find.text('おへやへ'));
      expect(find.text('おせわ'), findsOneWidget);
      expect(home.careCoordinator.active, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('feeding prevents entry and edit mode pauses free roaming',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(
        ManabiPetApp(entitlements: fullEntitlements(), store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.feeding.feed('apple');
    home.openRoom();
    await tester.pump();
    expect(find.text('🏡 もようがえ'), findsNothing);
    await tester.pump(const Duration(milliseconds: 2450));

    // Let an autonomous action acquire the care lease, then open the editor.
    for (var i = 0; i < 36 && home.careCoordinator.active == null; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    final roaming = home.careCoordinator.active!;
    expect(roaming.action.id, 'idle-growth');
    home.openRoom();
    await tester.pump();
    expect(roaming.isEnded, isTrue);
    final editing = home.careCoordinator.active!;
    expect(editing.action.id, 'room-decoration');
    final pet = find.byKey(const ValueKey('home-room-pet'));
    final pausedX = tester.getCenter(pet).dx;
    home.careFeatures.petting.tap();
    await tester.pump(const Duration(seconds: 30));
    expect(tester.getCenter(pet).dx, pausedX);
    expect(home.careCoordinator.active, same(editing));
    expect(store.saves, hasLength(1));
    final done = find.text('おへやへ');
    await tester.ensureVisible(done);
    await tester.tap(done);
    await tester.pump();
    expect(editing.isEnded, isTrue);
    for (var i = 0; i < 36 && home.careCoordinator.active == null; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(home.careCoordinator.active?.action.id, 'idle-growth');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
