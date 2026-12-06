import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/model/food_request.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/features/care/brushing/brushing_dialog.dart';
import 'package:manabi_pet/features/care/feeding/food_request_bubble.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app_store.dart';

Future<void> transition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  test('food request awards once with the matching in-stock meal', () async {
    SharedPreferences.setMockInitialValues({
      SaveKeys.apples: 2,
      SaveKeys.strawberries: 1,
      SaveKeys.friendship: 20,
      SaveKeys.coins: 41,
    });
    final store = SharedPreferencesAppStore();
    final controller = AppController(store);
    await controller.initialize();
    expect(controller.foodRequest, isNull);
    expect(controller.requestFood(FoodRequest.cake), isTrue);
    expect(controller.requestFood(FoodRequest.apple), isFalse);
    expect(controller.feed('cake'), isFalse);
    expect(controller.foodRequest, FoodRequest.cake);
    expect(controller.feed('strawberry'), isTrue);
    expect(controller.state.friendship, 24);
    expect(controller.foodRequest, FoodRequest.cake);
    expect(controller.purchase('cake'), isTrue);
    expect(controller.feed('cake'), isTrue);
    expect(controller.state.friendship, 31);
    expect(controller.foodRequest, isNull);
    expect(controller.feed('apple'), isTrue);
    expect(controller.state.friendship, 35);
    expect(controller.state.apples, 1);
    expect(controller.state.coins, 21);
    expect(controller.state.cakes, 0);
    expect(controller.state.strawberries, 0);
    await controller.flush();
    controller.dispose();
    final restored = AppController(store);
    await restored.initialize();
    expect(restored.state.friendship, 35);
    expect(restored.state.apples, 1);
    expect(restored.foodRequest, isNull);
    restored.dispose();
  });

  test('consecutive matching foods add the bonus only to the first meal',
      () async {
    final store = FakeAppStore(AppSaveData(apples: 2));
    final controller = AppController(store);
    await controller.initialize();
    controller.requestFood(FoodRequest.apple);
    expect(controller.feed('apple'), isTrue);
    expect(controller.feed('apple'), isTrue);
    await controller.flush();
    expect(store.saves.map((item) => item.friendship), [5, 9]);
    expect(store.saves.map((item) => item.apples), [1, 0]);
    expect(controller.foodRequest, isNull);
    controller.dispose();
  });

  testWidgets('free brushing follows the finger, cancels and completes once',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = FakeAppStore(AppSaveData(friendship: 10));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await transition(tester);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    await tester.tap(find.text('おせわ'));
    await transition(tester);
    final action = find.text('ブラッシング');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await transition(tester);

    final tool = find.byKey(const ValueKey('brushing-tool'));
    final area = find.byKey(const ValueKey('brushing-area'));
    final before = tester.getCenter(tool);
    final center = tester.getCenter(area);
    final progress = find.byType(LinearProgressIndicator);
    final dialogPet = find.descendant(
        of: find.byType(BrushingDialog), matching: find.byType(Fuwamaru));
    final outside = tester.getTopLeft(area) + const Offset(10, 10);
    final outsideStroke = await tester.startGesture(outside);
    await outsideStroke.moveTo(outside + const Offset(100, 0));
    await outsideStroke.moveTo(outside);
    await outsideStroke.up();
    await tester.pump();
    expect(tester.widget<LinearProgressIndicator>(progress).value, 0);
    final cancelled =
        tester.widget<BrushingDialog>(find.byType(BrushingDialog)).onCompleted;
    var finger = await tester.startGesture(center - const Offset(48, 8));
    await finger.moveTo(center + const Offset(45, 14));
    await finger.moveTo(center - const Offset(45, 8));
    await finger.up();
    await tester.pump();
    expect(tester.getCenter(tool), isNot(before));
    final asset = tester.widget<Image>(tool).image as AssetImage;
    expect(asset.assetName, 'assets/care/grooming_brush.png');
    expect(await rootBundle.load(asset.assetName), isNotNull);
    expect(home.careCoordinator.active?.action.id, 'brushing');
    home.careFeatures.feeding.feed('apple');
    await home.careFeatures.bathing.open();
    await home.careFeatures.napping.open();
    expect(home.controller.state.apples, 1);
    expect(home.careCoordinator.active?.action.id, 'brushing');

    await tester.tap(find.text('やめて おへやへ'));
    await transition(tester);
    cancelled();
    expect(store.saves, isEmpty);
    expect(home.controller.state.friendship, 10);

    home.careFeatures.brushing.open();
    await transition(tester);
    final onCompleted =
        tester.widget<BrushingDialog>(find.byType(BrushingDialog)).onCompleted;
    final secondCenter = tester.getCenter(area);
    finger = await tester.startGesture(secondCenter - const Offset(52, 0));
    var sawShy = false;
    for (var i = 0; i < 10; i++) {
      await finger.moveTo(secondCenter + Offset(i.isEven ? 52 : -52, 0));
      await tester.pump();
      sawShy |= tester.widget<Fuwamaru>(dialogPet).mood == 'shy';
    }
    await finger.up();
    expect(sawShy, isTrue);
    await tester.pump();
    expect(find.text('なかよし ＋1！'), findsOneWidget);
    expect(tool, findsNothing);
    expect(
      tester
          .widget<Fuwamaru>(find.descendant(
            of: find.byType(BrushingDialog),
            matching: find.byType(Fuwamaru),
          ))
          .mood,
      'happy',
    );
    onCompleted();
    onCompleted();
    expect(home.controller.state.friendship, 11);
    await home.controller.flush();
    expect(store.saves, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'requests wait for idle, hide during care and cool down after fulfillment',
      (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store =
        FakeAppStore(AppSaveData(apples: 4, strawberries: 4, cakes: 4));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await transition(tester);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.brushing.open();
    await transition(tester);
    await tester.pump(FoodRequestBubble.firstOfferDelay);
    expect(home.controller.foodRequest, isNull);
    await tester.tap(find.text('やめて おへやへ'));
    await transition(tester);
    await tester.pump(FoodRequestBubble.busyRetry);
    final request = home.controller.foodRequest!;
    final bubble = find.byKey(const ValueKey('food-request-bubble'));
    expect(bubble, findsOneWidget);
    expect(find.text(request.prompt), findsOneWidget);
    expect(store.saves, isEmpty);

    home.careFeatures.brushing.open();
    await transition(tester);
    expect(bubble, findsNothing);
    expect(home.controller.foodRequest, request);
    await tester.tap(find.text('やめて おへやへ'));
    await transition(tester);
    expect(bubble, findsOneWidget);

    home.careFeatures.feeding.feed(request.name);
    await tester.pump();
    expect(home.controller.foodRequest, isNull);
    expect(
        home.controller.state.friendship, request == FoodRequest.cake ? 7 : 5);
    expect(find.text('たべたかった ごはんだ！ ありがとう！'), findsOneWidget);
    expect(bubble, findsNothing);
    await tester.pump(FoodRequestBubble.cooldown - const Duration(seconds: 1));
    expect(home.controller.foodRequest, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(home.controller.foodRequest, isNotNull);
    expect(home.controller.foodRequest, isNot(request));
    expect(store.saves, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
