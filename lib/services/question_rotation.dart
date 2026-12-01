import 'dart:math';

/// Avoids repeating a question signature during a short learning session.
/// Exhaustion falls back to a valid question rather than looping forever.
class QuestionRotation {
  QuestionRotation({this.maxAttempts = 32});
  final int maxAttempts;
  final Set<String> _seen = {};

  int get uniqueCount => _seen.length;

  T next<T>(T Function() generate, String Function(T) signature) {
    T? last;
    for (var i = 0; i < maxAttempts; i++) {
      final candidate = generate();
      last = candidate;
      if (_seen.add(signature(candidate))) return candidate;
    }
    // Question pool may be smaller than the number of rounds.
    return last as T;
  }
}
