import 'package:flutter_test/flutter_test.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/model/app_state.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/services/kana_catalog.dart';
import 'package:manabi_pet/widgets/kana_progress_panel.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';
import 'support/kana_player_mock.dart';

List<String> options(WidgetTester tester) => tester
    .widgetList<Semantics>(find.descendant(
        of: find.byType(HiraganaGameDialog), matching: find.byType(Semantics)))
    .map((widget) => widget.properties.label)
    .whereType<String>()
    .where((label) => label.startsWith('もじ '))
    .map((label) => label.substring(3))
    .toList();

Finder option(String kana) => find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == 'もじ $kana');

Future<void> startAudio(WidgetTester tester) async {
  final button = find.text('おとを きく').evaluate().isNotEmpty
      ? find.text('おとを きく')
      : find.text('もういちど きく');
  await tester.tap(button);
  await tester.pump();
  // AudioCache uses real file IO; the UI deadline must remain in fake time.
  for (var i = 0; i < 12; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }
}

Future<void> hear(WidgetTester tester, KanaPlayerMock player) async {
  await startAudio(tester);
  player.complete();
  await tester.pump();
}

Future<HomeScreenState> showHome(
    WidgetTester tester, FakeAppStore store) async {
  store.data = AppState.fromSaveData(store.data)
      .copyWith(audio: (music: false, effects: false));
  await tester.pumpWidget(ManabiPetApp(store: store));
  await tester.pump();
  return tester.state<HomeScreenState>(find.byType(HomeScreen));
}

void main() {
  late KanaPlayerMock player;
  setUpAll(() async {
    final bootstrap = KanaPlayerMock()..install();
    // The shared initialization future must outlive individual fake-time zones.
    await AudioPlayer.global.ensureInitialized();
    bootstrap.uninstall();
  });
  setUp(() {
    player = KanaPlayerMock()..install();
  });
  tearDown(() => player.uninstall());

  testWidgets(
      'LV2 is heard before answering; cancelled errors are saved without a penalty',
      (tester) async {
    final store = FakeAppStore(AppSaveData(coins: 50, kanaClearedLevels: {1}));
    final home = await showHome(tester, store);
    home.openHiraganaGame(2, rowIndex: 4);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final offered = options(tester);
    await tester.tap(option(offered.first));
    await tester.pump();
    expect(store.saves, isEmpty,
        reason: 'audio must be heard before selecting');
    await hear(tester, player);
    final target = player.lastKana;
    expect(KanaCatalog.rows[4], contains(target));
    expect(player.lastVolume, KanaCatalog.volumeFor(target));
    await tester.tap(option(offered.firstWhere((kana) => kana != target)));
    await tester.pump();
    expect(home.controller.state.kanaWrongAnswers, {target: 1});
    expect(home.coins, 50);
    expect(home.controller.state.kanaClearedLevels, {1});
    await tester.tap(find.text('もどる'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await home.controller.flush();
    expect(store.saves.last.kanaWrongAnswers, {target: 1});
    expect(store.saves.last.kanaAttempts, isEmpty);
    expect(store.saves.last.sessionCompletions['もじ'] ?? 0, 0);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  for (final level in [2, 3]) {
    testWidgets(
        'LV$level completes three unique questions with the original reward and unlock',
        (tester) async {
      final store = FakeAppStore(
          AppSaveData(coins: 40, kanaClearedLevels: {1, if (level == 3) 2}));
      final home = await showHome(tester, store);
      final reward = home.controller.rewardFor('もじ', level);
      home.openHiraganaGame(level);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final seen = <String>{};
      for (var round = 0; round < 3; round++) {
        await hear(tester, player);
        final target = player.lastKana;
        expect(seen.add(target), isTrue);
        await tester.tap(option(target));
        await tester.pump();
        await tester.tap(find.text(round == 2 ? 'できた！' : 'つぎへ'));
        await tester.pump();
      }
      expect(home.coins, 40 + reward);
      expect(home.controller.state.kanaClearedLevels, contains(level));
      expect(home.controller.state.kanaCorrectAnswers.keys.toSet(), seen);
      expect(home.controller.state.kanaWrongAnswers, isEmpty);
      expect(home.controller.state.kanaAttempts.values, everyElement(1));
      expect(home.controller.state.sessionCompletions['もじ'], 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  for (final mode in ['failure', 'hang']) {
    testWidgets(
        '$mode audio shows a fallback, can retry and never blocks leaving',
        (tester) async {
      player.mode = mode;
      final store =
          FakeAppStore(AppSaveData(coins: 40, kanaClearedLevels: {1}));
      final home = await showHome(tester, store);
      home.openHiraganaGame(2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await startAudio(tester);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('もじを みて つづける'), findsOneWidget);
      await tester.tap(find.text('もじを みて つづける'));
      await tester.pump();
      final target = player.lastKana;
      await tester.tap(option(target));
      await tester.pump();
      await tester.tap(find.text('つぎへ'));
      await tester.pump();
      expect(home.controller.state.kanaFirstTryCorrect[target] ?? 0, 0);
      expect(home.controller.state.kanaHintUses[target], 1);
      player.mode = 'success';
      await hear(tester, player);
      expect(find.text('もじを みて つづける'), findsNothing);
      expect(home.coins, 40);
      await tester.tap(find.text('もどる'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets(
      'disposing while playback is pending cancels the deadline and late callbacks',
      (tester) async {
    player.mode = 'hang';
    final home = await showHome(tester, FakeAppStore(AppSaveData()));
    home.openHiraganaGame(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await startAudio(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    player.pendingResume.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'level selection retains locks and exposes row practice in LV2 and LV3',
      (tester) async {
    final home = await showHome(
        tester, FakeAppStore(AppSaveData(kanaClearedLevels: {1, 2})));
    home.openLearning();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('🔤 もじを まなぼう'));
    await tester.tap(find.text('🔤 もじを まなぼう'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.textContaining('LV3  にている'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('もじ LV3　ぎょうを えらぼう'), findsOneWidget);
    expect(find.text('ぜんぶの もじ'), findsOneWidget);
    await tester.ensureVisible(find.text('な行'));
    await tester.tap(find.text('な行'));
    await tester.pump();
    final dialog =
        tester.widget<HiraganaGameDialog>(find.byType(HiraganaGameDialog));
    expect(dialog.rowIndex, 4);
    expect(dialog.level, 3);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      'parent report summarizes all letters and displays saved correct/wrong counts',
      (tester) async {
    final store = FakeAppStore(AppSaveData(
        kanaWrongAnswers: {'ぬ': 2},
        kanaCorrectAnswers: {'あ': 3},
        kanaFirstTryCorrect: {'あ': 3}));
    await showHome(tester, store);
    await tester.longPress(find.text('🔒 おとな'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(KanaProgressPanel), findsOneWidget);
    expect(find.text('よくできる 1 / 46文字 ・ 復習おすすめ 1文字'), findsOneWidget);
    await tester.ensureVisible(find.text('もじの練習状況'));
    await tester.tap(find.text('もじの練習状況'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ぬ 復習おすすめ\n正解 0 ・ 誤答 2'), findsOneWidget);
    expect(find.text('あ よくできる\n正解 3 ・ 誤答 0'), findsOneWidget);
    expect(store.saves, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
