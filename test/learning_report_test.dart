import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/learning_report.dart';

void main() {
  test('five learning topics have unique persistence identifiers', () {
    final keys = LearningReport.topics.map(LearningReport.key).toSet();
    expect(keys.length, 5);
  });
  test('total cleared levels is based on actual stored counts', () {
    expect(LearningReport.totalCleared([3, 2, 0, 1]), 6);
  });
  test('unknown learning topic is rejected', () {
    expect(() => LearningReport.key('unknown'), throwsArgumentError);
  });
}
