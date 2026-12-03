import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'apple_unlock_gateway.dart';

/// The payment plugin supplies product details and purchase events. The native
/// reader separately checks StoreKit 2's verified entitlement for this app.
class StoreKitUnlockStore implements AppleUnlockStore {
  final InAppPurchase _store = InAppPurchase.instance;
  static const _verification = MethodChannel('manabi_pet/storekit_entitlement');
  ProductDetails? _product;

  @override
  Stream<StoreEvent> get events =>
      _store.purchaseStream.expand((batch) => batch.map((purchase) => (
            productId: purchase.productID,
            transactionId: purchase.purchaseID,
            kind: switch (purchase.status) {
              PurchaseStatus.pending => StoreEventKind.pending,
              PurchaseStatus.purchased => StoreEventKind.purchased,
              PurchaseStatus.restored => StoreEventKind.restored,
              PurchaseStatus.canceled => StoreEventKind.cancelled,
              PurchaseStatus.error => StoreEventKind.failed,
            },
            finish: purchase.pendingCompletePurchase
                ? () => _store.completePurchase(purchase)
                : null,
          )));

  @override
  Future<UnlockProduct?> loadProduct() async {
    _product = null;
    if (!await _store.isAvailable() ||
        await _verification.invokeMethod<bool>('isNonConsumableProduct') !=
            true) {
      return null;
    }
    final response = await _store.queryProductDetails({fullUnlockProductId});
    if (response.error != null ||
        response.notFoundIDs.contains(fullUnlockProductId)) {
      return null;
    }
    for (final product in response.productDetails) {
      if (product.id == fullUnlockProductId) {
        _product = product;
        return (price: product.price, currencyCode: product.currencyCode);
      }
    }
    return null;
  }

  @override
  Future<bool> startPurchase() async {
    final product = _product;
    return product != null &&
        await _store.buyNonConsumable(
            purchaseParam: PurchaseParam(productDetails: product));
  }

  @override
  Future<void> restorePurchases() async {
    await _verification.invokeMethod<void>('sync');
    await _store.restorePurchases();
  }

  @override
  Future<StoreVerification> verify({String? transactionId}) async {
    final result =
        await _verification.invokeMethod<String>('verify', transactionId);
    return switch (result) {
      'owned' => StoreVerification.owned,
      'revoked' => StoreVerification.revoked,
      'absent' => StoreVerification.absent,
      _ => StoreVerification.unknown,
    };
  }
}
