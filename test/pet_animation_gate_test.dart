import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/pet_animation_gate.dart';

void main() {
  test('normal reaction is allowed when idle', () {
    final gate = PetAnimationGate();
    expect(gate.canStart(isCare: false), isTrue);
    expect(gate.isCareActive, isFalse);
  });

  test('tap cannot interrupt a care animation', () {
    final gate = PetAnimationGate()..startCare();
    expect(gate.isCareActive, isTrue);
    expect(gate.canStart(isCare: false), isFalse);
  });

  test('another care action can replace the current one', () {
    final gate = PetAnimationGate()..startCare();
    expect(gate.canStart(isCare: true), isTrue);
  });

  test('ordinary tap becomes available once care completes', () {
    final gate = PetAnimationGate()
      ..startCare()
      ..finishCare();
    expect(gate.canStart(isCare: false), isTrue);
    expect(gate.isCareActive, isFalse);
  });
}
