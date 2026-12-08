import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/learning_goals.dart';
import 'package:manabi_pet/services/learning_report.dart';

void main() {
  test('all six topics have explanatory goals for each level', () {
    expect(LearningGoals.topics.keys.toSet(), LearningReport.topics.toSet());
    expect(LearningGoals.levels.keys.toSet(), LearningReport.topics.toSet());
    for (final topic in LearningReport.topics) {
      expect(LearningGoals.topic(topic), isNotEmpty);
      expect(LearningGoals.levels[topic], hasLength(3));
      for (var level = 1; level <= 3; level++) {
        expect(LearningGoals.level(topic, level), isNotEmpty);
      }
    }
  });

  test('level goals reflect learning content without claiming attainment', () {
    expect(LearningGoals.level('かず', 1), contains('1〜5'));
    expect(LearningGoals.level('かず', 3), contains('増減'));
    expect(LearningGoals.level('えいご', 1), contains('26'));
    expect(LearningGoals.level('えいご', 3), contains('20'));
    expect(LearningGoals.level('もじ', 1), contains('46'));
    for (final entry in LearningGoals.topics.values) {
      expect(entry, isNot(contains('習得した')));
      expect(entry, isNot(contains('合格')));
    }
  });

  test('unknown topic and levels are rejected', () {
    expect(() => LearningGoals.topic('未登録'), throwsArgumentError);
    expect(() => LearningGoals.level('未登録', 1), throwsArgumentError);
    expect(() => LearningGoals.level('かず', 0), throwsRangeError);
    expect(() => LearningGoals.level('かず', 4), throwsRangeError);
  });
}
