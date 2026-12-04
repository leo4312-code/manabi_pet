import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/core/entitlements/entitlement_service.dart';

void main() {
  test('the explicitly selected Web edition controls startup access', () {
    const expectedFamily = bool.fromEnvironment('MANABI_EXPECT_FAMILY_WEB');
    final service = EntitlementService.forBuild();
    addTearDown(service.dispose);

    expect(EntitlementService.isFamilyWebBuild, kIsWeb && expectedFamily);
    expect(service.isFull, kIsWeb && expectedFamily);
    expect(service.allowsLearning(1, kanaRow: 0), isTrue);
    expect(service.allowsLearning(1, kanaRow: 9), kIsWeb && expectedFamily);
    expect(service.allowsLearning(3), kIsWeb && expectedFamily);
    expect(service.allowsCare('toilet'), kIsWeb && expectedFamily);
    expect(service.canMockPurchase, isFalse);
  });
}
