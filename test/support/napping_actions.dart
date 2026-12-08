import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/care/napping/nap_session.dart';

Future<void> startNapFromHome(WidgetTester tester) async {
  await tester.ensureVisible(find.text('おひるね'));
  await tester.tap(find.text('おひるね'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> tuckInNap(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('nap-cover-button')));
  await tester.pump();
  await tester.pump(NapSession.dozeOffDelay);
}

Future<void> wakeNap(WidgetTester tester) async {
  await tuckInNap(tester);
  await tester.tap(find.text('☀️ おこす'));
  await tester.pump();
  await tester.pump();
}

Future<void> returnFromNap(WidgetTester tester) async {
  await tester.tap(find.text('おへやへ'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1600));
}
