import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/features/care/bathing/bathing_session.dart';

void main() {
  test('a bath needs washing, showering and drying in that order', () {
    final bath = BathingSession();
    expect(bath.phase, BathingPhase.washing);
    expect(bath.startShower(), isFalse);
    expect(bath.claimCompletion(), isFalse);
    bath.stroke(250);
    expect(bath.washingProgress, 0.5);
    bath.stroke(1000);
    expect(bath.washingProgress, 1);
    expect(bath.phase, BathingPhase.readyToRinse);
    expect(bath.startShower(), isTrue);
    bath.rinseTo(1);
    expect(bath.phase, BathingPhase.drying);
    bath.stroke(200);
    expect(bath.dryingProgress, 0.5);
    bath.stroke(1000);
    expect(bath.dryingProgress, 1);
    expect(bath.phase, BathingPhase.complete);
  });

  test('repeated shower presses and strokes cannot skip the shower', () {
    final bath = BathingSession()..stroke(BathingSession.washingDistance);
    bath.stroke(1000);
    expect(bath.phase, BathingPhase.readyToRinse);
    expect(bath.startShower(), isTrue);
    expect(bath.startShower(), isFalse);
    bath.stroke(1000);
    expect(bath.dryingProgress, 0);
    expect(bath.phase, BathingPhase.rinsing);
  });

  test('rinsing gradually removes foam and never moves backwards', () {
    final bath = BathingSession()..stroke(BathingSession.washingDistance);
    bath.startShower();
    bath.rinseTo(0.25);
    expect(bath.foam, 0.75);
    bath.rinseTo(0.5);
    bath.rinseTo(0.1);
    expect(bath.foam, 0.5);
    bath.rinseTo(2);
    expect(bath.foam, 0);
    expect(bath.phase, BathingPhase.drying);
  });

  test('completion can only be claimed once, after drying', () {
    final bath = BathingSession()..stroke(BathingSession.washingDistance);
    bath.startShower();
    bath.rinseTo(1);
    expect(bath.claimCompletion(), isFalse);
    bath.stroke(BathingSession.dryingDistance);
    expect(bath.claimCompletion(), isTrue);
    bath.stroke(1000);
    bath.rinseTo(1);
    expect(bath.startShower(), isFalse);
    expect(bath.claimCompletion(), isFalse);
  });

  test('invalid movement or progress cannot advance a bath', () {
    final bath = BathingSession();
    for (final value in [0.0, -100.0, double.nan, double.infinity]) {
      bath.stroke(value);
    }
    bath.rinseTo(1);
    expect(bath.washingProgress, 0);
    bath.stroke(BathingSession.washingDistance);
    bath.startShower();
    bath.rinseTo(double.nan);
    bath.rinseTo(double.infinity);
    bath.rinseTo(-1);
    expect(bath.rinsingProgress, 0);
  });

  test('a new bath starts fresh without retaining completion', () {
    final previous = BathingSession()..stroke(BathingSession.washingDistance);
    previous.startShower();
    previous.rinseTo(1);
    previous.stroke(BathingSession.dryingDistance);
    previous.claimCompletion();
    final next = BathingSession();
    expect(next.phase, BathingPhase.washing);
    expect(next.foam, 0);
    expect(next.claimCompletion(), isFalse);
  });
}
