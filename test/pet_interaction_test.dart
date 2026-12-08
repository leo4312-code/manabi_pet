import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/care/petting/pet_interaction.dart';

void main() {
  Future<void> showPet(WidgetTester tester,
      {required VoidCallback onTap,
      required VoidCallback onPet,
      bool enabled = true}) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: PetInteraction(
            onTap: onTap,
            onPet: onPet,
            pettingEnabled: enabled,
            child: const SizedBox(width: 250, height: 205),
          ),
        ),
      ),
    ));
  }

  testWidgets('a tap with slight finger movement remains a tap',
      (tester) async {
    var taps = 0;
    var pets = 0;
    await showPet(tester, onTap: () => taps++, onPet: () => pets++);
    final finger = await tester
        .startGesture(tester.getCenter(find.byType(PetInteraction)));
    await finger.moveBy(const Offset(2, 2));
    await finger.up();
    expect(taps, 1);
    expect(pets, 0);
  });

  for (final direction in [const Offset(40, 0), const Offset(0, 40)]) {
    testWidgets('stroking $direction reacts once and does not tap',
        (tester) async {
      var taps = 0;
      var pets = 0;
      await showPet(tester, onTap: () => taps++, onPet: () => pets++);
      final finger = await tester
          .startGesture(tester.getCenter(find.byType(PetInteraction)));
      await finger.moveBy(direction);
      await finger.moveBy(direction);
      await finger.moveBy(-direction);
      await finger.moveBy(direction);
      await finger.up();
      expect(pets, 1);
      expect(taps, 0);
      // A second immediate stroke is ignored; ordinary taps still work.
      await tester.drag(find.byType(PetInteraction), direction * 2);
      await tester.tap(find.byType(PetInteraction));
      expect(pets, 1);
      expect(taps, 1);
    });
  }

  testWidgets('care beginning mid-stroke blocks the entire remaining stroke',
      (tester) async {
    var pets = 0;
    void onTap() {}
    void onPet() => pets++;
    await showPet(tester, onTap: onTap, onPet: onPet);
    final finger = await tester
        .startGesture(tester.getCenter(find.byType(PetInteraction)));
    await finger.moveBy(const Offset(25, 0));
    await showPet(tester, onTap: onTap, onPet: onPet, enabled: false);
    await finger.moveBy(const Offset(40, 0));
    await showPet(tester, onTap: onTap, onPet: onPet);
    await finger.moveBy(const Offset(-40, 0));
    await finger.up();
    expect(pets, 0);
    await tester.drag(find.byType(PetInteraction), const Offset(100, 0));
    expect(pets, 1);
  });

  testWidgets('cancelling a drag does not become a tap or a later pet',
      (tester) async {
    var taps = 0;
    var pets = 0;
    await showPet(tester, onTap: () => taps++, onPet: () => pets++);
    final finger = await tester
        .startGesture(tester.getCenter(find.byType(PetInteraction)));
    await finger.moveBy(const Offset(25, 0));
    await finger.cancel();
    await tester.tap(find.byType(PetInteraction));
    expect(taps, 1);
    expect(pets, 0);
  });
}
