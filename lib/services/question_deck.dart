import 'dart:math';

/// Shuffles a finite pool without repeats, including at the shuffle boundary.
class QuestionDeck<T> {
  QuestionDeck(this._pool, this._random);

  final List<T> _pool;
  final Random _random;
  final List<T> _remaining = [];
  T? _last;

  T next() {
    if (_remaining.isEmpty) {
      _remaining.addAll(_pool);
      _remaining.shuffle(_random);
      if (_remaining.length > 1 && _remaining.last == _last) {
        final index = _random.nextInt(_remaining.length - 1);
        _remaining[_remaining.length - 1] = _remaining[index];
        _remaining[index] = _last as T;
      }
    }
    final question = _remaining.removeLast();
    _last = question;
    return question;
  }
}
