import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/services/nap_session.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/widgets/nap_dialog.dart';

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

  testWidgets('three phases and repeated wake commands complete once',
      (tester) async {
    final messages = <String>[];
    await openNap(tester, messages.add);
    final button = find.byKey(const ValueKey('nap-wake-button'));
    expect(find.text('ねむい'), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('ねむい'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ねる'), findsOneWidget);
    expect(find.byKey(const ValueKey('sleeping-eyelids')), findsOneWidget);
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
    expect(find.byKey(const ValueKey('sleeping-eyelids')), findsNothing);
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
    await tester.pump(NapSession.dozeOffDelay);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(NapDialog), findsNothing);
    expect(completions, 0);
  });

  testWidgets('small phones can reach the wake and return buttons',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var completions = 0;
    await openNap(tester, (_) => completions++);
    await tester.pump(NapSession.dozeOffDelay);
    await tester.tap(find.text('☀️ おこす'));
    await tester.pump();
    expect(completions, 1);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(NapDialog), findsNothing);
  });
}
