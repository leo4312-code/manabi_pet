import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/games/learning_choice_game.dart';
import 'package:manabi_pet/games/shape_questions.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';

void main() {
  const counts = {
    LearningTopic.counting: [15, 90, 30],
    LearningTopic.sorting: [18, 18, 18],
    LearningTopic.pattern: [24, 48, 32],
  };

  for (final topic in counts.keys) {
    for (var level = 1; level <= 3; level++) {
      test('${topic.name} LV$level has a unique shuffled pool', () {
        final factory = LearningQuestionFactory(Random(2026));
        final size = counts[topic]![level - 1];
        String signature(LearningQuestion q) =>
            '${q.prompt}|${q.example}|${q.visual}|${q.correct}';
        final positions = <int>{};
        final pool = List.generate(size, (_) {
          final q = factory.create(topic, level);
          expect(q.options.toSet(), hasLength(3));
          expect(q.options.where((value) => value == q.correct), hasLength(1));
          positions.add(q.options.indexOf(q.correct));
          return q;
        });
        expect(pool.map(signature).toSet(), hasLength(size));
        expect(positions, {0, 1, 2});
        var previous = signature(pool.last);
        for (var i = 0; i < size * 2; i++) {
          final next = signature(factory.create(topic, level));
          expect(next, isNot(previous));
          previous = next;
        }
        if (topic == LearningTopic.counting) {
          for (final q in pool) {
            final options = q.options.map(int.parse);
            final answer = int.parse(q.correct);
            if (q.prompt == 'いくつ あるかな？') {
              expect(q.visual.split(' '), hasLength(answer));
              expect(answer, inInclusiveRange(1, level == 1 ? 5 : 10));
            } else if (level == 2) {
              expect(options.every((n) => n >= 1 && n <= 10), isTrue);
              expect(
                  answer,
                  q.prompt.contains('おおきい')
                      ? options.reduce(max)
                      : options.reduce(min));
            } else {
              final addition = q.visual.contains('　＋　');
              final parts = q.visual.split(addition ? '　＋　' : '　−　');
              expect(parts, hasLength(2));
              int apples(String value) {
                final tokens = value.split(' ');
                expect(tokens.every((token) => token == '🍎'), isTrue);
                return tokens.length;
              }
              final left = apples(parts[0]);
              final right = apples(parts[1]);
              expect(left, inInclusiveRange(1, 5));
              expect(right, greaterThan(0));
              expect(answer, addition ? left + right : left - right);
              expect(answer, inInclusiveRange(0, 8));
              expect(q.hint, isNot(contains('$answerこ')));
            }
          }
        } else if (topic == LearningTopic.pattern) {
          for (final q in pool) {
            final shown = q.visual.split(RegExp(r' +'))..removeLast();
            final example = q.example!.split(' ');
            expect(
                shown.length,
                switch (level) {
                  1 => inInclusiveRange(2, 3),
                  2 => inInclusiveRange(4, 5),
                  _ => inInclusiveRange(5, 7),
                });
            expect(
                shown,
                List.generate(
                    shown.length, (i) => example[i % example.length]));
            expect(q.correct, example[shown.length % example.length]);
          }
        }
      });
    }
  }

  test(
      'shapes progress from single shapes to size, direction and ordered pairs',
      () {
    final factory = ShapeQuestionFactory(Random(19));
    for (final (level, count) in [(1, 18), (2, 19), (3, 18)]) {
      final answers = <(String, ShapeChoice)>{};
      final positions = <int>{};
      final seenSizes = <ShapeSize>{};
      final seenTurns = <int>{};
      (String, ShapeChoice)? previous;
      for (var i = 0; i <= count; i++) {
        final q = factory.create(level);
        expect(q.choices.toSet(), hasLength(3));
        expect(q.choices.where((choice) => choice == q.answer), hasLength(1));
        expect(q.choices[q.correct], q.answer);
        final signature = (q.prompt, q.answer);
        expect(signature, isNot(previous));
        previous = signature;
        if (i < count) answers.add(signature);
        positions.add(q.correct);
        if (q.prompt.contains('むく')) seenTurns.add(q.answer.turns);
        seenSizes.add(q.answer.size);
        expect(
            q.choices
                .every((choice) => (choice.second != null) == (level == 3)),
            isTrue);
        if (level == 1) {
          expect(q.choices.map((choice) => choice.shape).toSet(), hasLength(3));
        }
      }
      expect(answers, hasLength(count));
      expect(positions, {0, 1, 2});
      if (level == 2) {
        expect(seenTurns, {0, 1, 2, 3});
        expect(seenSizes, ShapeSize.values.toSet());
      }
    }
  });

  test('sorting has one category, odd-one-out, or two-attribute answer', () {
    final factory = LearningQuestionFactory(Random(12));
    const categories = [
      ['🍎', '🍌', '🍇'],
      ['🐶', '🐱', '🐰'],
      ['🚗', '🚃', '🚲'],
      ['✏️', '🖍️', '🖌️'],
      ['🥄', '🥢', '🍴'],
    ];
    for (var level = 1; level <= 3; level++) {
      for (var i = 0; i < 18; i++) {
        final q = factory.create(LearningTopic.sorting, level);
        if (q.prompt.contains('ペア')) {
          final parts = q.visual.split(' ＋ ');
          expect(
              q.options.where((option) =>
                  option.startsWith(parts.first) &&
                  option.endsWith(parts.last)),
              [q.correct]);
        } else if (q.prompt.startsWith('おなじ いろ') ||
            q.prompt.startsWith('おなじ かたち')) {
          expect(level, 2);
          expect(q.options.where((option) => option == q.visual), [q.correct]);
        } else {
          final group =
              categories.singleWhere((group) => group.contains(q.visual));
          final odd = q.prompt.contains('なかまじゃない');
          expect(odd, level == 3);
          expect(q.options.where((option) => group.contains(option) != odd),
              [q.correct]);
        }
      }
    }
  });

  testWidgets('counting allows retry and keeps the first and repeat rewards',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store =
        FakeAppStore(AppSaveData(friendship: 9, shapeClearedLevels: {1}));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));

    for (var attempt = 0; attempt < 2; attempt++) {
      home.openCountingGame(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final dialog = find.byType(LearningChoiceGameDialog);
      Finder inside(Finder matching) =>
          find.descendant(of: dialog, matching: matching);
      final text = tester.widgetList<Text>(inside(find.byType(Text)));
      final visual = text
          .map((widget) => widget.data)
          .whereType<String>()
          .singleWhere((value) =>
              RegExp(r'^(?:🍎|⭐|🌸)(?: (?:🍎|⭐|🌸))*$').hasMatch(value));
      final answer = '${visual.split(' ').length}';
      final wrong = text
          .map((widget) => widget.data)
          .whereType<String>()
          .firstWhere(
              (value) => RegExp(r'^\d$').hasMatch(value) && value != answer);
      final done = inside(find.widgetWithText(FilledButton, 'できた！'));
      if (attempt == 0) {
        await tester.tap(inside(find.text(wrong)));
        await tester.pump();
        expect(inside(find.textContaining('ゆびで')), findsOneWidget);
        expect(tester.widget<FilledButton>(done).onPressed, isNull);
        expect(store.saves, isEmpty);
      }
      await tester.tap(inside(find.text(answer)));
      await tester.pump();
      await tester.tap(done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(store.saves, hasLength(attempt + 1));
      final data = store.saves.last;
      expect(data.coins, attempt == 0 ? 30 : 33);
      expect(data.friendship, 9);
      expect(data.clearedLevels, {1});
      expect(data.shapeClearedLevels, {1});
      expect(data.v11Mistakes['かず'], 1);
      final totals = data.learningTelemetry.levels[('かず', 1)]!;
      expect(totals.attempts, attempt + 1);
      expect(totals.answers, attempt + 2);
      expect(totals.firstCorrect, attempt);
      expect(totals.correct, attempt + 1);
      await tester.tap(find.text('おへやへ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
