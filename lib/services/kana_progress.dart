import 'dart:math';

import '../core/persistence/app_save_data.dart';

enum KanaPracticeStatus { unpracticed, practicing, review, confident }

/// Counts are practice evidence, not a formal developmental assessment.
class KanaProgress {
  static int reviewWeight(AppSaveData data, String kana) {
    final correct = data.kanaCorrectAnswers[kana] ?? 0;
    final wrong = data.kanaWrongAnswers[kana] ?? 0;
    if (correct + wrong > 0) return 1 + (wrong * 3 - correct).clamp(0, 24);
    final supported = max(0,
        (data.kanaAttempts[kana] ?? 0) - (data.kanaFirstTryCorrect[kana] ?? 0));
    return 1 + min(24, supported * 2);
  }

  static KanaPracticeStatus status(AppSaveData data, String kana) {
    final correct = data.kanaCorrectAnswers[kana] ?? 0;
    final wrong = data.kanaWrongAnswers[kana] ?? 0;
    if (correct + wrong > 0) {
      if (wrong / (correct + wrong) > .2) return KanaPracticeStatus.review;
      return correct >= 3 && (data.kanaFirstTryCorrect[kana] ?? 0) >= 3
          ? KanaPracticeStatus.confident
          : KanaPracticeStatus.practicing;
    }
    final attempts = data.kanaAttempts[kana] ?? 0;
    final firstTry = data.kanaFirstTryCorrect[kana] ?? 0;
    if (attempts == 0) return KanaPracticeStatus.unpracticed;
    if (firstTry / attempts < .8) return KanaPracticeStatus.review;
    return firstTry >= 3
        ? KanaPracticeStatus.confident
        : KanaPracticeStatus.practicing;
  }

  static String label(KanaPracticeStatus status) => switch (status) {
        KanaPracticeStatus.unpracticed => '未練習',
        KanaPracticeStatus.practicing => '練習中',
        KanaPracticeStatus.review => '復習おすすめ',
        KanaPracticeStatus.confident => 'よくできる',
      };
}
