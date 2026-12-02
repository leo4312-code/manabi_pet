import 'dart:math';

/// Tracks one stroke at a time, ignoring small movements and rapid repeats.
class PettingGesture {
  static const minimumDistance = 36.0;
  static const cooldown = Duration(milliseconds: 1500);

  bool _active = false;
  double _distance = 0;
  Duration? _lastReaction;

  void begin({required bool enabled}) {
    _active = enabled;
    _distance = 0;
  }

  bool move(double distance, {required Duration now, required bool enabled}) {
    if (!enabled) end();
    if (!_active) return false;
    _distance += distance;
    if (_distance < minimumDistance) return false;
    // Consume the stroke even during cooldown: holding a finger down must
    // never trigger a delayed reaction or multiple reactions.
    _active = false;
    if (_lastReaction != null && now - _lastReaction! < cooldown) return false;
    _lastReaction = now;
    return true;
  }

  void end() {
    _active = false;
    _distance = 0;
  }
}

class PettingReaction {
  const PettingReaction(this.message, this.mood);
  final String message;
  final String mood;
  static const duration = Duration(milliseconds: 1200);
  static const choices = [
    PettingReaction('なでなで、きもちいいな！', 'happy'),
    PettingReaction('えへへ、くすぐったいよ！', 'shy'),
    PettingReaction('やさしく なでてくれて ありがとう！', 'happy'),
    PettingReaction('もうすこし なでてほしいな！', 'shy'),
    PettingReaction('きみの おてて、あったかいね！', 'happy'),
  ];
}

/// Random reactions without the same line appearing twice in succession.
class PettingReactions {
  PettingReactions([Random? random]) : _random = random ?? Random();
  final Random _random;
  int? _previous;

  PettingReaction next() {
    var index = _random.nextInt(
      PettingReaction.choices.length - (_previous == null ? 0 : 1),
    );
    if (_previous != null && index >= _previous!) index++;
    _previous = index;
    return PettingReaction.choices[index];
  }
}
