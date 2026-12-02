import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';

void main() {
  Future<void> showPet(WidgetTester tester, String mood,
      {int friendship = 0}) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(child: Fuwamaru(mood: mood, friendship: friendship)),
      ),
    ));
  }

  testWidgets('sleep uses the normal asset with eyelids and Zzz',
      (tester) async {
    await showPet(tester, 'sleeping', friendship: 100);
    expect(tester.widget<Image>(find.byType(Image)).image,
        const AssetImage('assets/characters/fuwamaru_normal.png'));
    expect(find.byKey(const ValueKey('sleeping-eyelids')), findsOneWidget);
    expect(find.text('Zzz'), findsOneWidget);
    expect(find.text('✨'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('waking removes the sleeping overlay and restores existing moods',
      (tester) async {
    await showPet(tester, 'sleeping');
    await showPet(tester, 'happy');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('sleeping-eyelids')), findsNothing);
    expect(find.text('Zzz'), findsNothing);
    expect(tester.widget<Image>(find.byType(Image)).image,
        const AssetImage('assets/characters/fuwamaru_happy.png'));
    await showPet(tester, 'eating');
    expect(tester.widget<Image>(find.byType(Image)).image,
        const AssetImage('assets/characters/fuwamaru_eating.png'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sleeping breathes slowly without rebuilding the illustration',
      (tester) async {
    await showPet(tester, 'sleeping');
    double bob() => tester
        .widget<Transform>(find
            .descendant(
                of: find.byType(Fuwamaru), matching: find.byType(Transform))
            .first)
        .transform
        .storage[13];
    expect(bob(), closeTo(0, 0.01));
    await tester.pump(const Duration(milliseconds: 1300));
    expect(bob(), closeTo(2, 0.01));
    await tester.pump(const Duration(milliseconds: 1300));
    expect(bob(), closeTo(0, 0.01));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
