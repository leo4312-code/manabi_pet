import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/features/care/napping/nap_session.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/features/care/napping/nap_dialog.dart';

import 'support/napping_actions.dart';

void main() {
  Future<void> openNap(
      WidgetTester tester, void Function(String) onCompleted) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        return Scaffold(
          body: TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => NapDialog(
                reactions: NapWakeReactions(Random(42)),
                onCompleted: onCompleted,
              ),
            ),
            child: const Text('Open nap'),
          ),
        );
      }),
    ));
    await tester.tap(find.text('Open nap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('tucking in moves the duvet and only one wake completes the nap',
      (tester) async {
    final messages = <String>[];
    await openNap(tester, messages.add);
    final button = find.byKey(const ValueKey('nap-wake-button'));
    expect(find.text('ねむい'), findsOneWidget);
    expect(button, findsNothing);
    Finder sprite(String file) => find.byWidgetPredicate((widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == 'assets/care/$file.png');
    final duvet = sprite('nap_duvet');
    final folded = tester.getRect(duvet);
    expect(sprite('nap_fuwamaru'), findsOneWidget);
    expect(sprite('nap_pillow'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nap-cover-button')));
    await tester.pump();
    expect(find.text('おふとん'), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.pump(NapSession.dozeOffDelay);
    expect(tester.getRect(duvet), isNot(folded));
    expect(find.text('ねる'), findsOneWidget);
    expect(find.text('Zzz'), findsOneWidget);
    final wake = tester.widget<FilledButton>(button).onPressed!;
    wake();
    wake();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(messages.length, 1);
    expect(NapWakeReactions.messages, contains(messages.single));
    expect(find.text('おきる'), findsOneWidget);
    expect(find.text(messages.single), findsOneWidget);
    expect(tester.widget<Fuwamaru>(find.byType(Fuwamaru)).mood, 'happy');
    expect(sprite('nap_fuwamaru'), findsNothing);
    expect(find.text('Zzz'), findsNothing);
    await tester.tap(find.text('おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(NapDialog), findsNothing);
  });

  testWidgets('sleeping waits for the child and does not reward automatically',
      (tester) async {
    var completions = 0;
    await openNap(tester, (_) => completions++);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('ねむい'), findsOneWidget);
    await tuckInNap(tester);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('ねる'), findsOneWidget);
    expect(completions, 0);
    await tester.tap(find.text('☀️ おこす'));
    await tester.pump();
    expect(completions, 1);
    await tester.tap(find.text('おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('cancelling before sleep disposes the timer without reward',
      (tester) async {
    var completions = 0;
    await openNap(tester, (_) => completions++);
    await tester.tap(find.byKey(const ValueKey('nap-cover-button')));
    await tester.pump();
    await tester.tap(find.text('やめて おへやへ'));
    await tester.pump();
    await tester.pump(NapSession.dozeOffDelay);
    expect(find.byType(NapDialog), findsNothing);
    expect(completions, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('system back during sleep cancels without reward',
      (tester) async {
    var completions = 0;
    await openNap(tester, (_) => completions++);
    await tuckInNap(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(NapDialog), findsNothing);
    expect(completions, 0);
  });

  for (final size in [
    const Size(320, 640),
    const Size(768, 1024),
    const Size(1024, 768)
  ]) {
    testWidgets('$size: bedding and nap controls fit', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var completions = 0;
      await openNap(tester, (_) => completions++);
      await tuckInNap(tester);
      final screen = Offset.zero & size;
      for (final file in ['nap_fuwamaru', 'nap_pillow', 'nap_duvet']) {
        final sprite = find.byWidgetPredicate((widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == 'assets/care/$file.png');
        final rect = tester.getRect(sprite);
        expect(screen.contains(rect.topLeft), isTrue);
        expect(screen.contains(rect.bottomRight), isTrue);
      }
      await tester.tap(find.text('☀️ おこす'));
      await tester.pump();
      expect(completions, 1);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('おへやへ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(NapDialog), findsNothing);
    });
  }
}
