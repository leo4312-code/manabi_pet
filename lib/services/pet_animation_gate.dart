/// Gives care animations (feeding, bathing, etc.) priority over incidental
/// reactions such as tapping. A new care action can replace an active one.
/// The UI owns the animation timer and calls [finishCare] when it completes.
class PetAnimationGate {
  bool _careActive = false;

  bool get isCareActive => _careActive;

  bool canStart({required bool isCare}) => isCare || !_careActive;

  void startCare() {
    _careActive = true;
  }

  void finishCare() {
    _careActive = false;
  }
}
