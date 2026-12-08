import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/main.dart';
import 'package:manabi_pet/features/care/petting/petting_service.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/features/care/petting/pet_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> stroke(WidgetTester tester) async {
    final finger = await tester
        .startGesture(tester.getCenter(find.byType(PetInteraction)));
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(-40, 0));
    await finger.up();
    await tester.pump();
    await tester.pump();
  }

  testWidgets(
      'petting loads old saves, clamps friendship and preserves progress',
      (tester) async {
    final existing = <String, Object>{
      'coins': 137,
      'friendship': 99,
      'apples': 4,
      'has_ball': true,
      'cleared_levels': ['1', '2'],
      'shape_cleared_levels': ['1'],
      'kana_lv1_cleared_rows': ['0', '1'],
      'last_clear_2': '2026-11-30T12:00:00.000',
      'v10_completions_counting': 7,
      'v11_hints_counting': 3,
      'kana_letter_attempts_v1': '{"あ":4}',
    };
    SharedPreferences.setMockInitialValues(existing);
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    expect(tester.widget<Fuwamaru>(find.byType(Fuwamaru)).friendship, 99);
    await stroke(tester);
    final pet = tester.widget<Fuwamaru>(find.byType(Fuwamaru));
    expect(pet.friendship, 100);
    expect(['happy', 'shy'], contains(pet.mood));
    expect(pet.effect, '💕');
    expect(
        PettingReaction.choices
            .where((r) => find.text(r.message).evaluate().isNotEmpty)
            .length,
        1);
    final prefs = await SharedPreferences.getInstance();
    for (final entry in existing.entries) {
      expect(
          prefs.get(entry.key), entry.key == 'friendship' ? 100 : entry.value,
          reason: entry.key);
    }
    await tester.pump(PettingReaction.duration);
    expect(tester.widget<Fuwamaru>(find.byType(Fuwamaru)).mood, 'normal');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    expect(tester.widget<Fuwamaru>(find.byType(Fuwamaru)).friendship, 100);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('feeding blocks both stroking and tapping, then petting resumes',
      (tester) async {
    SharedPreferences.setMockInitialValues({'friendship': 10, 'apples': 1});
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    await tester.tap(find.text('おせわ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('🍎 りんご　× 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await stroke(tester);
    await tester.tap(find.byType(PetInteraction));
    await tester.pump();
    final eating = tester.widget<Fuwamaru>(find.byType(Fuwamaru));
    expect(eating.mood, 'eating');
    expect(eating.heldItem, 'apple');
    expect(eating.friendship, 14);
    expect(find.textContaining('しゃくしゃく'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2400));
    await stroke(tester);
    expect(tester.widget<Fuwamaru>(find.byType(Fuwamaru)).friendship, 15);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('apples'), 0);
    expect(prefs.getInt('coins'), 20);
    await tester.pump(PettingReaction.duration);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
