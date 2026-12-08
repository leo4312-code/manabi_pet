import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart'
    show HomeScreenState;
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/main.dart';
import 'package:manabi_pet/features/care/napping/nap_session.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/features/care/napping/nap_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/napping_actions.dart';

void main() {
  Fuwamaru homePet(WidgetTester tester) =>
      tester.widget<Fuwamaru>(find.descendant(
          of: find.byType(HomeScreen), matching: find.byType(Fuwamaru)));

  for (final initialFriendship in [0, 99]) {
    testWidgets(
        'nap preserves old saves and rewards once from $initialFriendship',
        (tester) async {
      final saved = <String, Object>{
        'coins': 137,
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
      await startNapFromHome(tester);
      await wakeNap(tester);
      final dialog = tester.widget<NapDialog>(find.byType(NapDialog));
      dialog.onCompleted('duplicate');
      await tester.pump();
      final expected = (initialFriendship + 5).clamp(0, 100);
      expect(homePet(tester).friendship, expected);
      final prefs = await SharedPreferences.getInstance();
      for (final entry in saved.entries) {
        expect(prefs.get(entry.key),
            entry.key == 'friendship' ? expected : entry.value,
            reason: entry.key);
      }
      expect(find.text('duplicate'), findsNothing);
      await returnFromNap(tester);
      expect(homePet(tester).mood, 'normal');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const ManabiPetApp());
      await tester.pump();
      expect(homePet(tester).friendship, expected);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('cancellation has no cost and normal taps resume',
      (tester) async {
    SharedPreferences.setMockInitialValues({'coins': 0, 'friendship': 10});
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    await startNapFromHome(tester);
    await tester.tap(find.text('やめて おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(homePet(tester).friendship, 10);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.petting.tap();
    await tester.pump();
    expect(homePet(tester).friendship, 11);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('coins'), 0);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('feeding blocks nap until its animation has finished',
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
    home.careFeatures.napping.open();
    await tester.pump();
    expect(find.byType(NapDialog), findsNothing);
    expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'おひるね'))
            .onPressed,
        isNull);
    expect(homePet(tester).mood, 'eating');
    expect(homePet(tester).friendship, 14);
    await tester.pump(const Duration(milliseconds: 2500));
    expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'おひるね'))
            .onPressed,
        isNotNull);
    await startNapFromHome(tester);
    expect(find.byType(NapDialog), findsOneWidget);
    await tester.tap(find.text('やめて おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(homePet(tester).friendship, 14);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('old timers and competing care cannot interrupt an active nap',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'friendship': 10, 'has_ball': true});
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.petting.tap();
    await tester.pump();
    home.careFeatures.napping.open();
    home.careFeatures.napping.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    home.careFeatures.petting.tap();
    home.careFeatures.playing.play('ball');
    await tester.pump();
    expect(find.byType(NapDialog), findsOneWidget);
    expect(homePet(tester).friendship, 11);
    await tuckInNap(tester);
    await tester.tap(find.text('☀️ おこす'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    home.careFeatures.petting.tap();
    home.careFeatures.playing.play('ball');
    await tester.pump();
    expect(homePet(tester).friendship, 16);
    await returnFromNap(tester);
    home.careFeatures.playing.play('ball');
    await tester.pump();
    expect(homePet(tester).friendship, 18);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('two distinct naps award twice and choose different messages',
      (tester) async {
    SharedPreferences.setMockInitialValues({'friendship': 10});
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
    final messages = <String>[];
    for (var i = 0; i < 2; i++) {
      await startNapFromHome(tester);
      await wakeNap(tester);
      final line = NapWakeReactions.messages
          .singleWhere((line) => find.text(line).evaluate().isNotEmpty);
      messages.add(line);
      await returnFromNap(tester);
    }
    expect(messages[0], isNot(messages[1]));
    expect(homePet(tester).friendship, 20);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('friendship'), 20);
    expect(prefs.getInt('coins'), 20);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
