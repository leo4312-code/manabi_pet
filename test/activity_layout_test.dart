import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/widgets/activity_surface.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';

void main() {
  const viewports = {
    'phone portrait': Size(360, 640),
    'iPad landscape': Size(1024, 768),
    'PC': Size(1440, 900),
  };
  for (final viewport in viewports.entries) {
    testWidgets('${viewport.key}: room art and dialog actions fit',
        (tester) async {
      await tester.binding.setSurfaceSize(viewport.value);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(ManabiPetApp(
        store: FakeAppStore(AppSaveData(coins: 100, apples: 1)),
      ));
      await tester.pump();

      Future<void> tap(String label) async {
        final target = find.text(label).first;
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      void checkDialog(String action, {required String artwork}) {
        final dialog = find.byType(ActivityDialog);
        expect(dialog, findsOneWidget);
        final surface = tester.getRect(find
            .descendant(
              of: dialog,
              matching: find.byWidgetPredicate((widget) =>
                  widget is Material && widget.shape is RoundedRectangleBorder),
            )
            .first);
        final screen = Offset.zero & viewport.value;
        expect(screen.contains(surface.topLeft), isTrue);
        expect(screen.contains(surface.bottomRight), isTrue,
            reason: '$surface');
        final button = find.ancestor(
          of: find.text(action),
          matching: find.byType(TextButton),
        );
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        expect(button.hitTestable(), findsOneWidget);
        final image = tester
            .widgetList<Image>(
              find.descendant(of: dialog, matching: find.byType(Image)),
            )
            .singleWhere((image) => image.image == AssetImage(artwork));
        expect(image.fit, BoxFit.contain);
        expect(image.excludeFromSemantics, isTrue);
        expect(tester.takeException(), isNull);
      }

      await tap('まなぶ');
      checkDialog('おへやへ', artwork: 'assets/backgrounds/study_room.jpg');
      await tap('おへやへ');
      await tap('おみせ');
      checkDialog('おへやへ', artwork: 'assets/backgrounds/home_room.jpg');
      await tap('おへやへ');
      await tap('おせわ');
      await tap('🛁 おふろ（むりょう）');
      checkDialog('やめて おへやへ', artwork: 'assets/backgrounds/wash_room.jpg');
      expect(find.byKey(const ValueKey('bathing-touch-area')).hitTestable(),
          findsOneWidget);
      await tap('やめて おへやへ');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
