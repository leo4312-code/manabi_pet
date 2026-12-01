import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/reward_service.dart';

void main() {
  test('first clear rewards increase by level', () {
    for (var level = 1; level <= 3; level++) {
      expect(
          RewardService.calculate(
            level: level,
            completed: false,
            lastCompleted: null,
            now: DateTime(2026, 11, 18),
          ),
          level * 10);
    }
  });
  test('repeat and review rewards', () {
    final now = DateTime(2026, 11, 18, 12);
    expect(
        RewardService.calculate(
            level: 2,
            completed: true,
            lastCompleted: now.subtract(const Duration(hours: 1)),
            now: now),
        5);
    expect(
        RewardService.calculate(
            level: 2,
            completed: true,
            lastCompleted: now.subtract(const Duration(hours: 48)),
            now: now),
        10);
  });
}
