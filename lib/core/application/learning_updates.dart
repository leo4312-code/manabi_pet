import '../model/app_state.dart';
import '../../services/reward_service.dart';

class LearningUpdate {
  const LearningUpdate(this.state, this.amount, this.firstClear);
  final AppState state;
  final int amount;
  final bool firstClear;
}

/// Pure progress/reward rules preserving level, row, and per-letter semantics.
class LearningUpdates {
  static AppState recordAttempt(AppState s, String kana, bool correct) =>
      correct
          ? s.copyWith(kanaCorrectAnswers: {
              ...s.kanaCorrectAnswers,
              kana: (s.kanaCorrectAnswers[kana] ?? 0) + 1,
            })
          : s.copyWith(kanaWrongAnswers: {
              ...s.kanaWrongAnswers,
              kana: (s.kanaWrongAnswers[kana] ?? 0) + 1,
            });

  static LearningUpdate complete(AppState s, String topic, int level,
      {int? row,
      required int mistakes,
      required int hints,
      required DateTime now}) {
    final cleared = row == null ? s.clearedFor(topic) : s.kanaClearedRows;
    final dates = row == null ? s.lastClearedFor(topic) : s.kanaRowLastCleared;
    final key = row ?? level;
    final first = !cleared.contains(key);
    final amount = RewardService.calculate(
        level: row == null ? level : 1,
        completed: !first,
        lastCompleted: dates[key],
        now: now);
    var next = s.copyWith(
      coins: s.coins + amount,
      sessionCompletions: {
        ...s.sessionCompletions,
        topic: (s.sessionCompletions[topic] ?? 0) + 1
      },
      v11Mistakes: {
        ...s.v11Mistakes,
        topic: (s.v11Mistakes[topic] ?? 0) + mistakes
      },
      v11Hints: {...s.v11Hints, topic: (s.v11Hints[topic] ?? 0) + hints},
      latestTopic: topic,
      latestActivity: now,
    );
    if (row != null) {
      next = next.copyWith(
          kanaClearedRows: {...s.kanaClearedRows, row},
          kanaRowLastCleared: {...s.kanaRowLastCleared, row: now},
          kanaClearedLevels: {...s.kanaClearedLevels, 1},
          kanaLastCleared: {...s.kanaLastCleared, 1: now});
    } else {
      final levels = {...cleared, level};
      final last = {...dates, level: now};
      next = switch (topic) {
        'かたち' =>
          next.copyWith(shapeClearedLevels: levels, shapeLastCleared: last),
        'なかまわけ' =>
          next.copyWith(sortingClearedLevels: levels, sortingLastCleared: last),
        'ならびかた' =>
          next.copyWith(patternClearedLevels: levels, patternLastCleared: last),
        'えいご' =>
          next.copyWith(englishClearedLevels: levels, englishLastCleared: last),
        'もじ' => next.copyWith(kanaClearedLevels: levels, kanaLastCleared: last),
        _ => next.copyWith(clearedLevels: levels, lastCleared: last),
      };
    }
    return LearningUpdate(next, amount, first);
  }

  static AppState answer(
          AppState s, String kana, bool firstTry, bool usedHint) =>
      s.copyWith(
          kanaAttempts: {
            ...s.kanaAttempts,
            kana: (s.kanaAttempts[kana] ?? 0) + 1
          },
          kanaFirstTryCorrect: firstTry
              ? {
                  ...s.kanaFirstTryCorrect,
                  kana: (s.kanaFirstTryCorrect[kana] ?? 0) + 1
                }
              : s.kanaFirstTryCorrect,
          kanaHintUses: usedHint
              ? {...s.kanaHintUses, kana: (s.kanaHintUses[kana] ?? 0) + 1}
              : s.kanaHintUses);
}
