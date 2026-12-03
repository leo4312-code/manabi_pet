import 'dart:async';

import 'package:flutter/foundation.dart';

const fullUnlockProductId = 'manabi_pet_full_unlock';

typedef UnlockProduct = ({String price, String currencyCode});

enum StoreVerification { owned, revoked, absent, unknown }

enum StoreEventKind { pending, purchased, restored, cancelled, failed }

enum CheckoutStatus {
  idle,
  starting,
  pending,
  restoring,
  purchased,
  restored,
  cancelled,
  failed,
  notOwned,
  unverified,
  finishRetry,
}

typedef StoreEvent = ({
  String productId,
  String? transactionId,
  StoreEventKind kind,
  Future<void> Function()? finish,
});

/// Store transport plus a separate, trusted entitlement reader.
abstract interface class AppleUnlockStore {
  Stream<StoreEvent> get events;
  Future<UnlockProduct?> loadProduct();
  Future<bool> startPurchase();
  Future<void> restorePurchases();
  Future<StoreVerification> verify({String? transactionId});
}

class AppleUnlockGateway extends ChangeNotifier {
  AppleUnlockGateway(this._store) {
    _subscription = _store.events.listen(
      (event) => unawaited(_onEvent(event)),
      onError: (Object _) {
        // Losing the stream must not remove a verified entitlement.
        if (status != CheckoutStatus.pending &&
            status != CheckoutStatus.restoring) {
          _setStatus(CheckoutStatus.failed);
        }
      },
    );
  }

  final AppleUnlockStore _store;
  late final StreamSubscription<StoreEvent> _subscription;
  final Set<String> _processing = {};
  final Set<String> _finished = {};
  Future<void> _verificationTail = Future.value();
  Timer? _launchDeadline;
  bool _disposed = false;
  bool _owned = false;
  bool _syncing = false;
  bool _loadingProduct = false;
  UnlockProduct? _product;
  CheckoutStatus _status = CheckoutStatus.idle;

  bool get isOwned => _owned;
  bool get loadingProduct => _loadingProduct;
  UnlockProduct? get product => _product;
  CheckoutStatus get status => _status;
  bool get busy =>
      _syncing ||
      _processing.isNotEmpty ||
      switch (status) {
        CheckoutStatus.starting ||
        CheckoutStatus.pending ||
        CheckoutStatus.restoring =>
          true,
        _ => false,
      };

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _setStatus(CheckoutStatus value) {
    if (_disposed) return;
    if (value != CheckoutStatus.starting) {
      _launchDeadline?.cancel();
      _launchDeadline = null;
    }
    _status = value;
    _notify();
  }

  Future<void> loadProduct() async {
    if (_disposed || _loadingProduct) return;
    _loadingProduct = true;
    _notify();
    try {
      _product =
          await _store.loadProduct().timeout(const Duration(seconds: 20));
    } catch (_) {
      _product = null;
    } finally {
      _loadingProduct = false;
      _notify();
    }
  }

  Future<void> refresh() async {
    await _verify();
  }

  /// Serialize signed results so a stale refresh cannot overwrite a later event.
  Future<StoreVerification> _verify(
      {String? transactionId, bool synced = false}) {
    final result = _verificationTail.then((_) async {
      if (_disposed) return StoreVerification.unknown;
      StoreVerification verification;
      try {
        verification = await _store
            .verify(transactionId: transactionId)
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        verification = StoreVerification.unknown;
      }
      if (!_disposed) {
        if (verification == StoreVerification.owned && !_owned) {
          _owned = true;
          _notify();
        } else if (_owned &&
            (verification == StoreVerification.revoked ||
                (synced && verification == StoreVerification.absent))) {
          _owned = false;
          _notify();
        }
      }
      return verification;
    });
    _verificationTail = result.then((_) {});
    return result;
  }

  Future<void> purchase() async {
    if (_disposed || busy || _owned || _loadingProduct || product == null) {
      return;
    }
    _setStatus(CheckoutStatus.starting);
    try {
      final started = await _store.startPurchase();
      if (_disposed || status != CheckoutStatus.starting) return;
      if (!started) {
        _setStatus(CheckoutStatus.failed);
      } else {
        // A normal StoreKit result arrives on the stream, not from the launch.
        _launchDeadline = Timer(const Duration(seconds: 20), () {
          if (status == CheckoutStatus.starting) {
            _setStatus(CheckoutStatus.failed);
          }
        });
      }
    } catch (_) {
      if (status == CheckoutStatus.starting) _setStatus(CheckoutStatus.failed);
    }
  }

  Future<void> restore() async {
    if (_disposed || busy) return;
    _syncing = true;
    _setStatus(CheckoutStatus.restoring);
    try {
      await _store.restorePurchases();
      final result = await _verify(synced: true);
      _setStatus(switch (result) {
        StoreVerification.owned => CheckoutStatus.restored,
        StoreVerification.absent ||
        StoreVerification.revoked =>
          CheckoutStatus.notOwned,
        StoreVerification.unknown => CheckoutStatus.unverified,
      });
    } catch (_) {
      _setStatus(CheckoutStatus.failed);
    } finally {
      _syncing = false;
      _notify();
    }
  }

  Future<void> _onEvent(StoreEvent event) async {
    if (_disposed || event.productId != fullUnlockProductId) return;
    switch (event.kind) {
      case StoreEventKind.pending:
        _setStatus(CheckoutStatus.pending);
      case StoreEventKind.cancelled:
        if (!_syncing) _setStatus(CheckoutStatus.cancelled);
      case StoreEventKind.failed:
        if (!_syncing) _setStatus(CheckoutStatus.failed);
      case StoreEventKind.purchased:
      case StoreEventKind.restored:
        final id = event.transactionId;
        if (id == null || id.isEmpty) {
          if (!_syncing) _setStatus(CheckoutStatus.unverified);
          return;
        }
        if (_finished.contains(id) || !_processing.add(id)) return;
        try {
          final result = await _verify(transactionId: id);
          if (_disposed) return;
          if (result != StoreVerification.owned &&
              result != StoreVerification.revoked) {
            if (!_syncing) _setStatus(CheckoutStatus.unverified);
            return;
          }
          if (event.finish case final finish?) {
            await finish().timeout(const Duration(seconds: 15));
            _finished.add(id);
          }
          if (!_syncing) {
            _setStatus(result == StoreVerification.revoked
                ? CheckoutStatus.notOwned
                : event.kind == StoreEventKind.restored
                    ? CheckoutStatus.restored
                    : CheckoutStatus.purchased);
          }
        } catch (_) {
          if (!_syncing) _setStatus(CheckoutStatus.finishRetry);
        } finally {
          _processing.remove(id);
          _notify();
        }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _launchDeadline?.cancel();
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
