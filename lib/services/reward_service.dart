/// Pure reward logic shared by counting and shape learning.
/// Previously cleared levels earn 25%; after 48 hours they earn 50%.
class RewardService {
  const RewardService._();

  static int calculate({
    required int level,
    required bool completed,
    required DateTime? lastCompleted,
    required DateTime now,
  }) {
    if (level < 1 || level > 3) {
      throw RangeError.range(level, 1, 3, 'level');
    }
    final base = level * 10;
    if (!completed) return base;
    if (lastCompleted != null && now.difference(lastCompleted).inHours >= 48) {
      return (base * 0.5).round();
    }
    return (base * 0.25).round();
  }
}
