import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'support/manual_care_timers.dart';

void main() {
  const tap = CareAction('tap', CarePolicy.incidental);
  const pet = CareAction('petting', CarePolicy.incidental);
  const toy = CareAction('toy', CarePolicy.incidental);
  const food = CareAction('feeding', CarePolicy.replaceableTimed);
  const bath = CareAction('bathing', CarePolicy.exclusiveModal);
  const nap = CareAction('napping', CarePolicy.exclusiveModal);

  test('idle permits every policy and issues increasing operation IDs', () {
    final c = CareCoordinator();
    var previous = 0;
    for (final action in [tap, pet, toy, food, bath, nap]) {
      expect(c.canStart(action), isTrue);
      final lease = c.begin(action)!;
      expect(lease.id, greaterThan(previous));
      previous = lease.id;
      expect(lease.isCurrent, isTrue);
      expect(lease.end(), isTrue);
    }
    c.dispose();
  });

  for (final action in [tap, pet, toy, bath, nap]) {
    test('feeding rejects ${action.id} without replacing its lease', () {
      final c = CareCoordinator();
      final lease = c.begin(food)!;
      expect(c.canStart(action), isFalse);
      expect(c.begin(action), isNull);
      expect(c.active, same(lease));
      expect(lease.isCurrent, isTrue);
      c.dispose();
    });
  }

  test(
      'same timed action replaces food; cancelled old timer cannot finish new food',
      () {
    final timers = ManualCareTimers();
    final c = CareCoordinator(timerFactory: timers.create);
    final first = c.begin(food)!;
    var cleaned = 0, elapsed = 0;
    first.onRelease(() => cleaned++);
    first.scheduleEnd(const Duration(milliseconds: 2400),
        onElapsed: () => elapsed++);
    final second = c.begin(food)!;
    second.scheduleEnd(const Duration(milliseconds: 2400));
    expect(first.endReason, CareEndReason.replaced);
    expect(cleaned, 1);
    expect(timers.timers.first.isActive, isFalse);
    timers.timers.first.fireStale();
    expect(c.active, same(second));
    expect(elapsed, 0);
    expect(first.end(), isFalse);
    expect(first.complete(), isFalse);
    timers.timers.last.fire();
    expect(c.active, isNull);
    c.dispose();
  });

  test(
      'future timed features use the same policy without feature-specific branches',
      () {
    final c = CareCoordinator();
    const a = CareAction('future-a', CarePolicy.replaceableTimed);
    const b = CareAction('future-b', CarePolicy.replaceableTimed);
    final first = c.begin(a)!;
    expect(c.begin(b), isNull);
    expect(c.begin(a), isNotNull);
    expect(first.endReason, CareEndReason.replaced);
    c.dispose();
  });

  for (final action in [bath, nap]) {
    test(
        '${action.id} remains exclusive through repeated completion until close',
        () {
      final c = CareCoordinator();
      final lease = c.begin(action)!;
      var commits = 0;
      expect(lease.complete(commit: () {
        commits++;
        return true;
      }), isTrue);
      expect(lease.complete(commit: () {
        commits++;
        return true;
      }), isFalse);
      expect(commits, 1);
      expect(lease.isCurrent, isTrue);
      for (final other in [tap, pet, toy, food, bath, nap]) {
        expect(c.begin(other), isNull);
      }
      expect(lease.end(), isTrue);
      expect(c.canStart(food), isTrue);
      c.dispose();
    });
  }

  test('cancel closes without committing and prevents late completion', () {
    final c = CareCoordinator();
    final lease = c.begin(bath)!;
    var commits = 0;
    expect(lease.cancel(), isTrue);
    expect(lease.endReason, CareEndReason.cancelled);
    expect(lease.complete(commit: () {
      commits++;
      return true;
    }), isFalse);
    expect(commits, 0);
    expect(lease.cancel(), isFalse);
    c.dispose();
  });

  test('failed or throwing completion is not recorded as successful', () {
    final c = CareCoordinator();
    final lease = c.begin(bath)!;
    expect(lease.complete(commit: () => false), isFalse);
    expect(lease.isCompleted, isFalse);
    expect(() => lease.complete(commit: () => throw StateError('rejected')),
        throwsStateError);
    expect(lease.isCompleted, isFalse);
    expect(lease.isCurrent, isTrue);
    expect(lease.complete(commit: () => true), isTrue);
    c.dispose();
  });

  test('completion callback reentry cannot commit twice', () {
    final c = CareCoordinator();
    final lease = c.begin(nap)!;
    var commits = 0;
    expect(lease.complete(commit: () {
      commits++;
      expect(lease.complete(commit: () {
        commits++;
        return true;
      }), isFalse);
      return true;
    }), isTrue);
    expect(commits, 1);
    c.dispose();
  });

  test('old close and cancelled completion cannot clear a later modal', () {
    final c = CareCoordinator();
    final old = c.begin(bath)!;
    old.cancel();
    final current = c.begin(nap)!;
    expect(old.end(), isFalse);
    expect(old.cancel(), isFalse);
    expect(c.active, same(current));
    expect(c.isLatestEnded(old), isFalse);
    c.dispose();
  });

  test('rescheduling one lease invalidates its previous timer generation', () {
    final timers = ManualCareTimers();
    final c = CareCoordinator(timerFactory: timers.create);
    final lease = c.begin(tap)!;
    var elapsed = 0;
    lease.scheduleEnd(const Duration(seconds: 1), onElapsed: () => elapsed++);
    lease.scheduleEnd(const Duration(seconds: 2), onElapsed: () => elapsed++);
    timers.timers.first.fireStale();
    expect(lease.isCurrent, isTrue);
    expect(elapsed, 0);
    timers.timers.last.fire();
    expect(elapsed, 1);
    expect(lease.isEnded, isTrue);
    c.dispose();
  });

  test('an incidental timer cannot reset a newer modal operation', () {
    final timers = ManualCareTimers();
    final c = CareCoordinator(timerFactory: timers.create);
    final first = c.begin(tap)!;
    var resets = 0;
    first.scheduleEnd(const Duration(seconds: 1), onElapsed: () => resets++);
    final next = c.begin(bath)!;
    timers.timers.first.fireStale();
    expect(c.active, same(next));
    expect(resets, 0);
    c.dispose();
  });

  test('cleanup starting a new operation suppresses the old visual reset', () {
    final timers = ManualCareTimers();
    final c = CareCoordinator(timerFactory: timers.create);
    final old = c.begin(tap)!;
    CareLease? next;
    var resets = 0;
    old.onRelease(() => next = c.begin(bath));
    old.scheduleEnd(const Duration(seconds: 1), onElapsed: () => resets++);
    timers.timers.single.fire();
    expect(c.active, same(next));
    expect(resets, 0);
    c.dispose();
  });

  test('begin returns no usable stale lease if a listener replaced it', () {
    final c = CareCoordinator();
    CareLease? next;
    c.addListener(() {
      if (c.active?.action.id == 'tap') next = c.begin(pet);
    });
    expect(c.begin(tap), isNull);
    expect(c.active, same(next));
    c.dispose();
  });

  test('release cleanup runs once; late registration closes immediately', () {
    final c = CareCoordinator();
    final lease = c.begin(food)!;
    var cleanups = 0;
    lease.onRelease(() => cleanups++);
    lease.cancel();
    lease.cancel();
    expect(cleanups, 1);
    lease.onRelease(() => cleanups++);
    expect(cleanups, 2);
    c.dispose();
  });

  test(
      'dispose cancels timers, cleans once and suppresses all later notifications',
      () {
    final timers = ManualCareTimers();
    final c = CareCoordinator(timerFactory: timers.create);
    final lease = c.begin(food)!;
    var cleaned = 0, notifications = 0, elapsed = 0;
    lease.onRelease(() => cleaned++);
    c.addListener(() => notifications++);
    lease.scheduleEnd(const Duration(seconds: 1), onElapsed: () => elapsed++);
    c.dispose();
    final count = notifications;
    timers.timers.single.fireStale();
    expect(cleaned, 1);
    expect(lease.endReason, CareEndReason.disposed);
    expect(notifications, count);
    expect(elapsed, 0);
    expect(c.active, isNull);
    expect(c.begin(tap), isNull);
    expect(lease.end(), isFalse);
    expect(lease.complete(), isFalse);
  });

  test('matching numeric IDs from another owner are not latest-ended leases',
      () {
    final a = CareCoordinator(), b = CareCoordinator();
    final first = a.begin(tap)!, second = b.begin(tap)!;
    first.end();
    second.end();
    expect(first.id, second.id);
    expect(a.isLatestEnded(first), isTrue);
    expect(b.isLatestEnded(first), isFalse);
    a.dispose();
    b.dispose();
  });
}
