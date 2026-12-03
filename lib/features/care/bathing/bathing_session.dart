import 'dart:math';

enum BathingPhase { washing, readyToRinse, rinsing, drying, complete }

/// Ephemeral bath progress. A completed bath can award friendship only once.
class BathingSession {
  static const washingDistance = 500.0;
  static const dryingDistance = 400.0;
  static const showerDuration = Duration(milliseconds: 2400);

  BathingPhase _phase = BathingPhase.washing;
  double _washed = 0;
  double _dried = 0;
  double _rinsed = 0;
  bool _completionClaimed = false;

  BathingPhase get phase => _phase;
  double get washingProgress => _washed / washingDistance;
  double get dryingProgress => _dried / dryingDistance;
  double get rinsingProgress => _rinsed;
  double get foam => washingProgress * (1 - _rinsed);

  void stroke(double distance) {
    if (!distance.isFinite || distance <= 0) return;
    if (_phase == BathingPhase.washing) {
      _washed = min(washingDistance, _washed + distance);
      if (_washed == washingDistance) _phase = BathingPhase.readyToRinse;
    } else if (_phase == BathingPhase.drying) {
      _dried = min(dryingDistance, _dried + distance);
      if (_dried == dryingDistance) _phase = BathingPhase.complete;
    }
  }

  bool startShower() {
    if (_phase != BathingPhase.readyToRinse) return false;
    _phase = BathingPhase.rinsing;
    return true;
  }

  void rinseTo(double progress) {
    if (_phase != BathingPhase.rinsing || !progress.isFinite) return;
    _rinsed = max(_rinsed, progress.clamp(0.0, 1.0));
    if (_rinsed == 1) _phase = BathingPhase.drying;
  }

  bool claimCompletion() {
    if (_phase != BathingPhase.complete || _completionClaimed) return false;
    _completionClaimed = true;
    return true;
  }
}
