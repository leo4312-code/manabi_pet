import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/fuwamaru_expressions.dart';
import 'package:manabi_pet/features/care/napping/nap_session.dart';

void main() {
  test('nap transitions from sleepy through tuck-in and sleep to awake', () {
    final nap = NapSession(NapWakeReactions(Random(10)));
    expect(nap.phase, NapPhase.sleepy);
    expect(nap.mood, 'sleepy');
    expect(nap.fallAsleep(), isFalse);
    expect(nap.tuckIn(), isTrue);
    expect(nap.phase, NapPhase.tuckedIn);
    expect(nap.wake(), isFalse);
    expect(nap.tuckIn(), isFalse);
    expect(nap.fallAsleep(), isTrue);
    expect(nap.phase, NapPhase.sleeping);
    expect(nap.mood, 'sleeping');
    expect(nap.wake(), isTrue);
    expect(nap.phase, NapPhase.awake);
    expect(nap.mood, 'happy');
    expect(NapWakeReactions.messages, contains(nap.wakeMessage));
  });

  test('waking before sleep cannot complete a nap', () {
    final nap = NapSession();
    expect(nap.wake(), isFalse);
    expect(nap.claimCompletion(), isFalse);
    expect(nap.wakeMessage, isNull);
    expect(nap.phase, NapPhase.sleepy);
  });

  test('repeated transitions cannot restart or skip a nap', () {
    final nap = NapSession()
      ..tuckIn()
      ..fallAsleep();
    expect(nap.fallAsleep(), isFalse);
    expect(nap.claimCompletion(), isFalse);
    nap.wake();
    final firstMessage = nap.wakeMessage;
    expect(nap.wake(), isFalse);
    expect(nap.fallAsleep(), isFalse);
    expect(nap.wakeMessage, firstMessage);
  });

  test('completion is awarded only once after waking', () {
    final nap = NapSession();
    expect(nap.claimCompletion(), isFalse);
    nap.tuckIn();
    nap.fallAsleep();
    expect(nap.claimCompletion(), isFalse);
    nap.wake();
    expect(nap.claimCompletion(), isTrue);
    expect(nap.claimCompletion(), isFalse);
  });

  test('new sessions are fresh and consecutive wake messages differ', () {
    final reactions = NapWakeReactions(Random(12));
    final first = NapSession(reactions)
      ..tuckIn()
      ..fallAsleep();
    first.wake();
    first.claimCompletion();
    final second = NapSession(reactions);
    expect(second.phase, NapPhase.sleepy);
    expect(second.wakeMessage, isNull);
    second.tuckIn();
    second.fallAsleep();
    second.wake();
    expect(second.wakeMessage, isNot(first.wakeMessage));
    expect(second.claimCompletion(), isTrue);
  });

  test('random wake messages vary without immediate repeats', () {
    final reactions = NapWakeReactions(Random(45));
    final seen = <String>{};
    String? previous;
    for (var i = 0; i < 100; i++) {
      final message = reactions.next();
      expect(NapWakeReactions.messages, contains(message));
      expect(message, isNot(previous));
      seen.add(message);
      previous = message;
    }
    expect(seen.length, 4);
  });

  test('all phase moods are recognized by the shared expression rules', () {
    final nap = NapSession();
    expect(FuwamaruExpressions.isKnownMood(nap.mood), isTrue);
    nap.tuckIn();
    nap.fallAsleep();
    expect(FuwamaruExpressions.isKnownMood(nap.mood), isTrue);
    nap.wake();
    expect(FuwamaruExpressions.isKnownMood(nap.mood), isTrue);
  });
}
