import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart'
    show HomeScreenState;
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/main.dart';
import 'package:manabi_pet/features/care/bathing/bathing_session.dart';
import 'package:manabi_pet/features/care/bathing/bathing_dialog.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bathing_gestures.dart';

void main() {
  Future<void> openBath(WidgetTester tester) async {
    await tester.tap(find.text('おせわ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('🛁 おふろ（むりょう）'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Fuwamaru homePet(WidgetTester tester) =>
      tester.widget<Fuwamaru>(find.descendant(
          of: find.byType(HomeScreen), matching: find.byType(Fuwamaru)));

  for (final initialFriendship in [0, 99]) {
    testWidgets(
        'free bath preserves old saves and rewards once from $initialFriendship',
        (tester) async {
      final saved = <String, Object>{
        'coins': 0,
        'friendship': initialFriendship,
        'apples': 2,
        'strawberries': 1,
        'cakes': 1,
        'has_ball': true,
        'has_plant': true,
        'plant_placed': true,
        'cleared_levels': ['1', '2'],
        'kana_lv1_cleared_rows': ['0', '1'],
        'last_clear_2': '2026-11-30T12:00:00.000',
        'v10_completions_counting': 7,
        'v11_hints_counting': 3,
        'kana_letter_attempts_v1': '{"あ":4}',
      };
      SharedPreferences.setMockInitialValues(saved);
      await tester.pumpWidget(const ManabiPetApp());
      await tester.pump();
      await openBath(tester);
      await rubBath(tester);
      await tester.tap(find.text('🚿 シャワーを あびる'));
      await tester.pump();
      await tester.pump(BathingSession.showerDuration);
      await rubBath(tester);
      // Duplicate completion callbacks and further movement do not add points.
      tester.widget<BathingDialog>(find.byType(BathingDialog)).onCompleted();
      await rubBath(tester);
      await tester.pump(const Duration(seconds: 3));
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      home.careFeatures.petting.tap();
      home.careFeatures.playing.play('ball');
      await tester.pump();
      final expected = (initialFriendship + 6).clamp(0, 100);
      expect(homePet(tester).friendship, expected);
      final prefs = await SharedPreferences.getInstance();
      for (final entry in saved.entries) {
        expect(prefs.get(entry.key),
            entry.key == 'friendship' ? expected : entry.value,
            reason: entry.key);
      }
      await tester.tap(find.text('おへやへ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      expect(homePet(tester).mood, 'normal');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const ManabiPetApp());
      await tester.pump();
      expect(homePet(tester).friendship, expected);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('cancel is free and normal tapping resumes', (tester) async {
    SharedPreferences.setMockInitialValues({'coins': 5, 'friendship': 10});
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    await openBath(tester);
    await tester.tap(find.text('やめて おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(homePet(tester).friendship, 10);
    await tester.tap(find.byType(Fuwamaru));
    await tester.pump();
    expect(homePet(tester).friendship, 11);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('coins'), 5);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('old timers and normal tap callbacks cannot interrupt a bath',
      (tester) async {
    SharedPreferences.setMockInitialValues({'friendship': 10});
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    await tester.tap(find.byType(Fuwamaru));
    await tester.pump();
    // Start before the tap reaction timer finishes.
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.bathing.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    home.careFeatures.petting.tap();
    await tester.pump();
    expect(homePet(tester).friendship, 11);
    expect(find.byType(BathingDialog), findsOneWidget);
    await tester.tap(find.text('やめて おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    home.careFeatures.petting.tap();
    await tester.pump();
    expect(homePet(tester).friendship, 11);
    expect(homePet(tester).mood, isNot('normal'));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('feeding retains priority until its animation finishes',
      (tester) async {
    SharedPreferences.setMockInitialValues({'friendship': 10, 'apples': 1});
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    await tester.tap(find.text('おせわ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('🍎 りんご　× 1'));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.bathing.open();
    await tester.pump();
    expect(find.byType(BathingDialog), findsNothing);
    expect(homePet(tester).mood, 'eating');
    expect(homePet(tester).friendship, 14);
    await tester.pump(const Duration(milliseconds: 2500));
    await openBath(tester);
    expect(find.byType(BathingDialog), findsOneWidget);
    await tester.tap(find.text('やめて おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(homePet(tester).friendship, 14);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
