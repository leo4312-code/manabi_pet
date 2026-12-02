import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Simulate a child's back-and-forth finger movement inside the bath area.
Future<void> rubBath(WidgetTester tester,
    {Offset direction = const Offset(60, 0)}) async {
  final area = find.byKey(const ValueKey('bathing-touch-area'));
  final finger = await tester.startGesture(tester.getCenter(area));
  await finger.moveBy(direction / 2);
  for (var i = 0; i < 12; i++) {
    await finger.moveBy(i.isEven ? -direction : direction);
  }
  await finger.up();
  await tester.pump();
}
