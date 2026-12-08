import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/features/care/bathing/bathing_dialog.dart';
import 'support/fake_app_store.dart';

void main() {
  testWidgets(
      'open shop reads current controller state without a Home mutation',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    final AppController c = home.controller;
    home.openShop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('🪙 20 コイン'), findsOneWidget);
    c.purchase('apple');
    await tester.pump();
    expect(find.text('🪙 15 コイン'), findsOneWidget);
    await c.flush();
    expect(store.saves.length, 1);
    await tester.tap(find.text('おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
      'App owns one controller across rebuilds; Home has only read-only state views',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    final AppController c = home.controller;
    final original = c.state;
    home.careFeatures.petting.tap();
    await tester.pump();
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    expect(tester.state(find.byType(HomeScreen)), same(home));
    expect(home.controller, same(c));
    expect(home.friendship, 1);
    expect(original.friendship, 0);
    expect(home.clearedLevels, same(c.state.clearedLevels));
    expect(() => (home as dynamic).coins = 999, throwsNoSuchMethodError);
    expect(c.state.coins, 20);
    expect(store.loadCalls, 1);
    await c.flush();
    expect(store.saves.length, 1);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(c.isDisposed, isTrue);
  });

  testWidgets(
      'Home removes listeners and closes callbacks without disposing an injected controller',
      (tester) async {
    final store = FakeAppStore(AppSaveData());
    final c = AppController(store);
    await tester.pumpWidget(MaterialApp(home: HomeScreen(controller: c)));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.bathing.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final staleCallback =
        tester.widget<BathingDialog>(find.byType(BathingDialog)).onCompleted;
    await tester.pumpWidget(const SizedBox.shrink());
    staleCallback();
    await tester.pump();
    expect(c.isDisposed, isFalse);
    expect(c.state.friendship, 0);
    expect(store.saves, isEmpty);
    c.pet();
    await c.flush();
    expect(c.state.friendship, 1);
    expect(tester.takeException(), isNull);
    c.dispose();
  });
}
