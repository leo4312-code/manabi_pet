part of 'care_coordinator.dart';

/// Opaque permission issued by CareCoordinator. Import the coordinator library.
class CareLease {
  CareLease._(this._owner, this.id, this.generation, this.action);
  final CareCoordinator _owner;
  final int id;
  final int generation;
  final CareAction action;
  bool _completed = false;
  bool _ended = false;
  CareEndReason? _endReason;
  int _timerGeneration = 0;
  Timer? _timer;
  final List<VoidCallback> _cleanups = [];

  bool get isCurrent => _owner._isCurrent(this);
  bool get isCompleted => _completed;
  bool get isEnded => _ended;
  CareEndReason? get endReason => _endReason;

  /// The callback updates persistence through AppController, not this lease.
  bool complete({bool Function()? commit}) => _owner._complete(this, commit);
  bool end() => _owner._end(this, CareEndReason.finished);
  bool cancel() => _owner._end(this, CareEndReason.cancelled);
  bool scheduleEnd(Duration duration, {VoidCallback? onElapsed}) =>
      _owner._scheduleEnd(this, duration, onElapsed);

  void onRelease(VoidCallback cleanup) {
    if (_ended) {
      cleanup();
    } else {
      _cleanups.add(cleanup);
    }
  }
}
