import 'package:manabi_pet/core/entitlements/entitlement_service.dart';

/// Explicitly opt existing full-content regression tests into an owned edition.
EntitlementService fullEntitlements() =>
    EntitlementService(mockGateway: _OwnedEdition());

class _OwnedEdition implements UnlockGateway {
  @override
  Future<bool> purchase() async => true;

  @override
  Future<bool> restore() async => true;
}
