import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/model/outfit.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/care/dressing/art.dart';
import 'package:manabi_pet/features/care/petting/pet_interaction.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';
import 'support/full_entitlements.dart';

final _hit = find.byKey(const ValueKey('home-room-pet'));
Fuwamaru _pet(WidgetTester tester) =>
    tester.widget<Fuwamaru>(find.byType(Fuwamaru).first);
HomeScreenState _home(WidgetTester tester) =>
    tester.state<HomeScreenState>(find.byType(HomeScreen));

Future<void> _waitForWalking(WidgetTester tester) async {
  for (var i = 0; i < 200; i++) {
    final x = tester.getCenter(_hit).dx;
    await tester.pump(const Duration(milliseconds: 250));
    if ((tester.getCenter(_hit).dx - x).abs() > .2 &&
        _pet(tester).growthMotion == null) {
      return;
    }
  }
  fail('Fuwamaru did not resume walking within 50 seconds');
}

void main() {
  testWidgets('an opaque route stops walking and popping it resumes normally',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    await _waitForWalking(tester);
    final home = _home(tester);
    final navigator = Navigator.of(tester.element(find.byType(HomeScreen)));
    navigator.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('別の画面'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 30));
    expect(home.careCoordinator.active, isNull);
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _waitForWalking(tester);
    expect(store.saves, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a tap during walking replaces its lease and awards exactly once',
      (tester) async {
    final store = FakeAppStore(AppSaveData(friendship: 20, outfit: const {
      OutfitSlot.hat: Accessory.beret,
      OutfitSlot.ribbon: Accessory.pinkRibbon,
    }));
    await tester.pumpWidget(
        ManabiPetApp(store: store, entitlements: fullEntitlements()));
    Finder asset(String path) => find.byWidgetPredicate((widget) =>
        widget is Image && (widget.image as AssetImage).assetName == path);
    void expectOutfitAligned() {
      final body = asset('assets/characters/fuwamaru_${_pet(tester).mood}.png');
      for (final item in [Accessory.beret, Accessory.pinkRibbon]) {
        expect(
            tester.getRect(asset(accessoryAsset(item))), tester.getRect(body));
      }
    }

    await tester.pump();
    await _waitForWalking(tester);
    expectOutfitAligned();
    await tester.tap(_hit);
    await tester.pump();
    final x = tester.getCenter(_hit).dx;
    expectOutfitAligned();
    expect(_home(tester).careCoordinator.active?.action.id, 'tap');
    expect(_home(tester).friendship, 21);
    expect(store.saves, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(tester.getCenter(_hit).dx, x);
    await _waitForWalking(tester);
    expectOutfitAligned();
    expect(_home(tester).friendship, 21);
    expect(store.saves, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in [
    const Size(1180, 820),
    const Size(1024, 768),
    const Size(390, 720)
  ]) {
    testWidgets(
        '$size: walking stays on the floor, inside the room and above menus',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = FakeAppStore(AppSaveData(
          friendship: 80,
          hasLamp: true,
          lampPlaced: true,
          hasPlant: true,
          plantPlaced: true,
          hasRug: true,
          rugPlaced: true));
      await tester.pumpWidget(ManabiPetApp(store: store));
      await tester.pump();
      final scene = tester.getRect(find.byKey(const ValueKey('home-room-art')));
      final footY =
          tester.getRect(_hit).top + tester.getRect(_hit).height * .86;
      final gestureState = tester.state(find.byType(PetInteraction));
      final petState = tester.state(find.byType(Fuwamaru));
      await _waitForWalking(tester);
      final firstX = tester.getCenter(_hit).dx;
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final hitRect = tester.getRect(_hit);
        expect(scene.contains(hitRect.topLeft), isTrue);
        expect(scene.contains(hitRect.bottomRight), isTrue);
        expect(hitRect.top + hitRect.height * .86, closeTo(footY, .001));
        if (_pet(tester).growthMotion == null) {
          final art = tester.getRect(find.byType(Fuwamaru));
          expect(art.top + art.height * .86, closeTo(footY, .01));
          expect(_pet(tester).grounded, isTrue);
        }
      }
      expect(tester.getCenter(_hit).dx, isNot(closeTo(firstX, .1)));
      expect(tester.state(find.byType(PetInteraction)), same(gestureState));
      expect(tester.state(find.byType(Fuwamaru)), same(petState));
      final menu = find.ancestor(
          of: find.text('まなぶ'), matching: find.byType(FilledButton));
      expect(tester.getRect(_hit).bottom, lessThan(tester.getRect(menu).top));
      expect(_home(tester).friendship, 80);
      expect(store.saves, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'a held pointer immediately stops walking; cancellation resumes without rewards',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    await _waitForWalking(tester);
    final finger = await tester.startGesture(tester.getCenter(_hit));
    await tester.pump();
    final pausedX = tester.getCenter(_hit).dx;
    await tester.pump(const Duration(seconds: 25));
    expect(tester.getCenter(_hit).dx, pausedX);
    expect(_home(tester).careCoordinator.active, isNull);
    expect(store.saves, isEmpty);
    await finger.cancel();
    await tester.pump();
    await _waitForWalking(tester);
    expect(store.saves, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final learning in [false, true]) {
    testWidgets(
        '${learning ? 'learning' : 'shop'} cancels active walking and returning restarts it',
        (tester) async {
      final store = FakeAppStore(AppSaveData());
      await tester.pumpWidget(ManabiPetApp(store: store));
      await tester.pump();
      await _waitForWalking(tester);
      final home = _home(tester);
      if (learning) {
        home.openLearning();
      } else {
        home.openShop();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final pausedX = tester.getCenter(_hit).dx;
      await tester.pump(const Duration(seconds: 30));
      expect(tester.getCenter(_hit).dx, pausedX);
      expect(home.careCoordinator.active, isNull);
      expect(_pet(tester).growthMotion, isNull);
      await tester.tap(find.text('おへやへ').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await _waitForWalking(tester);
      expect(store.saves, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'backgrounding stops an active motion and resume starts only one behavior',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    await _waitForWalking(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    final pausedX = tester.getCenter(_hit).dx;
    await tester.pump(const Duration(seconds: 30));
    expect(tester.getCenter(_hit).dx, pausedX);
    expect(_home(tester).careCoordinator.active, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await _waitForWalking(tester);
    expect(store.saves, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'feeding preempts movement without changing its duration or reward',
      (tester) async {
    final store = FakeAppStore(AppSaveData(apples: 1));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    await _waitForWalking(tester);
    final home = _home(tester);
    home.careFeatures.feeding.feed('apple');
    await tester.pump();
    final x = tester.getCenter(_hit).dx;
    expect(_pet(tester).mood, 'eating');
    expect(_pet(tester).growthMotion, isNull);
    await tester.pump(const Duration(milliseconds: 2399));
    expect(_pet(tester).mood, 'eating');
    expect(tester.getCenter(_hit).dx, x);
    await tester.pump(const Duration(milliseconds: 1));
    expect(_pet(tester).mood, 'normal');
    final friendship = home.friendship;
    expect(store.saves, hasLength(1));
    await _waitForWalking(tester);
    expect(home.friendship, friendship);
    expect(store.saves, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'rotation during walking preserves states and clamps the new range',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1180, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ManabiPetApp(store: FakeAppStore(AppSaveData())));
    await tester.pump();
    await _waitForWalking(tester);
    final petState = tester.state(find.byType(Fuwamaru));
    await tester.binding.setSurfaceSize(const Size(390, 720));
    await tester.pump();
    final scene = tester.getRect(find.byKey(const ValueKey('home-room-art')));
    expect(scene.contains(tester.getTopLeft(_hit)), isTrue);
    expect(scene.contains(tester.getBottomRight(_hit)), isTrue);
    expect(tester.state(find.byType(Fuwamaru)), same(petState));
    await _waitForWalking(tester);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('disabled animations never schedule free actions',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: HomeScreen(store: store),
    )));
    await tester.pump();
    final x = tester.getCenter(_hit).dx;
    await tester.pump(const Duration(seconds: 60));
    expect(tester.getCenter(_hit).dx, x);
    expect(_home(tester).careCoordinator.active, isNull);
    expect(store.saves, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
