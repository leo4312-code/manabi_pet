import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/main.dart' as legacy;
import 'package:manabi_pet/features/care/bathing/bathing_dialog.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/features/care/napping/nap_dialog.dart';
import 'package:manabi_pet/features/care/petting/pet_interaction.dart';

import 'support/fake_app_store.dart';
import 'support/napping_actions.dart';

void main() {
  Future<FakeAppStore> showHome(WidgetTester tester) async {
    final store = FakeAppStore(
        AppSaveData(coins: 42, apples: 3, friendship: 20, hasBall: true));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    return store;
  }

  Future<void> openMenu(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> closeMenu(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('legacy exports, theme and injected store remain compatible',
      (tester) async {
    expect(identical(legacy.ManabiPetApp, ManabiPetApp), isTrue);
    expect(identical(legacy.HomeScreen, HomeScreen), isTrue);
    final store =
        FakeAppStore(AppSaveData(coins: 42, apples: 3, friendship: 20));
    await tester.pumpWidget(legacy.ManabiPetApp(store: store));
    await tester.pump();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'まなびペット');
    expect(app.debugShowCheckedModeBanner, isFalse);
    expect(app.theme!.useMaterial3, isTrue);
    expect(
        app.theme!.colorScheme,
        ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFF8CCFD3))
            .colorScheme);
    expect(find.text('🪙 42'), findsOneWidget);
    expect(find.text('🍎 3'), findsOneWidget);
    expect(find.text('❤️ なかよし  20'), findsOneWidget);
    expect(store.loadCalls, 1);
    expect(store.saves, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final menu in <(String, String, String)>[
    ('まなぶ', 'なにを まなぶ？', 'おへやへ'),
    ('おせわ', '🍽️ ふわまるの おせわ', 'もどる'),
    ('おひるね', '🌙 ふわまるの おひるね', 'やめて おへやへ'),
    ('おみせ', '🛍️ ふわまるの おみせ', 'おへやへ'),
    ('あそぶ', '🧸 なにで あそぶ？', 'もどる'),
    ('もようがえ', '🏡 もようがえ', 'おへやへ'),
  ]) {
    testWidgets('home menu ${menu.$1} opens and returns without reloading',
        (tester) async {
      final store = await showHome(tester);
      final home = tester.state(find.byType(HomeScreen));
      await openMenu(tester, menu.$1);
      expect(find.text(menu.$2), findsOneWidget);
      await closeMenu(tester, menu.$3);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.state(find.byType(HomeScreen)), same(home));
      expect(store.loadCalls, 1);
      expect(store.saves, isEmpty);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('header long press still opens the parent learning report',
      (tester) async {
    final store = await showHome(tester);
    await tester.longPress(find.text('🔒 おとな'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('保護者向け まなびレポート'), findsOneWidget);
    await closeMenu(tester, 'とじる');
    expect(store.saves, isEmpty);
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final subject in <(String, String)>[
    ('🍎 かずを まなぼう', 'かず'),
    ('🔶 かたちを まなぼう', 'かたち'),
    ('🧺 なかまわけを しよう', 'なかまわけ'),
    ('🌷 おはなを ならべよう', 'ならびかた'),
    ('🔤 もじを まなぼう', 'もじ'),
  ]) {
    testWidgets(
        'learning ${subject.$2} level selection and back remain reachable',
        (tester) async {
      final store = await showHome(tester);
      await openMenu(tester, 'まなぶ');
      await tester.ensureVisible(find.text(subject.$1));
      await tester.tap(find.text(subject.$1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('${subject.$2}を まなぼう'), findsOneWidget);
      await closeMenu(tester, 'もどる');
      expect(find.text('なにを まなぶ？'), findsOneWidget);
      await closeMenu(tester, 'おへやへ');
      expect(store.saves, isEmpty);
      expect(store.loadCalls, 1);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('home, gesture and character states survive parent rebuilds',
      (tester) async {
    final store =
        FakeAppStore(AppSaveData(coins: 200, apples: 3, friendship: 20));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    final gesture = tester.state(find.byType(PetInteraction));
    final character = tester.state(find.byType(Fuwamaru));
    home.careFeatures.petting.tap();
    await tester.pump();
    expect(home.controller.purchase('plant'), isTrue);
    expect(home.controller.purchase('rug'), isTrue);
    expect(home.controller.purchase('lamp'), isTrue);
    await tester.pump();
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    expect(tester.state(find.byType(HomeScreen)), same(home));
    expect(tester.state(find.byType(PetInteraction)), same(gesture));
    expect(tester.state(find.byType(Fuwamaru)), same(character));
    expect(home.friendship, 21);
    expect(find.byKey(const ValueKey('home-room-plant')), findsOneWidget);
    expect(store.loadCalls, 1);
    expect(store.saves.length, 4);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final nap in [false, true]) {
    testWidgets(
        '${nap ? 'nap' : 'bath'} session survives background home rebuild',
        (tester) async {
      final store = await showHome(tester);
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      if (nap) {
        await openMenu(tester, 'おひるね');
        await tuckInNap(tester);
      } else {
        await openMenu(tester, 'おせわ');
        await tester.tap(find.text('🛁 おふろ（むりょう）'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final area = find.byKey(const ValueKey('bathing-touch-area'));
        final finger = await tester.startGesture(tester.getCenter(area));
        await finger.moveBy(const Offset(30, 0));
        await finger.moveBy(const Offset(40, 0));
        await finger.up();
        await tester.pump();
      }
      final modal = nap ? find.byType(NapDialog) : find.byType(BathingDialog);
      final sessionState = tester.state(modal);
      double foam() => (tester
              .widget<CustomPaint>(
                  find.byKey(const ValueKey('bathing-effects')))
              .painter! as BathingEffectsPainter)
          .foam;
      final progress = nap ? null : foam();
      if (!nap) expect(progress, inExclusiveRange(0, 1));
      final registry = home.careFeatures;
      await tester.pumpWidget(ManabiPetApp(store: store));
      await tester.pump();
      expect(tester.state(find.byType(HomeScreen)), same(home));
      expect(tester.state(modal), same(sessionState));
      expect(home.careFeatures, same(registry));
      if (nap) {
        expect(find.text('ねる'), findsOneWidget);
      } else {
        expect(foam(), progress);
      }
      expect(store.loadCalls, 1);
      expect(store.saves, isEmpty);
      await closeMenu(tester, 'やめて おへやへ');
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('small screens can scroll to the room menu and navigate back',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = await showHome(tester);
    await openMenu(tester, 'もようがえ');
    expect(find.text('🏡 もようがえ'), findsOneWidget);
    await closeMenu(tester, 'おへやへ');
    expect(tester.takeException(), isNull);
    expect(store.saves, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
