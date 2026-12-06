import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/model/outfit.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/care/nursing/nursing_dialog.dart';
import 'package:manabi_pet/features/care/nursing/nursing_session.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';

final _dialog = find.byType(NursingDialog);
Finder _action(NursingAction action) =>
    find.byKey(ValueKey('nursing-${action.name}'));

Future<void> _frame(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _frame(tester);
}

void main() {
  test('unique care actions recover once and a new session starts empty', () {
    final session = NursingSession();
    expect(session.claimCompletion(), isFalse);
    expect(session.apply(NursingAction.water), isTrue);
    expect(session.apply(NursingAction.water), isFalse);
    expect(session.apply(NursingAction.blanket), isTrue);
    expect(session.complete, isFalse);
    expect(session.apply(NursingAction.towel), isTrue);
    expect(session.complete, isTrue);
    expect(session.claimCompletion(), isTrue);
    expect(session.claimCompletion(), isFalse);
    expect(NursingSession().count, 0);
  });

  for (final size in [const Size(1024, 768), const Size(768, 1024)]) {
    testWidgets('$size nursing blocks other care and saves once',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = FakeAppStore(AppSaveData(
        coins: 33,
        apples: 2,
        friendship: 51,
        hasRug: true,
        rugPlaced: true,
        clearedLevels: {1},
        outfit: {OutfitSlot.hat: Accessory.beret},
      ));
      await tester.pumpWidget(ManabiPetApp(store: store));
      await _frame(tester);
      final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
      await _tap(tester, find.text('おせわ'));
      await _tap(tester, find.text('かんびょう'));
      expect(home.careCoordinator.active?.action.id, 'nursing');
      expect(find.text('ちょっと げんきが ないみたい'), findsOneWidget);
      home.careFeatures.feeding.feed('apple');
      await home.careFeatures.bathing.open();
      await home.careFeatures.napping.open();
      expect(home.careCoordinator.active?.action.id, 'nursing');
      expect(home.controller.state.apples, 2);
      final stale = tester.widget<NursingDialog>(_dialog).onCompleted;

      await _tap(tester, _action(NursingAction.water));
      await _tap(tester, find.text('やめて おへやへ'));
      stale();
      expect(store.saves, isEmpty);
      expect(home.controller.state.friendship, 51);

      home.careFeatures.nursing.open();
      await _frame(tester);
      expect(find.text('ちょっと げんきが ないみたい'), findsOneWidget);
      for (final action in [
        NursingAction.water,
        NursingAction.towel,
        NursingAction.blanket
      ]) {
        await _tap(tester, _action(action));
      }
      expect(find.text('こものを おいて おふとんで ひとやすみ'), findsOneWidget);
      expect(home.controller.state.friendship, 51);
      await tester.pump(const Duration(milliseconds: 1200));
      final repeat = tester.widget<NursingDialog>(_dialog).onCompleted;
      repeat();
      repeat();
      await home.controller.flush();
      expect(find.text('なかよし ＋2！'), findsOneWidget);
      expect(store.saves, hasLength(1));
      final saved = store.saves.single;
      expect(saved.friendship, 53);
      expect(saved.coins, 33);
      expect(saved.apples, 2);
      expect(saved.rugPlaced, isTrue);
      expect(saved.clearedLevels, {1});
      expect(saved.outfit, {OutfitSlot.hat: Accessory.beret});
      await _tap(tester, find.text('おへやへ'));
      expect(_dialog, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('pretend medicine requires an adult answer and gives no progress',
      (tester) async {
    var completions = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: NursingDialog(outfit: const {}, onCompleted: () => completions++),
    )));
    await _tap(tester, find.text('おとなと お薬ごっこ'));
    final confirm = find.widgetWithText(FilledButton, 'おとなが わたす');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    final question = find.textContaining('保護者確認');
    final numbers =
        RegExp(r'\d+').allMatches(tester.widget<Text>(question).data!);
    final answer = numbers.map((n) => int.parse(n[0]!)).reduce((a, b) => a + b);
    await tester.enterText(find.byType(TextField), '$answer');
    await tester.pump();
    await _tap(tester, confirm);
    expect(find.text('おとなが お薬ごっこを てつだったよ'), findsOneWidget);
    expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0);
    expect(completions, 0);
  });
}
