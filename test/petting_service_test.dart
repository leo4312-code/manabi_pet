import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/fuwamaru_expressions.dart';
import 'package:manabi_pet/features/care/petting/petting_service.dart';

void main() {
  test('small movements accumulate into one reaction per stroke', () {
    final gesture = PettingGesture()..begin(enabled: true);
    expect(gesture.move(12, now: Duration.zero, enabled: true), isFalse);
    expect(gesture.move(23, now: Duration.zero, enabled: true), isFalse);
    expect(gesture.move(1, now: Duration.zero, enabled: true), isTrue);
    expect(gesture.move(100, now: const Duration(seconds: 5), enabled: true),
        isFalse);
  });

  test('rapid repeated strokes are consumed until cooldown has elapsed', () {
    final gesture = PettingGesture()..begin(enabled: true);
    expect(gesture.move(40, now: Duration.zero, enabled: true), isTrue);
    gesture.begin(enabled: true);
    expect(
        gesture.move(40,
            now: const Duration(milliseconds: 1499), enabled: true),
        isFalse);
    expect(
        gesture.move(40, now: PettingGesture.cooldown, enabled: true), isFalse);
    gesture.begin(enabled: true);
    expect(
        gesture.move(40, now: PettingGesture.cooldown, enabled: true), isTrue);
    expect(PettingReaction.duration, lessThan(PettingGesture.cooldown));
  });

  test('care blocks strokes and cancels strokes already in progress', () {
    final gesture = PettingGesture()..begin(enabled: false);
    expect(gesture.move(40, now: Duration.zero, enabled: true), isFalse);
    gesture.begin(enabled: true);
    expect(gesture.move(20, now: Duration.zero, enabled: true), isFalse);
    expect(gesture.move(20, now: Duration.zero, enabled: false), isFalse);
    expect(gesture.move(40, now: Duration.zero, enabled: true), isFalse);
    gesture.begin(enabled: true);
    expect(gesture.move(40, now: Duration.zero, enabled: true), isTrue);
  });

  test('ending a stroke discards its accumulated distance', () {
    final gesture = PettingGesture()..begin(enabled: true);
    gesture.move(30, now: Duration.zero, enabled: true);
    gesture.end();
    gesture.begin(enabled: true);
    expect(gesture.move(10, now: Duration.zero, enabled: true), isFalse);
  });

  test('random lines use existing moods and never repeat immediately', () {
    final reactions = PettingReactions(Random(42));
    final seen = <String>{};
    String? previous;
    for (var i = 0; i < 100; i++) {
      final reaction = reactions.next();
      expect(reaction.message, isNot(previous));
      expect(FuwamaruExpressions.isKnownMood(reaction.mood), isTrue);
      expect(['happy', 'shy'], contains(reaction.mood));
      seen.add(reaction.message);
      previous = reaction.message;
    }
    expect(seen.length, 5);
  });
}
