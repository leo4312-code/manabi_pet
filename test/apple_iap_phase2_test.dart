import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/entitlements/apple_unlock_gateway.dart';
import 'package:manabi_pet/core/entitlements/entitlement_service.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';

class _Store implements AppleUnlockStore {
  final updates = StreamController<StoreEvent>.broadcast(sync: true);
  final checks = <String?>[];
  final transactions = <String, StoreVerification>{};
  StoreVerification snapshot = StoreVerification.absent;
  UnlockProduct? item = (price: '￥800', currencyCode: 'JPY');
  bool launch = true;
  bool syncFails = false;
  bool finishFails = false;
  int starts = 0;
  int restores = 0;
  int finishes = 0;

  @override
  Stream<StoreEvent> get events => updates.stream;

  @override
  Future<UnlockProduct?> loadProduct() async => item;

  @override
  Future<bool> startPurchase() async {
    starts++;
    return launch;
  }

  @override
  Future<void> restorePurchases() async {
    restores++;
    if (syncFails) throw StateError('Store unavailable');
  }

  @override
  Future<StoreVerification> verify({String? transactionId}) async {
    checks.add(transactionId);
    return transactionId == null
        ? snapshot
        : transactions[transactionId] ?? StoreVerification.unknown;
  }

  void emit(StoreEventKind kind,
          {String? id,
          String product = fullUnlockProductId,
          bool finish = false}) =>
      updates.add((
        productId: product,
        transactionId: id,
        kind: kind,
        finish: finish
            ? () async {
                finishes++;
                if (finishFails) throw StateError('Finish failed');
              }
            : null,
      ));
}

Future<void> _drain() => Future<void>.delayed(Duration.zero);

void main() {
  late _Store store;
  late AppleUnlockGateway gateway;

  setUp(() {
    store = _Store();
    gateway = AppleUnlockGateway(store);
  });

  tearDown(() async {
    gateway.dispose();
    await store.updates.close();
  });

  test('verified success grants access, and completes the transaction once',
      () async {
    await gateway.loadProduct();
    expect(gateway.product?.price, '￥800');
    await gateway.purchase();
    expect(gateway.isOwned, isFalse);
    store.transactions['101'] = StoreVerification.owned;
    store.emit(StoreEventKind.purchased, id: '101', finish: true);
    store.emit(StoreEventKind.purchased, id: '101', finish: true);
    await _drain();
    store.emit(StoreEventKind.purchased, id: '101', finish: true);
    await _drain();
    expect(store.checks, ['101']);
    expect(store.finishes, 1);
    expect(gateway.isOwned, isTrue);
    expect(gateway.status, CheckoutStatus.purchased);
  });

  test('cancelled, launch failure, and failed events do not grant access',
      () async {
    await gateway.loadProduct();
    await gateway.purchase();
    store.emit(StoreEventKind.cancelled);
    expect(gateway.status, CheckoutStatus.cancelled);
    expect(gateway.busy, isFalse);
    expect(gateway.isOwned, isFalse);

    store.launch = false;
    await gateway.purchase();
    expect(gateway.status, CheckoutStatus.failed);
    store.launch = true;
    await gateway.purchase();
    store.emit(StoreEventKind.failed);
    expect(gateway.status, CheckoutStatus.failed);
    expect(gateway.isOwned, isFalse);
  });

  test('pending and starting prevent double purchase until a terminal event',
      () async {
    await gateway.loadProduct();
    await Future.wait([gateway.purchase(), gateway.purchase()]);
    expect(store.starts, 1);
    store.emit(StoreEventKind.pending);
    expect(gateway.status, CheckoutStatus.pending);
    expect(gateway.isOwned, isFalse);
    await gateway.purchase();
    await gateway.restore();
    expect(store.starts, 1);
    expect(store.restores, 0);
    store.transactions['104'] = StoreVerification.owned;
    store.emit(StoreEventKind.purchased, id: '104', finish: true);
    await _drain();
    expect(gateway.isOwned, isTrue);
    expect(gateway.busy, isFalse);
  });

  test(
      'unverified, missing, and wrong-product transactions never unlock or finish',
      () async {
    store.emit(StoreEventKind.purchased, id: '105', finish: true);
    await _drain();
    expect(gateway.status, CheckoutStatus.unverified);
    store.emit(StoreEventKind.purchased, finish: true);
    store.transactions['106'] = StoreVerification.owned;
    store.emit(StoreEventKind.purchased,
        id: '106', product: 'other', finish: true);
    await _drain();
    expect(gateway.isOwned, isFalse);
    expect(store.finishes, 0);
    expect(store.checks, ['105']);
  });

  test('explicit restore syncs and verifies; outages keep verified ownership',
      () async {
    store.snapshot = StoreVerification.owned;
    await gateway.restore();
    expect(store.restores, 1);
    expect(gateway.status, CheckoutStatus.restored);
    expect(gateway.isOwned, isTrue);

    store.snapshot = StoreVerification.unknown;
    await gateway.restore();
    expect(gateway.status, CheckoutStatus.unverified);
    expect(gateway.isOwned, isTrue);
    store.syncFails = true;
    await gateway.restore();
    expect(gateway.status, CheckoutStatus.failed);
    expect(gateway.isOwned, isTrue);

    store.syncFails = false;
    store.snapshot = StoreVerification.absent;
    await gateway.refresh();
    expect(gateway.isOwned, isTrue);
    await gateway.restore();
    expect(gateway.isOwned, isFalse);
  });

  test(
      'a fresh service reads signed entitlement and observes a verified revocation',
      () async {
    final service = EntitlementService(apple: AppleUnlockGateway(store));
    addTearDown(service.dispose);
    expect(service.isFull, isFalse);
    expect(service.canMockPurchase, isFalse);
    store.snapshot = StoreVerification.owned;
    await service.apple!.refresh();
    expect(service.isFull, isTrue);
    expect(service.allowsLearning(3), isTrue);
    store.snapshot = StoreVerification.revoked;
    await service.apple!.refresh();
    expect(service.isFull, isFalse);
  });

  test(
      'a finish failure does not revoke access and a later event retries finish',
      () async {
    store.transactions['107'] = StoreVerification.owned;
    store.finishFails = true;
    store.emit(StoreEventKind.purchased, id: '107', finish: true);
    await _drain();
    expect(gateway.isOwned, isTrue);
    expect(gateway.status, CheckoutStatus.finishRetry);
    store.finishFails = false;
    store.emit(StoreEventKind.purchased, id: '107', finish: true);
    await _drain();
    expect(store.finishes, 2);
    expect(gateway.status, CheckoutStatus.purchased);
  });

  test(
      'unsupported platforms use the disabled default when no debug flag is supplied',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final service = EntitlementService.forBuild();
    addTearDown(service.dispose);
    expect(service.apple, isNull);
    expect(service.canMockPurchase, isFalse);
    expect(await service.purchase(), isFalse);
    expect(await service.restore(), isFalse);
  });

  testWidgets(
      'Apple price is localized and purchase and restore require the gate',
      (tester) async {
    final service = EntitlementService(apple: AppleUnlockGateway(store));
    await tester.pumpWidget(ManabiPetApp(
      store: FakeAppStore(AppSaveData()),
      entitlements: service,
    ));
    await tester.pump();
    await tester.longPress(find.text('🔒 おとな'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('完全版のご案内'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
    expect(find.text('完全版　￥800（買い切り）'), findsOneWidget);
    expect(find.textContaining('500円'), findsNothing);
    expect(find.text('完全版を購入'), findsNothing);
    expect(find.text('購入を復元'), findsNothing);
    final prompt = tester.widget<Text>(find.textContaining('保護者確認')).data!;
    final numbers =
        RegExp(r'\d+').allMatches(prompt).map((m) => int.parse(m[0]!)).toList();
    await tester.enterText(
        find.byType(TextField), '${numbers[0] + numbers[1]}');
    await tester.tap(find.text('確認する'));
    await tester.pump();
    expect(find.text('完全版を購入'), findsOneWidget);
    expect(find.text('購入を復元'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
  });
}
