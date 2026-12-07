/// The pinned legacy schema. Helpers deliberately do not normalize IDs.
class SaveKeys {
  const SaveKeys._();
  static const audio = 'manabi_audio_v1';
  static const ownedExpansion = 'room_dressing_purchases_v1';
  static const placedExpansion = 'room_expansion_placed_v1';
  static const petRoomPosition = 'room_pet_position_v1';
  static const expansion = [ownedExpansion, placedExpansion, petRoomPosition];
  static const outfit = 'fuwamaru_outfit_v1';
  static const coins = 'coins';
  static const friendship = 'friendship';
  static const apples = 'apples';
  static const strawberries = 'strawberries';
  static const cakes = 'cakes';
  static const hasBall = 'has_ball';
  static const hasPlant = 'has_plant';
  static const hasTeddy = 'has_teddy';
  static const hasRug = 'has_rug';
  static const hasLamp = 'has_lamp';
  static const plantPlaced = 'plant_placed';
  static const rugPlaced = 'rug_placed';
  static const lampPlaced = 'lamp_placed';
  static const alternateFurniture = 'manabi_room_alternate_v1';
  static const clearedLevels = 'cleared_levels';
  static const shapeClearedLevels = 'shape_cleared_levels';
  static const sortingClearedLevels = 'sorting_cleared_levels';
  static const patternClearedLevels = 'pattern_cleared_levels';
  static const englishClearedLevels = 'english_cleared_levels';
  static const kanaClearedLevels = 'kana_cleared_levels';
  static const kanaClearedRows = 'kana_lv1_cleared_rows';
  static const kanaAttempts = 'kana_letter_attempts_v1';
  static const kanaFirstTryCorrect = 'kana_letter_first_try_v1';
  static const kanaHintUses = 'kana_letter_hints_v1';
  static const learningTelemetry = 'manabi_learning_report_v2';
  static const kanaCorrectAnswers = 'kana_letter_correct_v2';
  static const kanaWrongAnswers = 'kana_letter_wrong_v2';
  static const kanaHistory = {kanaCorrectAnswers, kanaWrongAnswers};
  static const latestTopic = 'v10_latest_topic';
  static const latestActivity = 'v10_latest_activity';
  static const topicIds = {
    'かず': 'counting',
    'かたち': 'shape',
    'なかまわけ': 'sorting',
    'ならびかた': 'pattern',
    'もじ': 'kana',
    'えいご': 'english',
  };
  static const levels = [1, 2, 3];
  static const rows = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];
  static String completions(String subject) => 'v10_completions_$subject';
  static String mistakes(String subject) => 'v11_mistakes_$subject';
  static String hints(String subject) => 'v11_hints_$subject';
  static String lastClear(String subject, int level) => subject == 'counting'
      ? 'last_clear_$level'
      : '${subject}_last_clear_$level';
  static String rowLastClear(int row) => 'kana_lv1_row_last_clear_$row';
  static final english = {
    englishClearedLevels,
    completions('english'),
    mistakes('english'),
    hints('english'),
    for (final level in levels) lastClear('english', level),
  };
  static Set<String> get all => {
        coins,
        friendship,
        apples,
        strawberries,
        cakes,
        hasBall,
        hasPlant,
        hasTeddy,
        hasRug,
        hasLamp,
        plantPlaced,
        rugPlaced,
        lampPlaced,
        clearedLevels,
        shapeClearedLevels,
        sortingClearedLevels,
        patternClearedLevels,
        kanaClearedLevels,
        kanaClearedRows,
        kanaAttempts,
        kanaFirstTryCorrect,
        kanaHintUses,
        latestTopic,
        latestActivity,
        for (final subject
            in topicIds.values.where((id) => id != 'english')) ...[
          completions(subject),
          mistakes(subject),
          hints(subject),
          for (final level in levels) lastClear(subject, level),
        ],
        for (final row in rows) rowLastClear(row),
      };
}
