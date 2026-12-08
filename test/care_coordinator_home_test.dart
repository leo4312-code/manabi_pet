import 'support/napping_actions.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/features/care/bathing/bathing_dialog.dart';
import 'package:manabi_pet/features/care/napping/nap_dialog.dart';
import 'support/bathing_gestures.dart';
import 'support/fake_app_store.dart';

void main() {
  Future<FakeAppStore> start(WidgetTester tester,
      {CareCoordinator? care}) async {
    final store = FakeAppStore(
        AppSaveData(friendship: 10, apples: 2, strawberries: 2, hasBall: true));
    await tester.pumpWidget(ManabiPetApp(store: store, careCoordinator: care));
    await tester.pump();
    return store;
  }

  Future<DateTime> feed(WidgetTester tester, String food) async {
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.openMenu();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final time = tester.binding.clock.now();
    await tester.tap(find.text(food));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return time;
  }

  testWidgets(
      'feeding permission and the 2400ms visual duration share one lease',
      (tester) async {
    final store = await start(tester);
    final began = await feed(tester, '🍎 りんご　× 2');
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    final CareCoordinator c = home.careCoordinator;
    final lease = c.active!;
    expect(lease.action.policy, CarePolicy.replaceableTimed);
    home.careFeatures.petting.tap();
    home.careFeatures.petting.stroke();
    home.careFeatures.playing.play('ball');
    home.careFeatures.bathing.open();
    home.careFeatures.napping.open();
    await tester.pump();
    expect(home.friendship, 14);
    expect(c.active, same(lease));
    expect(store.saves.length, 1);
    await tester.pump(began
        .add(const Duration(milliseconds: 2399))
        .difference(tester.binding.clock.now()));
    expect(home.petMood, 'eating');
    expect(c.active, same(lease));
    await tester.pump(const Duration(milliseconds: 1));
    expect(home.petMood, 'normal');
    expect(c.active, isNull);
    expect(store.saves.length, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'replacement food retires the old lease and old close cannot alter it',
      (tester) async {
    final store = await start(tester);
    final firstStart = await feed(tester, '🍎 りんご　× 2');
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    final CareCoordinator c = home.careCoordinator;
    final old = c.active!;
    final nextStart = await feed(tester, '🍓 いちご　× 2');
    final next = c.active!;
    expect(old.endReason, CareEndReason.replaced);
    expect(next.generation, greaterThan(old.generation));
    expect(old.complete(commit: home.controller.tapPet), isFalse);
    expect(old.end(), isFalse);
    await tester.pump(firstStart
        .add(const Duration(milliseconds: 2410))
        .difference(tester.binding.clock.now()));
    expect(c.active, same(next));
    expect(home.petHeldItem, 'strawberry');
    expect(home.friendship, 18);
    await tester.pump(nextStart
        .add(const Duration(milliseconds: 2410))
        .difference(tester.binding.clock.now()));
    expect(c.active, isNull);
    expect(store.saves.length, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final nap in [false, true]) {
    testWidgets(
        '${nap ? 'nap' : 'bath'} completed screen keeps permission while saving and rejects stale callbacks',
        (tester) async {
      final ack = Completer<void>();
      final store = FakeAppStore(AppSaveData(friendship: 10, hasBall: true),
          saveAck: ack.future);
      await tester.pumpWidget(ManabiPetApp(store: store));
      await tester.pump();
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      final CareCoordinator c = home.careCoordinator;
      if (nap) {
        home.careFeatures.napping.open();
      } else {
        home.careFeatures.bathing.open();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final lease = c.active!;
      void Function()? bathCallback;
      void Function(String)? napCallback;
      if (nap) {
        napCallback =
            tester.widget<NapDialog>(find.byType(NapDialog)).onCompleted;
        await tuckInNap(tester);
        await tester.tap(find.text('☀️ おこす'));
      } else {
        bathCallback = tester
            .widget<BathingDialog>(find.byType(BathingDialog))
            .onCompleted;
        await rubBath(tester);
        await tester.tap(find.text('🚿 シャワーを あびる'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 2400));
        await rubBath(tester);
      }
      await tester.pump();
      expect(lease.isCompleted, isTrue);
      expect(lease.isCurrent, isTrue);
      home.careFeatures.petting.tap();
      home.careFeatures.petting.stroke();
      home.careFeatures.openMenu();
      home.careFeatures.bathing.open();
      home.careFeatures.napping.open();
      home.careFeatures.playing.play('ball');
      home.openLearning();
      home.openShop();
      home.openRoom();
      bathCallback?.call();
      napCallback?.call('stale');
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(home.friendship, nap ? 15 : 16);
      expect(store.saves.length, 1);
      await tester.pump(const Duration(seconds: 3));
      expect(lease.isCurrent, isTrue);
      await tester.tap(find.text('おへやへ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      if (nap) {
        home.careFeatures.bathing.open();
      } else {
        home.careFeatures.napping.open();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final next = c.active!;
      expect(lease.end(), isFalse);
      bathCallback?.call();
      napCallback?.call('stale');
      await tester.pump(const Duration(milliseconds: 1800));
      expect(c.active, same(next));
      expect(home.friendship, nap ? 15 : 16);
      expect(home.message, isNot('stale'));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(next.endReason, CareEndReason.cancelled);
      ack.complete();
      await home.controller.flush();
      expect(store.saves.length, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('back cancels a modal lease without awarding or saving',
      (tester) async {
    final store = await start(tester);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.bathing.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final lease = home.careCoordinator.active!;
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(lease.endReason, CareEndReason.cancelled);
    expect(home.friendship, 10);
    expect(store.saves, isEmpty);
    expect(home.careCoordinator.active, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'controller disposal cancels its lease, dismisses nap and rejects late completion',
      (tester) async {
    final care = CareCoordinator();
    final store = FakeAppStore(AppSaveData());
    final controller = AppController(store);
    await tester.pumpWidget(
        ManabiPetApp(controller: controller, careCoordinator: care));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.napping.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final lease = care.active!;
    final callback =
        tester.widget<NapDialog>(find.byType(NapDialog)).onCompleted;
    controller.dispose();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    callback('late');
    await tester.pump();
    expect(care.active, isNull);
    expect(lease.isEnded, isTrue);
    expect(care.isDisposed, isFalse);
    expect(find.byType(NapDialog), findsNothing);
    expect(controller.state.friendship, 0);
    expect(store.saves, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    care.dispose();
  });

  testWidgets(
      'rebuild retains coordinator and widget disposal ends its owned lease',
      (tester) async {
    final store = await start(tester);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.bathing.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final CareCoordinator c = home.careCoordinator;
    final lease = c.active!;
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    expect(home.careCoordinator, same(c));
    expect(c.active, same(lease));
    expect(store.loadCalls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(c.isDisposed, isTrue);
    expect(lease.isEnded, isTrue);
    expect(lease.complete(), isFalse);
    expect(store.saves, isEmpty);
  });

  testWidgets(
      'injected coordinator is not disposed and old Home close cannot clear a new lease',
      (tester) async {
    final c = CareCoordinator();
    await start(tester, care: c);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.bathing.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final old = c.active!;
    await tester.pumpWidget(const SizedBox.shrink());
    expect(c.isDisposed, isFalse);
    expect(old.isEnded, isTrue);
    final next =
        c.begin(const CareAction('future', CarePolicy.exclusiveModal))!;
    expect(old.end(), isFalse);
    expect(c.active, same(next));
    c.dispose();
  });
}
