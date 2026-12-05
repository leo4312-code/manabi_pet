import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'package:manabi_pet/features/home/application/free_roaming_controller.dart';
import 'package:manabi_pet/features/home/room_layout.dart';
import 'package:manabi_pet/services/growth_reaction.dart';
import 'package:material_ui/material_ui.dart';

import 'support/manual_care_timers.dart';

class _FurnitureRandom implements Random {
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
  @override
  int nextInt(int max) => 0;
}

void main() {
  for (final friendship in [0, 20, 50, 80]) {
    test('level $friendship alternates walking and varied unlocked reactions',
        () {
      final timers = ManualCareTimers();
      final care = CareCoordinator(timerFactory: timers.create);
      final roaming = FreeRoamingController(care,
          timerFactory: timers.create, random: Random(42));
      final layout = RoomLayout(const Size(800, 400), furniture: {});
      roaming.configure(enabled: true, friendship: friendship, layout: layout);
      final recent = <GrowthReaction>[];
      for (var i = 0; i < 80; i++) {
        timers.timers.last.fire();
        expect(care.active?.action, FreeRoamingController.action);
        if (i.isEven) {
          expect(roaming.move, isNull);
          final reaction = roaming.motion!.$2;
          expect(reaction, isIn(GrowthReaction.unlocked(friendship)));
          expect(recent.take(2), isNot(contains(reaction)));
          recent.insert(0, reaction);
          timers.timers.last.fire();
        } else {
          expect(roaming.motion, isNull);
          expect(roaming.move!.targetX,
              inInclusiveRange(layout.minPetX, layout.maxPetX));
          expect(roaming.move!.targetX, isNot(roaming.position));
          roaming.arrive();
        }
        expect(care.active, isNull);
        expect(timers.timers.where((timer) => timer.isActive), hasLength(1));
      }
      roaming.dispose();
      expect(timers.timers.where((timer) => timer.isActive), isEmpty);
      care.dispose();
    });
  }

  test('approaches each placed item using the shared room anchors', () {
    final timers = ManualCareTimers();
    final care = CareCoordinator(timerFactory: timers.create);
    final roaming = FreeRoamingController(care,
        timerFactory: timers.create, random: Random(42));
    final layout = RoomLayout(const Size(390, 195),
        furniture: RoomFurniture.values.toSet());
    roaming.configure(enabled: true, friendship: 80, layout: layout);
    final visited = <double>{};
    for (var i = 0; i < 80; i++) {
      timers.timers.last.fire();
      if (roaming.move case final RoamingMove move) {
        visited.add(move.targetX);
        roaming.arrive();
      } else {
        timers.timers.last.fire();
      }
    }
    expect(visited,
        containsAll(RoomFurniture.values.map(layout.approachX).toSet()));
    roaming.dispose();
    care.dispose();
  });

  test('removing furniture cancels its approach and resumes ordinary behavior',
      () {
    final timers = ManualCareTimers();
    final care = CareCoordinator(timerFactory: timers.create);
    final roaming = FreeRoamingController(care,
        timerFactory: timers.create, random: _FurnitureRandom());
    roaming.configure(
        enabled: true,
        friendship: 0,
        layout:
            RoomLayout(const Size(800, 400), furniture: {RoomFurniture.lamp}));
    timers.timers.last.fire();
    timers.timers.last.fire();
    timers.timers.last.fire();
    expect(roaming.move, isNotNull);
    roaming.configure(
        enabled: true,
        friendship: 0,
        layout: RoomLayout(const Size(800, 400), furniture: {}));
    expect(roaming.move, isNull);
    expect(care.active, isNull);
    timers.timers.last.fire();
    expect(roaming.motion, isNotNull);
    roaming.dispose();
    care.dispose();
  });

  for (final careId in [
    'feeding',
    'bathing',
    'napping',
    'toilet',
    'tap',
    'petting'
  ]) {
    test('$careId interrupts walking and stale completion cannot end care', () {
      final timers = ManualCareTimers();
      final care = CareCoordinator(timerFactory: timers.create);
      final roaming = FreeRoamingController(care,
          timerFactory: timers.create, random: Random(4));
      final layout = RoomLayout(const Size(800, 400), furniture: {});
      roaming.configure(enabled: true, friendship: 50, layout: layout);
      timers.timers.last.fire();
      timers.timers.last.fire();
      timers.timers.last.fire();
      expect(roaming.isMoving, isTrue);
      // The animation reports its current location before an interruption.
      roaming.position = .45;
      final policy = switch (careId) {
        'tap' || 'petting' => CarePolicy.incidental,
        'feeding' => CarePolicy.replaceableTimed,
        _ => CarePolicy.exclusiveModal,
      };
      final blocking = care.begin(CareAction(careId, policy));
      expect(blocking, isNotNull);
      expect(roaming.move, isNull);
      expect(roaming.motion, isNull);
      expect(roaming.position, .45);
      roaming.arrive();
      expect(care.active, same(blocking));
      expect(timers.timers.where((timer) => timer.isActive), isEmpty);
      blocking!.cancel();
      expect(timers.timers.where((timer) => timer.isActive), hasLength(1));
      timers.timers.last.fire();
      expect(care.active?.action, FreeRoamingController.action);
      roaming.dispose();
      care.dispose();
    });
  }

  test(
      'reconfiguration, pointer holds and cancelled timers never duplicate work',
      () {
    final timers = ManualCareTimers();
    final care = CareCoordinator(timerFactory: timers.create);
    final roaming = FreeRoamingController(care, timerFactory: timers.create);
    final layout = RoomLayout(const Size(800, 400), furniture: {});
    void configure(bool enabled) =>
        roaming.configure(enabled: enabled, friendship: 0, layout: layout);
    configure(true);
    final stale = timers.timers.single;
    for (var i = 0; i < 10; i++) {
      configure(true);
    }
    expect(timers.timers, hasLength(1));
    configure(false);
    configure(true);
    stale.fireStale();
    expect(care.active, isNull);
    expect(timers.timers.where((timer) => timer.isActive), hasLength(1));
    roaming.setInteracting(true);
    expect(timers.timers.where((timer) => timer.isActive), isEmpty);
    configure(true);
    expect(timers.timers.where((timer) => timer.isActive), isEmpty);
    roaming.setInteracting(false);
    timers.timers.last.fire();
    expect(roaming.motion, isNotNull);
    final reactionEnd = timers.timers.last;
    roaming.dispose();
    reactionEnd.fireStale();
    expect(care.active, isNull);
    expect(timers.timers.where((timer) => timer.isActive), isEmpty);
    care.dispose();
  });

  test('coordinator disposal retires motion and all future work', () {
    final timers = ManualCareTimers();
    final care = CareCoordinator(timerFactory: timers.create);
    final roaming = FreeRoamingController(care, timerFactory: timers.create);
    roaming.configure(
        enabled: true,
        friendship: 0,
        layout: RoomLayout(const Size(800, 400), furniture: {}));
    timers.timers.last.fire();
    care.dispose();
    expect(roaming.motion, isNull);
    expect(timers.timers.where((timer) => timer.isActive), isEmpty);
    roaming.dispose();
  });
}
