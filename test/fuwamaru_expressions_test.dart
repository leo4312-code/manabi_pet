import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/fuwamaru_expressions.dart';

void main() {
  test('tap reactions are varied and wrap around', () {
    expect(FuwamaruExpressions.forTap(1), 'happy');
    expect(FuwamaruExpressions.forTap(2), 'shy');
    expect(FuwamaruExpressions.forTap(3), 'surprised');
    expect(FuwamaruExpressions.forTap(4), 'happy');
  });

  test('supported moods include thinking and all existing reactions', () {
    for (final mood in [
      'normal',
      'happy',
      'shy',
      'surprised',
      'thinking',
      'eating',
      'sleepy',
      'sleeping',
    ]) {
      expect(FuwamaruExpressions.isKnownMood(mood), isTrue);
    }
    expect(FuwamaruExpressions.isKnownMood('unknown'), isFalse);
  });
}
