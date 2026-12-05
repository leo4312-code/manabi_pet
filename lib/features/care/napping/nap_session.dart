import 'dart:math';

enum NapPhase { sleepy, tuckedIn, sleeping, awake }

/// Random wake-up lines, avoiding the same line on consecutive naps.
class NapWakeReactions {
  NapWakeReactions([Random? random]) : _random = random ?? Random();
  final Random _random;
  int? _previous;
  static const messages = [
    'ふわぁ！ ぐっすり ねむれたよ！',
    'おはよう！ また いっしょに あそぼう！',
    'すっきり！ おこしてくれて ありがとう！',
    'いい ゆめを みたよ！ えへへ！',
  ];

  String next() {
    var index = _random.nextInt(messages.length - (_previous == null ? 0 : 1));
    if (_previous != null && index >= _previous!) index++;
    _previous = index;
    return messages[index];
  }
}

/// One ephemeral nap. Only waking a sleeping pet completes the session.
class NapSession {
  NapSession([NapWakeReactions? reactions])
      : _reactions = reactions ?? NapWakeReactions();
  static const dozeOffDelay = Duration(milliseconds: 1200);
  final NapWakeReactions _reactions;
  NapPhase _phase = NapPhase.sleepy;
  String? _wakeMessage;
  bool _claimed = false;

  NapPhase get phase => _phase;
  String? get wakeMessage => _wakeMessage;
  String get mood => switch (_phase) {
        NapPhase.sleepy || NapPhase.tuckedIn => 'sleepy',
        NapPhase.sleeping => 'sleeping',
        NapPhase.awake => 'happy',
      };

  bool tuckIn() {
    if (_phase != NapPhase.sleepy) return false;
    _phase = NapPhase.tuckedIn;
    return true;
  }

  bool fallAsleep() {
    if (_phase != NapPhase.tuckedIn) return false;
    _phase = NapPhase.sleeping;
    return true;
  }

  bool wake() {
    if (_phase != NapPhase.sleeping) return false;
    _phase = NapPhase.awake;
    _wakeMessage = _reactions.next();
    return true;
  }

  bool claimCompletion() {
    if (_phase != NapPhase.awake || _claimed) return false;
    _claimed = true;
    return true;
  }
}
