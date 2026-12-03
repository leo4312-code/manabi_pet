import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';

void main() {
  testWidgets('furniture sprites are bundled transparent PNGs', (tester) async {
    await tester.runAsync(() async {
      for (final name in ['rug', 'lamp_lit', 'lamp_unlit', 'plant']) {
        final data = await rootBundle.load('assets/furniture/$name.png');
        expect(data.getUint32(0), 0x89504e47, reason: name);
        expect(data.getUint8(25), 6, reason: '$name uses an RGBA channel');
        if (name.startsWith('lamp_')) {
          expect((data.getUint32(16), data.getUint32(20)), (272, 392));
        }
      }
    });
  });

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
      const furnitureAssets = {
        'lamp': 'lamp_lit',
        'plant': 'plant',
        'rug': 'rug',
      };
      for (final furniture in furnitureAssets.entries) {
        final finder = find.byKey(ValueKey('home-room-${furniture.key}'));
        final image = tester.widget<Image>(finder);
        expect(
            image.image, AssetImage('assets/furniture/${furniture.value}.png'));
        expect(image.fit, BoxFit.contain);
        final bounds = tester.getRect(finder);
        expect(rect.contains(bounds.topLeft), isTrue);
        expect(rect.contains(bounds.bottomRight), isTrue);
        expect(bounds.bottom, greaterThan(rect.top + rect.height * .77));
        if (furniture.key == 'rug') {
          expect(bounds.top, closeTo(rect.top + rect.height * .77, .01));
          expect(bounds.center.dx, closeTo(petRect.center.dx, .01));
        }
      }
      final viewport = Offset.zero & entry.value;
      for (final label in ['まなぶ', 'おせわ', 'おひるね', 'おみせ', 'あそぶ', 'もようがえ']) {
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
