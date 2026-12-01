import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/question_rotation.dart';

void main() {
  test('avoids repeated signatures when the pool is sufficient', () {
    final rotation = QuestionRotation();
    var index = 0;
    final results = List.generate(
        3,
        (_) => rotation.next(
              () => index++ % 3,
              (n) => '$n',
            ));
    expect(results, [0, 1, 2]);
    expect(rotation.uniqueCount, 3);
  });

  test('falls back when there is no unseen question', () {
    final rotation = QuestionRotation(maxAttempts: 2);
    expect(rotation.next(() => 1, (n) => '$n'), 1);
    expect(rotation.next(() => 1, (n) => '$n'), 1);
    expect(rotation.uniqueCount, 1);
  });
}
