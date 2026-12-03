import 'dart:async';

/// Lets tests deliver a cancelled timer deliberately to exercise generation checks.
class ManualCareTimer implements Timer {
  ManualCareTimer(this.duration, this.callback);
  final Duration duration;
  final void Function() callback;
  bool _active = true;
  int _tick = 0;
  @override
  bool get isActive => _active;
  @override
  int get tick => _tick;
  @override
  void cancel() {
    _active = false;
  }

  void fire() {
    if (_active) {
      _active = false;
      _tick++;
      callback();
    }
  }

  void fireStale() => callback();
}

class ManualCareTimers {
  final List<ManualCareTimer> timers = [];
  Timer create(Duration duration, void Function() callback) {
    final timer = ManualCareTimer(duration, callback);
    timers.add(timer);
    return timer;
  }
}
