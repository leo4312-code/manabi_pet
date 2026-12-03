import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart'
    show HomeScreenState;
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/inspect_save_data.dart';
import 'support/legacy_persistence_fixtures.dart';

void main() {
  for (final name in ['empty', 'full', 'partial']) {
    testWidgets(
        'legacy fixture $name loads and saves exactly as the pinned app',
        (tester) async {
      final input = legacyFixture(name, 'input');
      SharedPreferences.setMockInitialValues(input);
      await tester.pumpWidget(const ManabiPetApp());
      await tester.pump();
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      expect(inspectSaveData(home), legacyInitialState(name));
      final prefs = await SharedPreferences.getInstance();
      expect({for (final key in prefs.getKeys()) key: prefs.get(key)}, input,
          reason: 'Loading must not save defaults, repair, or clear keys.');
      home.careFeatures.petting.tap();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      expect({for (final key in prefs.getKeys()) key: prefs.get(key)},
          legacyFixture(name, 'after_tap'));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
