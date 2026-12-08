import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart'
    show HomeScreenState;
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/main.dart';
import 'package:manabi_pet/features/care/bathing/bathing_session.dart';
import 'package:manabi_pet/features/care/bathing/bathing_dialog.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:manabi_pet/features/care/napping/nap_dialog.dart';
import 'package:manabi_pet/features/care/petting/pet_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/bathing_gestures.dart';
import 'support/napping_actions.dart';

void main() {
  Fuwamaru homePet(WidgetTester tester) =>
      tester.widget<Fuwamaru>(find.descendant(
          of: find.byType(HomeScreen), matching: find.byType(Fuwamaru)));

  Future<void> stroke(WidgetTester tester) async {
    final pet = find.byType(PetInteraction);
    await tester.ensureVisible(pet);
    final finger = await tester.startGesture(tester.getCenter(pet));
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(-40, 0));
    await finger.up();
    await tester.pump();
    await tester.pump();
  }

  Future<void> startBath(WidgetTester tester) async {
    await tester.ensureVisible(find.text('おせわ'));
    await tester.tap(find.text('おせわ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('🛁 おふろ（むりょう）'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> finishBath(WidgetTester tester) async {
    await rubBath(tester);
    await tester.tap(find.text('🚿 シャワーを あびる'));
    await tester.pump();
    await tester.pump(BathingSession.showerDuration);
    await rubBath(tester);
  }

  Future<void> closeModal(WidgetTester tester, {bool completed = false}) async {
    await tester.tap(find.text(completed ? 'おへやへ' : 'やめて おへやへ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> showApp(WidgetTester tester, Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    await tester.pumpWidget(const ManabiPetApp());
    await tester.pump();
  }

  for (final initial in [10, 98]) {
    for (final napFirst in [false, true]) {
      testWidgets(
          'all three features coexist: friendship $initial, napFirst $napFirst',
          (tester) async {
        final saved = <String, Object>{
          'coins': 0,
          'friendship': initial,
          'apples': 3,
          'strawberries': 2,
          'cakes': 1,
          'has_ball': true,
          'has_teddy': true,
          'has_plant': true,
          'has_rug': true,
          'has_lamp': true,
          'plant_placed': true,
          'rug_placed': false,
          'lamp_placed': true,
          'cleared_levels': ['1', '2'],
          'shape_cleared_levels': ['1'],
          'sorting_cleared_levels': ['1'],
          'pattern_cleared_levels': ['1'],
          'kana_cleared_levels': ['1'],
          'kana_lv1_cleared_rows': ['0', '1'],
          'last_clear_2': '2026-11-30T12:00:00.000',
          'v10_completions_counting': 7,
          'v11_mistakes_counting': 2,
          'v11_hints_counting': 3,
          'kana_letter_attempts_v1': '{"あ":4}',
          'kana_letter_first_try_v1': '{"あ":2}',
          'kana_letter_hints_v1': '{"あ":1}',
          'legacy_custom_key': 'preserved',
        };
        await showApp(tester, saved);
        expect(find.byType(PetInteraction), findsOneWidget);
        expect(find.text('おひるね'), findsOneWidget);
        await stroke(tester);
        expect(homePet(tester).friendship, (initial + 1).clamp(0, 100));
        for (final nap in [napFirst, !napFirst]) {
          if (nap) {
            await startNapFromHome(tester);
            await wakeNap(tester);
            final dialog = tester.widget<NapDialog>(find.byType(NapDialog));
            dialog.onCompleted('duplicate');
          } else {
            await startBath(tester);
            await finishBath(tester);
            tester
                .widget<BathingDialog>(find.byType(BathingDialog))
                .onCompleted();
            await rubBath(tester);
          }
          await closeModal(tester, completed: true);
        }
        final expected = (initial + 12).clamp(0, 100);
        expect(homePet(tester).friendship, expected);
        final prefs = await SharedPreferences.getInstance();
        for (final entry in saved.entries) {
          expect(prefs.get(entry.key),
              entry.key == 'friendship' ? expected : entry.value,
              reason: entry.key);
        }
        await tester.pump(const Duration(milliseconds: 1600));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(const ManabiPetApp());
        await tester.pump();
        expect(homePet(tester).friendship, expected);
        expect(find.byType(PetInteraction), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets(
      'feeding blocks petting, bath, nap and toys without changing its message',
      (tester) async {
    await showApp(tester, {'friendship': 10, 'apples': 1, 'has_ball': true});
    await tester.tap(find.text('おせわ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('🍎 りんご　× 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.petting.tap();
    home.careFeatures.petting.stroke();
    home.careFeatures.playing.play('ball');
    home.careFeatures.playing.open();
    home.careFeatures.bathing.open();
    home.careFeatures.napping.open();
    await stroke(tester);
    expect(homePet(tester).friendship, 14);
    expect(homePet(tester).mood, 'eating');
    expect(homePet(tester).heldItem, 'apple');
    expect(find.textContaining('しゃくしゃく'), findsOneWidget);
    expect(find.byType(BathingDialog), findsNothing);
    expect(find.byType(NapDialog), findsNothing);
    expect(find.text('🧸 なにで あそぶ？'), findsNothing);
    await tester.pump(const Duration(milliseconds: 2500));
    await startBath(tester);
    await closeModal(tester);
    await startNapFromHome(tester);
    await closeModal(tester);
    expect(homePet(tester).friendship, 14);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'replacing a meal keeps the latest food after the earlier timer expires',
      (tester) async {
    await showApp(tester, {'friendship': 10, 'apples': 1, 'strawberries': 1});
    Future<DateTime> feed(String label) async {
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      home.careFeatures.openMenu();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final started = tester.binding.clock.now();
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return started;
    }

    final firstStart = await feed('🍎 りんご　× 1');
    final secondStart = await feed('🍓 いちご　× 1');
    await tester.pump(firstStart
        .add(const Duration(milliseconds: 2410))
        .difference(tester.binding.clock.now()));
    expect(homePet(tester).mood, 'eating');
    expect(homePet(tester).heldItem, 'strawberry');
    expect(find.textContaining('いちご おいしい'), findsOneWidget);
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.bathing.open();
    home.careFeatures.napping.open();
    home.careFeatures.petting.stroke();
    await tester.pump();
    expect(homePet(tester).friendship, 18);
    expect(find.byType(BathingDialog), findsNothing);
    expect(find.byType(NapDialog), findsNothing);
    await tester.pump(secondStart
        .add(const Duration(milliseconds: 2410))
        .difference(tester.binding.clock.now()));
    expect(homePet(tester).mood, 'normal');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('apples'), 0);
    expect(prefs.getInt('strawberries'), 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('latest toy jump survives an earlier toy animation timer',
      (tester) async {
    await showApp(tester, {'friendship': 10, 'has_ball': true});
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.careFeatures.playing.play('ball');
    await tester.pump(const Duration(milliseconds: 100));
    home.careFeatures.playing.play('ball');
    await tester.pump(const Duration(milliseconds: 330));
    expect(home.jumping, isTrue);
    await tester.pump(const Duration(milliseconds: 100));
    expect(home.jumping, isFalse);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final nap in [false, true]) {
    testWidgets(
        'active ${nap ? 'nap' : 'bath'} excludes other care, including after completion',
        (tester) async {
      await showApp(tester, {'friendship': 10, 'apples': 2, 'has_ball': true});
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      home.careFeatures.petting.stroke();
      await tester.pump();
      if (nap) {
        await startNapFromHome(tester);
      } else {
        await startBath(tester);
      }
      await tester.pump(const Duration(milliseconds: 1800));
      void attemptOtherCare() {
        home.careFeatures.petting.tap();
        home.careFeatures.petting.stroke();
        home.careFeatures.playing.play('ball');
        home.careFeatures.openMenu();
        home.careFeatures.playing.open();
        home.careFeatures.napping.open();
        home.careFeatures.bathing.open();
      }

      attemptOtherCare();
      await tester.pump();
      expect(homePet(tester).friendship, 11);
      expect(find.byType(NapDialog), nap ? findsOneWidget : findsNothing);
      expect(find.byType(BathingDialog), nap ? findsNothing : findsOneWidget);
      expect(find.text('🍽️ ふわまるの おせわ'), findsNothing);
      if (nap) {
        await tuckInNap(tester);
        await tester.tap(find.text('☀️ おこす'));
        await tester.pump();
      } else {
        await finishBath(tester);
      }
      await tester.pump(const Duration(seconds: 3));
      attemptOtherCare();
      await tester.pump();
      final expected = nap ? 16 : 17;
      expect(homePet(tester).friendship, expected);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('apples'), 2);
      await closeModal(tester, completed: true);
      // The old wake/celebration timer must not unlock the next kind of care.
      if (nap) {
        await startBath(tester);
      } else {
        await startNapFromHome(tester);
      }
      await tester.pump(const Duration(milliseconds: 1800));
      attemptOtherCare();
      await tester.pump();
      expect(homePet(tester).friendship, expected);
      expect(find.byType(NapDialog), nap ? findsNothing : findsOneWidget);
      expect(find.byType(BathingDialog), nap ? findsOneWidget : findsNothing);
      await closeModal(tester);
      home.careFeatures.petting.stroke();
      await tester.pump();
      expect(homePet(tester).friendship, expected + 1);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
        'a stroke interrupted by ${nap ? 'nap' : 'bath'} cannot resume after back',
        (tester) async {
      await showApp(tester, {'friendship': 10});
      final pet = find.byType(PetInteraction);
      final finger = await tester.startGesture(tester.getCenter(pet));
      await finger.moveBy(const Offset(30, 0));
      await finger.moveBy(const Offset(5, 0));
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      if (nap) {
        home.careFeatures.napping.open();
      } else {
        home.careFeatures.bathing.open();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await finger.moveBy(const Offset(-45, 0));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await finger.moveBy(const Offset(45, 0));
      await finger.moveBy(const Offset(-45, 0));
      await finger.up();
      await tester.pump();
      expect(homePet(tester).friendship, 10);
      await stroke(tester);
      expect(homePet(tester).friendship, 11);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
