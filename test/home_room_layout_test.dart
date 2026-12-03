import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';

void main() {
  const sizes = {
    'iPad landscape': Size(1180, 820),
    'compact iPad landscape': Size(1024, 768),
    'PC landscape': Size(1440, 900),
    'phone portrait': Size(390, 720),
  };

  for (final entry in sizes.entries) {
    testWidgets('${entry.key}: full artwork, pet, furniture and menu fit',
        (tester) async {
      await tester.binding.setSurfaceSize(entry.value);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final store = FakeAppStore(AppSaveData(
        hasLamp: true,
        lampPlaced: true,
        hasRug: true,
        rugPlaced: true,
        hasPlant: true,
        plantPlaced: true,
      ));
      await tester.pumpWidget(ManabiPetApp(store: store));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final scene = find.byKey(const ValueKey('home-room-art'));
      final rect = tester.getRect(scene);
      final background = tester
          .widgetList<Container>(
              find.descendant(of: scene, matching: find.byType(Container)))
          .map((container) => container.decoration)
          .whereType<BoxDecoration>()
          .map((decoration) => decoration.image)
          .whereType<DecorationImage>()
          .single;
      expect(background.image,
          const AssetImage('assets/backgrounds/home_room.jpg'));
      expect(background.fit, BoxFit.contain);
      expect(rect.width / rect.height, closeTo(2, .001));

      final pet = find.byType(Fuwamaru);
      final renderSize = tester.getSize(pet);
      final petRect = Rect.fromPoints(
        tester.getTopLeft(pet),
        tester.getBottomRight(pet),
      );
      expect(renderSize.width / renderSize.height, closeTo(250 / 205, .001));
      final targetArtHeight = entry.value.width < 600 ? .92 : .92 * .84;
      expect(petRect.height / rect.height, closeTo(targetArtHeight, .02));
      final hitRect =
          tester.getRect(find.byKey(const ValueKey('home-room-pet')));
      expect(hitRect.height / rect.height, closeTo(.92, .001));
      expect(petRect.top + .86 * petRect.height,
          closeTo(hitRect.top + .86 * hitRect.height, .01));
      expect(rect.contains(petRect.topLeft), isTrue);
      expect(rect.contains(petRect.bottomRight), isTrue);
      for (final furniture in [
        find.text('💡'),
        find.text('🪴'),
        find.byKey(const ValueKey('home-room-rug')),
      ]) {
        expect(rect.contains(tester.getCenter(furniture)), isTrue);
      }
      final viewport = Offset.zero & entry.value;
      for (final label in ['まなぶ', 'おせわ', 'おひるね', 'おみせ', 'あそぶ', 'おへや']) {
        final button = find.ancestor(
          of: find.text(label),
          matching: find.byType(FilledButton),
        );
        expect(viewport.contains(tester.getTopLeft(button)), isTrue);
        expect(viewport.contains(tester.getBottomRight(button)), isTrue,
            reason: '$label: ${tester.getRect(button)}');
      }

      await tester.tap(pet);
      await tester.pump();
      expect(store.saves.single.friendship, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
