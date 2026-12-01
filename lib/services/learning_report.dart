/// Helpers for the parent-facing learning overview. No inferred historical counts.
class LearningReport {
  const LearningReport._();
  static const topics = ['かず', 'かたち', 'なかまわけ', 'ならびかた', 'もじ'];

  static String key(String topic) => switch (topic) {
        'かず' => 'counting',
        'もじ' => 'kana',
        'かたち' => 'shape',
        'なかまわけ' => 'sorting',
        'ならびかた' => 'pattern',
        _ =>
          throw ArgumentError.value(topic, 'topic', 'Unknown learning topic'),
      };

  static int totalCleared(Iterable<int> counts) =>
      counts.fold<int>(0, (total, count) => total + count);

  static String formatDate(DateTime? date) {
    if (date == null) return '日時不明';
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}/${two(local.month)}/${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }
}
