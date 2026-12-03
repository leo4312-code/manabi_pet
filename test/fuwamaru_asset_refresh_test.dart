import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const cases = [
    (mood: 'normal', heldItem: '', suffix: 'normal'),
    (mood: 'happy', heldItem: '', suffix: 'happy'),
    (mood: 'shy', heldItem: '', suffix: 'shy'),
    (mood: 'surprised', heldItem: '', suffix: 'surprised'),
    (mood: 'thinking', heldItem: '', suffix: 'thinking'),
    (mood: 'eating', heldItem: 'apple', suffix: 'eating_apple'),
    (mood: 'eating', heldItem: 'strawberry', suffix: 'eating_strawberry'),
    (mood: 'eating', heldItem: 'cake', suffix: 'eating_cake'),
    (mood: 'eating', heldItem: '', suffix: 'eating'),
  ];

  for (final illustration in cases) {
    testWidgets('renders the bundled ${illustration.suffix} illustration',
        (tester) async {
      final path = 'assets/characters/fuwamaru_${illustration.suffix}.png';
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: Fuwamaru(
              mood: illustration.mood,
              heldItem: illustration.heldItem,
              friendship: 80,
            ),
          ),
        ),
      ));

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, AssetImage(path));
      expect(
          (image.width, image.height, image.fit), (220, 195, BoxFit.contain));
      expect(find.text('✨'), findsOneWidget);

      await tester.runAsync(() async {
        await precacheImage(image.image, tester.element(find.byType(Image)));
      });
      await tester.pump();
      final rendered = tester
          .widget<RawImage>(find.descendant(
            of: find.byType(Fuwamaru),
            matching: find.byType(RawImage),
          ))
          .image;
      expect(rendered, isNotNull);
      expect((rendered!.width, rendered.height), (724, 724));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
