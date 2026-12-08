import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/games/learning_choice_game.dart';
import 'package:material_ui/material_ui.dart';

class _FixedCountingFactory extends LearningQuestionFactory {
  @override
  LearningQuestion create(LearningTopic topic, int level) {
    assert(topic == LearningTopic.counting && level == 2);
    return const LearningQuestion(
      'いくつ あるかな？',
      '🍎 🍎 🍎 🍎 🍎 🍎 🍎 🍎 🍎 🍎',
      '10',
      ['9', '10', '8'],
      'ひとつずつ かぞえよう！',
    );
  }
}

void main() {
  test('all pattern hints name the repeated unit without revealing the answer',
      () {
    for (var level = 1; level <= 3; level++) {
      for (final question
          in LearningQuestionFactory.auditPool(LearningTopic.pattern, level)) {
        final length = question.example!.split(' ').length;
        expect(length, inInclusiveRange(2, 4));
        expect(question.hint, contains('$lengthこの おはな'),
            reason: 'pattern LV$level: ${question.visual}');
        expect(question.hint, isNot(contains('せいかいは ${question.correct}')));
      }
    }
  });

  testWidgets('ten counting objects are shown in two rows of five',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LearningChoiceGameDialog(
          topic: LearningTopic.counting,
          level: 2,
          reward: 10,
          onCompleted: () {},
          factory: _FixedCountingFactory(),
        ),
      ),
    ));
    await tester.pump();
    final fivePerRow = find.byKey(const Key('counting-five-per-row'));
    expect(fivePerRow, findsOneWidget);
    expect(
        find.descendant(of: fivePerRow, matching: find.byType(Row)),
        findsNWidgets(2));
    expect(
        find.descendant(of: fivePerRow, matching: find.text('🍎')),
        findsNWidgets(10));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
