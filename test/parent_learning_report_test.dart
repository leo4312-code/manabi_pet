import 'support/full_entitlements.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/model/app_state.dart';
import 'package:manabi_pet/core/model/learning_telemetry.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/legacy_save_codec.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/games/hiragana_game.dart';
import 'package:manabi_pet/services/learning_report.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app_store.dart';

void main() {
  const timeKey = '2026-12-03T01:00:00.000Z';
  final now = DateTime.parse(timeKey);

  test(
      'counts first attempts and retries from raw answers and ignores stale taps',
      () async {
    final store = FakeAppStore(AppSaveData());
    final controller =
        AppController(store, entitlements: fullEntitlements(), now: () => now);
    await controller.initialize();
    final session = controller.beginLearning('かたち', 1)!;
    controller.recordLearningAnswer(session, 1, false);
    controller.recordLearningAnswer(session, 1, false);
    controller.recordLearningAnswer(session, 1, true);
    controller.recordLearningAnswer(session, 1, false); // After resolution.
    controller.recordLearningAnswer(session, 2, true);
    controller.recordLearningAnswer(session, 1, true); // Earlier question.
    expect(controller.completeLearning(session)?.amount, 10);
    controller.closeSession(session);
    controller.recordLearningAnswer(session, 3, true);

    final cancelled = controller.beginLearning('かたち', 2)!;
    controller.recordLearningAnswer(cancelled, 1, false);
    controller.closeSession(cancelled);
    controller.closeSession(cancelled);
    final empty = controller.beginLearning('かず', 1)!;
    controller.closeSession(empty);
    await controller.flush();

    final report = controller.state.learningTelemetry;
    final totals = report.levels[('かたち', 1)]!;
    expect(totals,
        (attempts: 1, answers: 4, correct: 2, questions: 2, firstCorrect: 1));
    expect(LearningReport.rates(totals), (all: .5, first: .5, retry: 1 / 2));
    expect(LearningReport.rates(emptyTotals),
        (all: null, first: null, retry: null));
    expect(report.levels[('かたち', 2)]?.answers, 1);
    expect(report.recent.map((entry) => entry.completed), [false, true]);
    expect(controller.state.coins, 30);
    expect(controller.state.shapeClearedLevels, {1});
    expect(store.saves, hasLength(2));
    controller.dispose();
  });

  test('Preferences round-trip keeps aggregates and only the latest 20 visits',
      () async {
    SharedPreferences.setMockInitialValues(
        {SaveKeys.hasRug: true, SaveKeys.coins: 40});
    final store = SharedPreferencesAppStore();
    final controller =
        AppController(store, entitlements: fullEntitlements(), now: () => now);
    await controller.initialize();
    for (var i = 0; i < 23; i++) {
      final session = controller.beginLearning('かず', 1)!;
      controller.recordLearningAnswer(session, 1, true);
      controller.closeSession(session);
    }
    await controller.flush();
    final restored = await store.load();
    expect(restored.learningTelemetry.levels[('かず', 1)]?.answers, 23);
    expect(restored.learningTelemetry.recent, hasLength(20));
    expect(restored.learningTelemetry.recent.first.at, now);
    expect(restored.coins, 40);
    expect(restored.hasRug, isTrue);
    controller.dispose();
  });

  test('legacy dates and clears are useful without inferring rate denominators',
      () {
    const codec = LegacySaveCodec();
    final raw = <String, Object?>{
      SaveKeys.clearedLevels: ['1'],
      SaveKeys.lastClear('counting', 1): timeKey,
      SaveKeys.completions('counting'): 12,
      SaveKeys.mistakes('counting'): 4,
      SaveKeys.kanaClearedLevels: ['1'],
      SaveKeys.kanaClearedRows: ['0'],
      SaveKeys.lastClear('kana', 1): timeKey,
      SaveKeys.rowLastClear(0): timeKey,
    };
    final data = AppState.fromSaveData(codec.decode(raw));
    expect(data.learningTelemetry.isEmpty, isTrue);
    expect(codec.encode(data).containsKey(SaveKeys.learningTelemetry), isFalse);
    expect(data.clearedLevels, {1});
    expect(data.sessionCompletions['かず'], 12);
    expect(LearningReport.topicTotals(data, 'かず'), emptyTotals);
    expect(LearningReport.recent(data), hasLength(2));
    expect(LearningReport.recent(data).where((visit) => visit.row == 0),
        hasLength(1));
    raw[SaveKeys.learningTelemetry] =
        '{"levels":[["counting",1,1,1,2,1,1]],"recent":[]}';
    expect(codec.decode(raw).learningTelemetry.isEmpty, isTrue);
  });

  test(
      'recommendations require evidence and kana review uses existing letter data',
      () {
    final data = AppState(
      learningTelemetry: LearningTelemetry({
        ('かず', 1): (
          attempts: 5,
          answers: 6,
          correct: 5,
          questions: 5,
          firstCorrect: 4
        ),
        ('かたち', 2): (
          attempts: 2,
          answers: 8,
          correct: 5,
          questions: 6,
          firstCorrect: 3
        ),
        ('もじ', 1): (
          attempts: 1,
          answers: 1,
          correct: 1,
          questions: 1,
          firstCorrect: 1
        ),
      }, []),
      kanaAttempts: {'あ': 3, 'い': 2, '未': 1},
      kanaFirstTryCorrect: {'あ': 3, 'い': 1},
      kanaHintUses: {'い': 1},
    );
    expect(LearningReport.suggestions(data).strengths, ['かず']);
    expect(LearningReport.suggestions(data).review, ['かたち']);
    final kana = HiraganaQuestionFactory.rows.expand((row) => row);
    expect(kana.toSet(), hasLength(46));
    final summary = LearningReport.kanaSummary(data, kana);
    expect(summary.practiced, 2);
    expect(summary.review, ['い']);
  });

  for (final size in [const Size(360, 640), const Size(1024, 768)]) {
    testWidgets('parent report is scrollable with no records at ${size.width}',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = FakeAppStore(AppSaveData());
      await tester.pumpWidget(
          ManabiPetApp(entitlements: fullEntitlements(), store: store));
      await tester.pump();
      await tester.longPress(find.text('🔒 おとな'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final dialog = find.byType(AlertDialog);
      expect(find.text('保護者向け まなびレポート'), findsOneWidget);
      expect(find.text('挑戦数・正答率：記録なし'), findsNWidgets(15));
      final empty = find.text('学習の記録はまだありません。');
      await tester.ensureVisible(empty);
      await tester.pump();
      expect(empty.hitTestable(), findsOneWidget);
      expect(
          find.descendant(
              of: dialog, matching: find.byType(LinearProgressIndicator)),
          findsNWidgets(6));
      await tester.tap(find.text('とじる'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(store.saves, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
