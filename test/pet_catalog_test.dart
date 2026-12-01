import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/pet_catalog.dart';

void main() {
  test('catalog item identifiers are unique and prices are positive', () {
    final ids = PetCatalog.items.map((item) => item.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(PetCatalog.items.every((item) => item.price > 0), isTrue);
  });

  test('friendship stage boundaries', () {
    expect(PetCatalog.friendshipStage(0), 'はじめまして');
    expect(PetCatalog.friendshipStage(20), 'なかよし');
    expect(PetCatalog.friendshipStage(50), 'だいすき');
    expect(PetCatalog.friendshipStage(80), 'ずっとともだち');
  });
}
