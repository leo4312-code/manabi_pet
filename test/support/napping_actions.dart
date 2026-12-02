import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/nap_session.dart';

Future<void> startNapFromHome(WidgetTester tester) async {
  await tester.ensureVisible(find.text('おひるね'));
  await tester.tap(find.text('おひるね'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> wakeNap(WidgetTester tester) async {
  await tester.pump(NapSession.dozeOffDelay);
  await tester.tap(find.text('☀️ おこす'));
  await tester.pump();
  await tester.pump();
}

Future<void> returnFromNap(WidgetTester tester) async {
  await tester.tap(find.text('おへやへ'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1600));
}
