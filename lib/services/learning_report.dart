import 'kana_progress.dart';
import '../core/model/app_state.dart';
import '../core/model/learning_telemetry.dart';

/// Helpers for the parent-facing learning overview. No inferred historical counts.
class LearningReport {
  const LearningReport._();
  static const topics = ['かず', 'かたち', 'なかまわけ', 'ならびかた', 'もじ', 'えいご'];

  static String key(String topic) => switch (topic) {
        'かず' => 'counting',
        'もじ' => 'kana',
        'えいご' => 'english',
        'かたち' => 'shape',
        'なかまわけ' => 'sorting',
        'ならびかた' => 'pattern',
        _ =>
          throw ArgumentError.value(topic, 'topic', 'Unknown learning topic'),
      };

  static int totalCleared(Iterable<int> counts) =>
      counts.fold<int>(0, (total, count) => total + count);

  static AnswerTotals topicTotals(AppState data, String topic) =>
      data.learningTelemetry.levels.entries
          .where((entry) => entry.key.$1 == topic)
          .fold(emptyTotals, (total, entry) => addTotals(total, entry.value));

  static double? rate(int correct, int answers) =>
      answers == 0 ? null : correct / answers;

  static ({double? all, double? first, double? retry}) rates(
          AnswerTotals totals) =>
      (
        all: rate(totals.correct, totals.answers),
        first: rate(totals.firstCorrect, totals.questions),
        retry: rate(totals.correct - totals.firstCorrect,
            totals.answers - totals.questions)
      );

  static ({List<String> strengths, List<String> review}) suggestions(
      AppState data) {
    final strengths = <String>[];
    final review = <String>[];
    for (final topic in topics) {
      final totals = topicTotals(data, topic);
      if (totals.questions < 5) continue;
      if (totals.firstCorrect / totals.questions >= .8) {
        strengths.add(topic);
      } else {
        review.add(topic);
      }
    }
    return (strengths: strengths, review: review);
  }

  static ({int practiced, List<String> review}) kanaSummary(
      AppState data, Iterable<String> letters) {
    final practiced = letters.where((kana) =>
        KanaProgress.status(data, kana) != KanaPracticeStatus.unpracticed);
    return (
      practiced: practiced.length,
      review: [
        for (final kana in practiced)
          if (kanaNeedsReview(data, kana)) kana,
      ]
    );
  }

  static bool kanaNeedsReview(AppState data, String kana) =>
      KanaProgress.status(data, kana) == KanaPracticeStatus.review;

  static List<LearningVisit> recent(AppState data) {
    final visits = <LearningVisit>[...data.learningTelemetry.recent];
    final recorded = {
      for (final visit in visits)
        (visit.topic, visit.level, visit.row, visit.at.millisecondsSinceEpoch),
    };
    void addClear(String topic, int level, int? row, DateTime at) {
      if (recorded.add((topic, level, row, at.millisecondsSinceEpoch))) {
        visits.add(
            (topic: topic, level: level, row: row, at: at, completed: true));
      }
    }

    for (final entry in data.kanaRowLastCleared.entries) {
      if (entry.key >= 0 && entry.key < 10) {
        addClear('もじ', 1, entry.key, entry.value);
      }
    }
    for (final topic in topics) {
      for (final entry in data.lastClearedFor(topic).entries) {
        if (entry.key < 1 || entry.key > 3) continue;
        if (topic == 'もじ' &&
            entry.key == 1 &&
            data.kanaRowLastCleared.values.any(entry.value.isAtSameMomentAs)) {
          continue;
        }
        addClear(topic, entry.key, null, entry.value);
      }
    }
    visits.sort((a, b) => b.at.compareTo(a.at));
    return visits.take(LearningTelemetry.historyLimit).toList();
  }

  static String formatDate(DateTime? date) {
    if (date == null) return '日時不明';
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}/${two(local.month)}/${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }
}
