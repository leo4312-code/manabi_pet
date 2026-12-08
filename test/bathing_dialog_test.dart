import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/features/care/bathing/bathing_session.dart';
import 'package:manabi_pet/features/care/bathing/bathing_dialog.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';

import 'support/bathing_gestures.dart';

void main() {
  Future<void> openBath(WidgetTester tester, VoidCallback onCompleted) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        return Scaffold(
          body: TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => BathingDialog(onCompleted: onCompleted),
            ),
            child: const Text('Open bath'),
          ),
        );
      }),
    ));
    await tester.tap(find.text('Open bath'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  BathingEffectsPainter effects(WidgetTester tester) => tester
      .widget<CustomPaint>(find.byKey(const ValueKey('bathing-effects')))
      .painter! as BathingEffectsPainter;

  for (final size in [
    const Size(390, 700),
    const Size(768, 1024),
    const Size(1024, 768),
  ]) {
    testWidgets('$size bathtub and pet scale together and fit the scene',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await openBath(tester, () {});
      final scene =
          tester.getRect(find.byKey(const ValueKey('bathing-touch-area')));
      final tub = tester.getRect(find.byKey(const ValueKey('bath-tub')));
      final pet = tester.getRect(find.byType(Fuwamaru));
      expect(tub.width / pet.width, closeTo(278 / 250, .01));
      expect(tub.top, greaterThan(pet.center.dy));
      expect(tub.overlaps(pet), isTrue);
      expect(scene.contains(tub.topLeft), isTrue);
      expect(scene.contains(tub.bottomRight), isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  for (final direction in [const Offset(60, 0), const Offset(0, 60)]) {
    testWidgets('washing, showering and towel wiping work along $direction',
        (tester) async {
      var completions = 0;
      await openBath(tester, () => completions++);
      final shower = find.widgetWithText(FilledButton, '🚿 シャワーを あびる');
      expect(tester.widget<FilledButton>(shower).onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('bathing-touch-area')));
      await tester.pump();
      expect(effects(tester).foam, 0);
      await rubBath(tester, direction: direction);
      expect(effects(tester).foam, 1);
      expect(tester.widget<FilledButton>(shower).onPressed, isNotNull);
      await tester.tap(shower);
      await tester.pump();
      expect(effects(tester).shower, isTrue);
      await tester.pump(BathingSession.showerDuration ~/ 2);
      expect(effects(tester).foam, closeTo(0.5, 0.02));
      expect(tester.widget<FilledButton>(shower).onPressed, isNull);
      await tester.pump(BathingSession.showerDuration ~/ 2);
      expect(effects(tester).foam, 0);
      expect(effects(tester).shower, isFalse);
      expect(find.byKey(const ValueKey('bathing-towel')), findsOneWidget);
      expect(completions, 0);
      final headTowel = find.byKey(const ValueKey('bathing-head-towel'));
      expect(headTowel, findsNothing);
      await rubBath(tester, direction: direction);
      expect(completions, 1);
      expect(tester.widget<Fuwamaru>(find.byType(Fuwamaru)).mood, 'happy');
      expect(find.byKey(const ValueKey('bathing-towel')), findsNothing);
      expect((tester.widget<Image>(headTowel).image as AssetImage).assetName,
          'assets/care/bath_head_towel.png');
      expect(find.text('ぴかぴか！ おふろ きもちよかったよ！'), findsOneWidget);
      await rubBath(tester, direction: direction);
      expect(completions, 1);
      await tester.tap(find.text('おへやへ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(BathingDialog), findsNothing);
    });
  }

  testWidgets('cancelling during the shower disposes animation without reward',
      (tester) async {
    var completions = 0;
    await openBath(tester, () => completions++);
    await rubBath(tester);
    await tester.tap(find.text('🚿 シャワーを あびる'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('やめて おへやへ'));
    await tester.pump();
    await tester.pump(BathingSession.showerDuration);
    expect(find.byType(BathingDialog), findsNothing);
    expect(completions, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('system back cancels without completing', (tester) async {
    var completions = 0;
    await openBath(tester, () => completions++);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BathingDialog), findsNothing);
    expect(completions, 0);
  });

  testWidgets('bath fits a small phone and the towel follows a finger',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await openBath(tester, () {});
    expect(tester.takeException(), isNull);
    await rubBath(tester);
    await tester.tap(find.text('🚿 シャワーを あびる'));
    await tester.pump();
    await tester.pump(BathingSession.showerDuration);
    final towel = find.byKey(const ValueKey('bathing-towel'));
    expect((tester.widget<Image>(towel).image as AssetImage).assetName,
        'assets/care/bath_towel.png');
    final before = tester.getCenter(towel);
    final area = find.byKey(const ValueKey('bathing-touch-area'));
    final finger = await tester.startGesture(tester.getCenter(area));
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(const Offset(-50, -20));
    await tester.pump();
    expect(tester.getCenter(towel), isNot(before));
    await finger.up();
    await tester.tap(find.text('やめて おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });
}
