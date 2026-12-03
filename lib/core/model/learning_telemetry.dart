import 'package:flutter/foundation.dart';

typedef AnswerTotals = ({
  int attempts,
  int answers,
  int correct,
  int questions,
  int firstCorrect,
});

typedef LearningVisit = ({
  String topic,
  int level,
  int? row,
  DateTime at,
  bool completed,
});

class LearningTelemetry {
  const LearningTelemetry.empty()
      : levels = const {},
        recent = const [];

  LearningTelemetry(
      Map<(String, int), AnswerTotals> levels, Iterable<LearningVisit> recent)
      : levels = Map.unmodifiable(levels),
        recent = List.unmodifiable(recent.take(historyLimit));

  static const historyLimit = 20;
  final Map<(String, int), AnswerTotals> levels;
  final List<LearningVisit> recent;

  bool get isEmpty => levels.isEmpty && recent.isEmpty;

  LearningTelemetry record(LearningVisit visit, AnswerTotals totals) {
    final key = (visit.topic, visit.level);
    return LearningTelemetry({
      ...levels,
      key: addTotals(levels[key] ?? emptyTotals, totals),
    }, [
      visit,
      ...recent
    ]);
  }

  bool sameValues(LearningTelemetry other) =>
      mapEquals(levels, other.levels) && listEquals(recent, other.recent);
}

const emptyTotals =
    (attempts: 0, answers: 0, correct: 0, questions: 0, firstCorrect: 0);

AnswerTotals addTotals(AnswerTotals a, AnswerTotals b) => (
      attempts: a.attempts + b.attempts,
      answers: a.answers + b.answers,
      correct: a.correct + b.correct,
      questions: a.questions + b.questions,
      firstCorrect: a.firstCorrect + b.firstCorrect,
    );
