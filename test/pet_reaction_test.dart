import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/pet_reaction.dart';

void main() {
  test('tap text changes as friendship grows', () {
    expect(PetReaction.tapMessage(0), contains('うれしい'));
    expect(PetReaction.tapMessage(80), contains('ずっと'));
  });
  test('food effects distinguish each food', () {
    expect(PetReaction.foodEffect('apple'), '🍎');
    expect(PetReaction.foodEffect('strawberry'), '🍓');
    expect(PetReaction.foodEffect('cake'), '💖');
  });
  test('toy effects distinguish each toy', () {
    expect(PetReaction.toyEffect('ball'), '⚽');
    expect(PetReaction.toyEffect('teddy'), '🧸');
  });
}
