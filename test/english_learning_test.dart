import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/legacy_save_codec.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/features/learning/english/english_questions.dart';
import 'package:manabi_pet/games/learning_choice_game.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';
import 'support/full_entitlements.dart';
import 'support/kana_player_mock.dart';

void main() {
  setUpAll(() async {
    final bootstrap = KanaPlayerMock()..install();
    await AudioPlayer.global.ensureInitialized();
    bootstrap.uninstall();
  });
  testWidgets('catalog contains 26 letters and 40 distinct English words',
      (tester) async {
    await tester.runAsync(() async {
      final catalog = await EnglishQuestions.load(rootBundle);
      expect(catalog.clips, hasLength(66));
      expect(catalog.clips.map((entry) => entry.id).toSet(), hasLength(66));
      final letters = catalog.clips.where((entry) => entry.level == 1);
      expect(letters.map((entry) => entry.text).join(),
          'ABCDEFGHIJKLMNOPQRSTUVWXYZ');
      for (final (level, count) in [(1, 26), (2, 20), (3, 20)]) {
        final seen = <String>{};
        final pool = catalog.clips.where((entry) => entry.level == level);
        for (var i = 0; i < count; i++) {
          final question = catalog.next(level);
          expect(seen.add(question.visual), isTrue);
          expect(question.options.toSet(), hasLength(3));
          expect(question.options.where((label) => label == question.correct),
              hasLength(1));
          final clip = pool.singleWhere((clip) => clip.text == question.visual);
          expect(question.correct, clip.label);
          expect(question.audioAsset, clip.asset);
          final wav = await rootBundle.load('assets/${clip.asset}');
          expect(wav.getUint32(0), 0x52494646);
          expect(wav.getUint32(8), 0x57415645);
          if (level == 1) {
            expect(question.choiceIllustrations, isEmpty);
          } else {
            expect(question.choiceIllustrations.keys,
                unorderedEquals(question.options));
            for (final choice in question.options) {
              final illustration =
                  pool.singleWhere((clip) => clip.label == choice);
              expect(question.choiceIllustrations[choice],
                  illustration.illustration);
              final png = await rootBundle.load(illustration.illustration);
              expect(png.getUint32(0), 0x89504e47);
            }
          }
        }
      }
    });
  });

  test('English levels have isolated progression, rewards and legacy defaults',
      () async {
    const codec = LegacySaveCodec();
    final legacy = codec.decode({
      SaveKeys.clearedLevels: ['1']
    });
    expect(legacy.englishClearedLevels, isEmpty);
    final store = FakeAppStore(legacy);
    final controller = AppController(store, entitlements: fullEntitlements());
    await controller.initialize();
    expect(controller.beginLearning('えいご', 2), isNull);
    final one = controller.beginLearning('えいご', 1)!;
    controller.recordLearningAnswer(one, 1, true);
    expect(controller.completeLearning(one)?.amount, 10);
    expect(controller.completeLearning(one), isNull);
    expect(controller.beginLearning('えいご', 2), isNotNull);
    expect(controller.beginLearning('えいご', 3), isNull);
    await controller.flush();
    final restored = codec.decode(codec.encode(store.data));
    expect(restored.englishClearedLevels, {1});
    expect(restored.englishLastCleared.keys, [1]);
    expect(restored.clearedLevels, {1});
    expect(restored.coins, 30);
    expect(restored.learningTelemetry.levels[('えいご', 1)]?.correct, 1);
    final free = AppController(FakeAppStore(restored));
    await free.initialize();
    expect(free.beginLearning('えいご', 2), isNull);
    free.dispose();
    controller.dispose();
  });

  testWidgets('free LV1 can be played and rewarded by choosing letters',
      (tester) async {
    final mock = KanaPlayerMock()..install();
    addTearDown(mock.uninstall);
    final store =
        FakeAppStore(AppSaveData(audio: (music: false, effects: false)));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.openLearning();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final english = find.text('🔠 えいごを まなぼう');
    await tester.ensureVisible(english);
    await tester.tap(english);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('LV1  アルファベット'));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final game = find.byType(LearningChoiceGameDialog);
    expect(game, findsOneWidget);
    for (var i = 0; i < 3; i++) {
      final letters = tester
          .widgetList<Text>(
            find.descendant(of: game, matching: find.byType(Text)),
          )
          .where((text) => RegExp(r'^[A-Z]$').hasMatch(text.data ?? ''))
          .toList();
      final answer = letters.first.data!;
      final option = find.descendant(
          of: game, matching: find.widgetWithText(InkWell, answer));
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pump();
      final next = find.text(i == 2 ? 'できた！' : 'つぎへ');
      expect(
          tester
              .widget<FilledButton>(find
                  .ancestor(of: next, matching: find.byType(FilledButton))
                  .first)
              .onPressed,
          isNotNull);
      await tester.tap(next);
      await tester.pump();
    }
    expect(home.controller.state.englishClearedLevels, {1});
    expect(home.controller.state.coins, 30);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
      'word choices use illustrations, and can retry after a wrong answer',
      (tester) async {
    final mock = KanaPlayerMock()..install();
    addTearDown(mock.uninstall);
    final store = FakeAppStore(AppSaveData(
      englishClearedLevels: {1},
      audio: (music: false, effects: false),
    ));
    await tester.pumpWidget(ManabiPetApp(
      store: store,
      entitlements: fullEntitlements(),
    ));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    home.openEnglishGame(2);
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 400));
    final catalog =
        await tester.runAsync(() => EnglishQuestions.load(rootBundle));
    final game = find.byType(LearningChoiceGameDialog);
    final images = find.descendant(of: game, matching: find.byType(Image));
    expect(images, findsNWidgets(3));
    final target = catalog!.clips.where((clip) => clip.level == 2).singleWhere(
          (clip) => find
              .descendant(of: game, matching: find.text(clip.text))
              .evaluate()
              .isNotEmpty,
        );
    final play = find.text('えいごを きく');
    await tester.ensureVisible(play);
    await tester.tap(play);
    await tester.pump();
    MethodCall? source;
    for (var i = 0; i < 20 && source == null; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump();
      source = mock.calls
          .where((call) =>
              call.method == 'setSourceUrl' &&
              (call.arguments as Map)['url']
                  .toString()
                  .endsWith('/${target.id}.wav'))
          .firstOrNull;
    }
    expect(source, isNotNull, reason: target.asset);
    final playerId = (source!.arguments as Map)['playerId'] as String;
    mock.emit(playerId, 'audio.onComplete');
    await tester.pump();

    final correct = find.descendant(
        of: game, matching: find.image(AssetImage(target.illustration)));
    final wrongWidget = tester.widgetList<Image>(images).firstWhere((image) =>
        (image.image as AssetImage).assetName != target.illustration);
    final wrong = find.image(wrongWidget.image);
    await tester.ensureVisible(wrong);
    await tester.tap(wrong);
    await tester.pump();
    expect(find.text('もういちど おとを きいて、えを よく みよう！'), findsOneWidget);
    expect(find.text('さがすのは ${target.label} だよ'), findsNothing);
    await tester.ensureVisible(correct);
    await tester.tap(correct);
    await tester.pump();
    final next = find.text('つぎへ');
    expect(
        tester
            .widget<FilledButton>(find
                .ancestor(of: next, matching: find.byType(FilledButton))
                .first)
            .onPressed,
        isNotNull);
    await tester.tap(next);
    await tester.pump();
    expect(find.descendant(of: game, matching: find.text(target.text)),
        findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
