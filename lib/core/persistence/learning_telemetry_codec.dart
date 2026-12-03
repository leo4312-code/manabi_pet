import 'dart:convert';

import '../model/learning_telemetry.dart';
import 'save_keys.dart';

String encodeLearningTelemetry(LearningTelemetry report) => jsonEncode({
      'levels': [
        for (final entry in report.levels.entries)
          [
            SaveKeys.topicIds[entry.key.$1],
            entry.key.$2,
            entry.value.attempts,
            entry.value.answers,
            entry.value.correct,
            entry.value.questions,
            entry.value.firstCorrect,
          ],
      ],
      'recent': [
        for (final visit in report.recent)
          [
            SaveKeys.topicIds[visit.topic],
            visit.level,
            visit.row,
            visit.at.toUtc().toIso8601String(),
            visit.completed
          ],
      ],
    });

LearningTelemetry decodeLearningTelemetry(Object? raw) {
  if (raw is! String) return const LearningTelemetry.empty();
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return const LearningTelemetry.empty();
  }
  if (decoded is! Map<String, dynamic>) return const LearningTelemetry.empty();
  final topics = {
    for (final entry in SaveKeys.topicIds.entries) entry.value: entry.key,
  };
  final levels = <(String, int), AnswerTotals>{};
  if (decoded['levels'] case final List<Object?> entries) {
    for (final entry in entries) {
      if (entry
          case [
            String id,
            int level,
            int attempts,
            int answers,
            int correct,
            int questions,
            int firstCorrect
          ]) {
        final topic = topics[id];
        if (topic == null ||
            !SaveKeys.levels.contains(level) ||
            attempts < 1 ||
            attempts > questions ||
            questions > answers ||
            firstCorrect < 0 ||
            firstCorrect > questions ||
            firstCorrect > correct ||
            correct > questions ||
            correct - firstCorrect > answers - questions) {
          continue;
        }
        levels[(topic, level)] = (
          attempts: attempts,
          answers: answers,
          correct: correct,
          questions: questions,
          firstCorrect: firstCorrect
        );
      }
    }
  }
  final visits = <LearningVisit>[];
  if (decoded['recent'] case final List<Object?> entries) {
    for (final entry in entries.take(LearningTelemetry.historyLimit)) {
      if (entry
          case [
            String id,
            int level,
            int? row,
            String isoDate,
            bool completed
          ]) {
        final topic = topics[id];
        final at = DateTime.tryParse(isoDate);
        if (topic != null &&
            at != null &&
            SaveKeys.levels.contains(level) &&
            (row == null ||
                (topic == 'もじ' && level == 1 && SaveKeys.rows.contains(row)))) {
          visits.add((
            topic: topic,
            level: level,
            row: row,
            at: at,
            completed: completed
          ));
        }
      }
    }
  }
  return LearningTelemetry(levels, visits);
}
