import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/outfit.dart';
import 'apple_unlock_gateway.dart';
import 'storekit_unlock_store.dart';
import '../model/room_furniture.dart';

/// Debug-only purchase provider retained for Web and automated tests.
abstract interface class UnlockGateway {
  Future<bool> restore();
  Future<bool> purchase();
}

class EntitlementService extends ChangeNotifier {
  EntitlementService({UnlockGateway? mockGateway, AppleUnlockGateway? apple})
      : _gateway = kDebugMode ? mockGateway : null,
        apple = _supportsApple || kDebugMode ? apple : null {
    this.apple?.addListener(notifyListeners);
  }

  factory EntitlementService.forBuild() {
    if (_supportsApple) {
      return EntitlementService(
          apple: AppleUnlockGateway(StoreKitUnlockStore()));
    }
    return EntitlementService(
      mockGateway: mockEnabledForBuild ? _LocalMockGateway() : null,
    );
  }

  static bool get _supportsApple =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  final AppleUnlockGateway? apple;

  void refreshApple() {
    if (apple case final gateway?) unawaited(gateway.refresh());
  }

  static const isFamilyWebBuild =
      kIsWeb && String.fromEnvironment('MANABI_WEB_EDITION') == 'family-test';

  static const mockEnabledForBuild = kDebugMode &&
      !isFamilyWebBuild &&
      bool.fromEnvironment('MANABI_MOCK_PURCHASE');

  final UnlockGateway? _gateway;
  bool _unlocked = false;
  bool _busy = false;
  bool _disposed = false;
  bool get canMockPurchase => _gateway != null;
  bool get isFull =>
      isFamilyWebBuild || apple?.isOwned == true || (canMockPurchase && _unlocked);

  Future<bool> purchase() => _update(purchase: true);
  Future<bool> restore() => _update(purchase: false);

  Future<bool> _update({required bool purchase}) async {
    final gateway = _gateway;
    if (_disposed || gateway == null || _busy) return false;
    _busy = true;
    try {
      final unlocked =
          purchase ? await gateway.purchase() : await gateway.restore();
      if (!_disposed && unlocked != _unlocked) {
        _unlocked = unlocked;
        notifyListeners();
      }
      return !_disposed && unlocked;
    } finally {
      _busy = false;
    }
  }

  bool allowsLearning(int level, {int? kanaRow}) =>
      isFull || (level == 1 && (kanaRow == null || kanaRow == 0));
  bool allowsCare(String id) => isFull || id != 'toilet';
  bool allowsRoomSpot(RoomSpot? spot) => isFull || spot != RoomSpot.alternate;
  bool allowsAccessory(Accessory? item) =>
      isFull ||
      item == null ||
      item == Accessory.beret ||
      item == Accessory.pinkRibbon ||
      item == Accessory.flowerPouch;

  @override
  void dispose() {
    _disposed = true;
    apple?.removeListener(notifyListeners);
    apple?.dispose();
    super.dispose();
  }
}

class _LocalMockGateway implements UnlockGateway {
  static const _key = 'manabi_debug_mock_unlock_v1';

  @override
  Future<bool> purchase() async =>
      (await SharedPreferences.getInstance()).setBool(_key, true);

  @override
  Future<bool> restore() async =>
      (await SharedPreferences.getInstance()).getBool(_key) == true;
}
