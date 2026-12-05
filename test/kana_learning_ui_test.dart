import 'package:flutter/services.dart' show MethodCall;
import 'support/full_entitlements.dart';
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

Future<HomeScreenState> showHome(WidgetTester tester, FakeAppStore store,
    {bool fullAccess = true}) async {
  store.data = AppState.fromSaveData(store.data)
      .copyWith(audio: (music: false, effects: false));
  await tester.pumpWidget(ManabiPetApp(
      store: store, entitlements: fullAccess ? fullEntitlements() : null));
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
      'free edition remains limited to the first row despite saved clears',
      (tester) async {
    final store = FakeAppStore(AppSaveData(
      kanaClearedLevels: {1, 2},
      kanaClearedRows: {0, 1},
      kanaCorrectAnswers: {'か': 4},
    ));
    final home = await showHome(tester, store, fullAccess: false);
    home.openHiraganaGame(1, rowIndex: 1);
    home.openHiraganaGame(2, rowIndex: 0);
    home.openHiraganaGame(3);
    await tester.pump();
    expect(find.byType(HiraganaGameDialog), findsNothing);
    expect(store.saves, isEmpty);

    home.openHiraganaGame(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(options(tester).toSet(), KanaCatalog.rows.first.toSet());
    await hear(tester, player);
    expect(KanaCatalog.rows.first, contains(player.lastKana));
    await tester.tap(option(player.lastKana));
    await tester.pump();
    expect(store.saves, hasLength(1));
    expect(store.saves.last.kanaCorrectAnswers, {'か': 4, player.lastKana: 1});
    await tester.tap(find.text('もどる'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(home.controller.state.kanaClearedLevels, {1, 2});
    expect(home.controller.state.kanaClearedRows, {0, 1});
    expect(home.coins, 20);
    expect(
        home.controller.state.learningTelemetry.levels[('もじ', 1)]?.answers, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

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
    expect(store.saves.last.learningTelemetry.levels[('もじ', 2)]?.answers, 1);
    expect(store.saves.last.learningTelemetry.recent.single.completed, isFalse);
    expect(store.saves,
        hasLength(2)); // Selection, then cancelled session summary.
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
      final telemetry = home.controller.state.learningTelemetry;
      expect(telemetry.levels[('もじ', level)],
          (attempts: 1, answers: 3, correct: 3, questions: 3, firstCorrect: 3));
      expect(telemetry.recent.single.completed, isTrue);
      expect(home.controller.state.kanaClearedRows, isEmpty);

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
    final id = (player.lastVoiceSource.arguments as Map)['playerId'];
    await tester.tap(find.text('もどる'));
    await tester.pump();
    expect(
        player.calls,
        contains(
          predicate<MethodCall>((call) =>
              call.method == 'stop' &&
              (call.arguments as Map)['playerId'] == id),
        ));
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

  test('each LV1–LV3 row uses its own targets and bundled audio files', () {
    final factory = HiraganaQuestionFactory();
    final files = KanaCatalog.audioFiles;
    expect(files.values.toSet(), hasLength(46));
    const stemsByRow = [
      'a i u e o',
      'ka ki ku ke ko',
      'sa shi su se so',
      'ta chi tsu te to',
      'na ni nu ne no',
      'ha hi fu he ho',
      'ma mi mu me mo',
      'ya yu yo',
      'ra ri ru re ro',
      'wa wo n',
    ];
    for (final level in [1, 2, 3]) {
      for (var row = 0; row < KanaCatalog.rows.length; row++) {
        final letters = KanaCatalog.rows[row];
        final stems = stemsByRow[row].split(' ');
        for (var index = 0; index < letters.length; index++) {
          final letter = letters[index];
          final question = factory.forKana(level, letter, optionsPool: letters);
          expect(question.audioKana, letter);
          expect(files[question.audioKana], '${stems[index]}.wav');
        }
        for (var sample = 0; sample < 20; sample++) {
          for (final question in factory.createRowSession(row, level: level)) {
            expect(letters, contains(question.correct));
            expect(question.audioKana, question.correct);
          }
        }
      }
    }
  });

  testWidgets('LV2 ka row stays selected across two audio requests',
      (tester) async {
    final home = await showHome(
        tester, FakeAppStore(AppSaveData(kanaClearedLevels: {1})));
    home.openLearning();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('🔤 もじを まなぼう'));
    await tester.tap(find.text('🔤 もじを まなぼう'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.textContaining('LV2  おとを きいて'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('か行'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
        tester
            .widget<HiraganaGameDialog>(find.byType(HiraganaGameDialog))
            .rowIndex,
        1);

    await startAudio(tester);
    final first = player.lastKana;
    final firstPlayer = (player.lastVoiceSource.arguments as Map)['playerId'];
    expect(KanaCatalog.rows[1], contains(first));
    // Advance without a completion event from the first clip.
    await tester.tap(option(first));
    await tester.pump();
    await tester.tap(find.text('つぎへ'));
    await tester.pump();
    await startAudio(tester);
    final second = player.lastKana;
    final secondPlayer = (player.lastVoiceSource.arguments as Map)['playerId'];
    expect(KanaCatalog.rows[1], contains(second));
    expect(second, isNot(first));
    expect(secondPlayer, isNot(firstPlayer));
    player.emit(firstPlayer as String, 'audio.onComplete');
    await tester.pump();
    await tester.tap(option(second));
    await tester.pump();
    expect(home.controller.state.kanaCorrectAnswers, {first: 1, second: 1});
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'parent report summarizes all letters and displays saved correct/wrong counts',
      (tester) async {
    final store = FakeAppStore(AppSaveData(
        kanaWrongAnswers: {'ぬ': 2},
        kanaCorrectAnswers: {'あ': 3},
        kanaAttempts: {'い': 1},
        kanaFirstTryCorrect: {'あ': 3, 'い': 1}));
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
    expect(find.text('い 練習中\n正解・誤答の記録なし'), findsOneWidget);
    expect(store.saves, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
