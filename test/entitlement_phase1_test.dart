import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/entitlements/entitlement_service.dart';
import 'package:manabi_pet/core/model/outfit.dart';
import 'package:manabi_pet/core/model/room_furniture.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/care/toilet/toilet_dialog.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/games/learning_choice_game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app_store.dart';

class _MockGateway implements UnlockGateway {
  bool owned = false;
  int purchases = 0;

  @override
  Future<bool> purchase() async {
    purchases++;
    return owned = true;
  }

  @override
  Future<bool> restore() async => owned;
}

void main() {
  test(
      'free access includes every LV1 but protects paid commands and saved progress',
      () async {
    final store = FakeAppStore(AppSaveData(
      coins: 43,
      friendship: 20,
      clearedLevels: {1, 2},
      kanaClearedRows: {0, 1},
      hasLamp: true,
      lampPlaced: true,
      alternateFurniture: {RoomFurniture.lamp},
      outfit: {OutfitSlot.hat: Accessory.strawHat},
    ));
    final controller = AppController(store);
    await controller.initialize();
    expect(controller.entitlements.isFull, isFalse);
    for (final topic in ['かず', 'かたち', 'なかまわけ', 'ならびかた', 'もじ']) {
      expect(controller.beginLearning(topic, 1), isNotNull);
      expect(controller.beginLearning(topic, 2), isNull);
      expect(controller.beginLearning(topic, 3), isNull);
    }
    final kana = controller.beginLearning('もじ', 1, row: 0)!;
    expect(controller.recordKanaAnswer(kana, 'か', true, false, answerId: 1),
        isFalse);
    expect(controller.beginLearning('もじ', 1, row: 1), isNull);
    expect(controller.beginCare('bathing'), isNotNull);
    expect(controller.beginCare('napping'), isNotNull);
    expect(controller.beginCare('toilet'), isNull);
    expect(controller.arrangeFurniture(RoomFurniture.lamp, RoomSpot.original),
        isFalse);
    expect(controller.arrangeFurniture(RoomFurniture.lamp, RoomSpot.alternate),
        isFalse);
    expect(
        controller.setAccessory(OutfitSlot.hat, Accessory.pointedHat), isFalse);
    expect(store.saves, isEmpty);
    expect(controller.state.coins, 43);
    expect(controller.state.friendship, 20);
    expect(controller.state.clearedLevels, {1, 2});
    expect(controller.state.kanaClearedRows, {0, 1});
    expect(controller.state.hasLamp, isTrue);
    expect(controller.state.roomSpot(RoomFurniture.lamp), RoomSpot.alternate);
    expect(controller.state.outfit[OutfitSlot.hat], Accessory.strawHat);

    expect(controller.setAccessory(OutfitSlot.ribbon, Accessory.pinkRibbon),
        isTrue);
    expect(controller.purchase('rug'),
        isFalse); // The catalog price still applies.
    final result =
        controller.completeLearning(controller.beginLearning('かず', 1)!);
    expect(result?.amount, 3); // Existing short-interval review reward.
    await controller.flush();
    controller.dispose();
  });

  test('normal builds ignore a saved debug purchase unless explicitly enabled',
      () async {
    SharedPreferences.setMockInitialValues(
        {'manabi_debug_mock_unlock_v1': true});
    final service = EntitlementService.forBuild();
    expect(EntitlementService.mockEnabledForBuild, isFalse);
    expect(service.canMockPurchase, isFalse);
    expect(await service.restore(), isFalse);
    expect(await service.purchase(), isFalse);
    expect(service.isFull, isFalse);
    service.dispose();
  });

  test('the mock gateway can restore access without writing app saves',
      () async {
    final gateway = _MockGateway()..owned = true;
    final service = EntitlementService(mockGateway: gateway);
    final store = FakeAppStore(AppSaveData(hasLamp: true));
    final controller = AppController(store, entitlements: service);
    await controller.initialize();
    expect(service.isFull, isTrue);
    expect(controller.beginLearning('もじ', 3), isNotNull);
    expect(controller.beginLearning('もじ', 1, row: 9), isNotNull);
    expect(controller.beginCare('toilet'), isNotNull);
    expect(service.allowsRoomSpot(RoomSpot.alternate), isTrue);
    expect(Accessory.values.every(service.allowsAccessory), isTrue);
    expect(store.saves, isEmpty);
    expect(gateway.purchases, 0);
    controller.dispose();
    service.dispose();
  });

  testWidgets('parent gate controls purchase and live access updates',
      (tester) async {
    final gateway = _MockGateway();
    final service = EntitlementService(mockGateway: gateway);
    final store =
        FakeAppStore(AppSaveData(clearedLevels: {1}, kanaClearedRows: {0}));
    await tester.pumpWidget(ManabiPetApp(store: store, entitlements: service));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    Future<void> settleRoute() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    home.openCountingGame(2);
    home.openHiraganaGame(1, rowIndex: 1);
    await home.careFeatures.toilet.open();
    await settleRoute();
    expect(find.byType(LearningChoiceGameDialog), findsNothing);
    expect(find.byType(HiraganaGameDialog), findsNothing);
    expect(find.byType(ToiletDialog), findsNothing);

    await tester.longPress(find.text('🔒 おとな'));
    await settleRoute();
    expect(find.textContaining('無料体験では各分野のLV1'), findsOneWidget);
    expect(find.text('ひらがな46文字'), findsNothing);
    await tester.tap(find.text('完全版のご案内'));
    await settleRoute();
    expect(find.text('模擬購入'), findsNothing);
    final prompt = tester.widget<Text>(find.textContaining('保護者確認')).data!;
    final numbers = RegExp(r'\d+')
        .allMatches(prompt)
        .map((match) => int.parse(match.group(0)!))
        .toList();
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('確認する'));
    await tester.pump();
    expect(find.text('模擬購入'), findsNothing);
    expect(gateway.purchases, 0);
    await tester.enterText(
        find.byType(TextField), '${numbers[0] + numbers[1]}');
    await tester.tap(find.text('確認する'));
    await tester.pump();
    await tester.tap(find.text('模擬購入'));
    await tester.pump();
    expect(service.isFull, isTrue);
    expect(gateway.purchases, 1);
    expect(store.saves, isEmpty);
    await tester.tap(find.text('とじる').last);
    await settleRoute();
    expect(find.text('ひらがな46文字'), findsOneWidget);
    await tester.tap(find.text('とじる'));
    await settleRoute();
    home.openCountingGame(2);
    await settleRoute();
    expect(find.byType(LearningChoiceGameDialog), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
  });
}
