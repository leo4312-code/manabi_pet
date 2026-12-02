/// Inspect the 33 legacy fields without depending on the persistence codec.
/// Also works with the save-only DTO; the screen remains the state owner.
Map<String, Object?> inspectSaveData(dynamic data) => {
      'coins': data.coins,
      'friendship': data.friendship,
      'apples': data.apples,
      'strawberries': data.strawberries,
      'cakes': data.cakes,
      'hasBall': data.hasBall,
      'hasPlant': data.hasPlant,
      'hasTeddy': data.hasTeddy,
      'hasRug': data.hasRug,
      'hasLamp': data.hasLamp,
      'plantPlaced': data.plantPlaced,
      'rugPlaced': data.rugPlaced,
      'lampPlaced': data.lampPlaced,
      'latestTopic': data.latestTopic,
      'latestActivity': (data.latestActivity as DateTime?)?.toIso8601String(),
      'clearedLevels': List<int>.from(data.clearedLevels),
      'shapeClearedLevels': List<int>.from(data.shapeClearedLevels),
      'sortingClearedLevels': List<int>.from(data.sortingClearedLevels),
      'patternClearedLevels': List<int>.from(data.patternClearedLevels),
      'kanaClearedLevels': List<int>.from(data.kanaClearedLevels),
      'kanaClearedRows': List<int>.from(data.kanaClearedRows),
      'sessionCompletions': Map<String, int>.from(data.sessionCompletions),
      'v11Mistakes': Map<String, int>.from(data.v11Mistakes),
      'v11Hints': Map<String, int>.from(data.v11Hints),
      'kanaAttempts': Map<String, int>.from(data.kanaAttempts),
      'kanaFirstTryCorrect': Map<String, int>.from(data.kanaFirstTryCorrect),
      'kanaHintUses': Map<String, int>.from(data.kanaHintUses),
      'lastCleared': {
        for (final entry in Map<int, DateTime>.from(data.lastCleared).entries)
          '${entry.key}': entry.value.toIso8601String()
      },
      'shapeLastCleared': {
        for (final entry
            in Map<int, DateTime>.from(data.shapeLastCleared).entries)
          '${entry.key}': entry.value.toIso8601String()
      },
      'sortingLastCleared': {
        for (final entry
            in Map<int, DateTime>.from(data.sortingLastCleared).entries)
          '${entry.key}': entry.value.toIso8601String()
      },
      'patternLastCleared': {
        for (final entry
            in Map<int, DateTime>.from(data.patternLastCleared).entries)
          '${entry.key}': entry.value.toIso8601String()
      },
      'kanaLastCleared': {
        for (final entry
            in Map<int, DateTime>.from(data.kanaLastCleared).entries)
          '${entry.key}': entry.value.toIso8601String()
      },
      'kanaRowLastCleared': {
        for (final entry
            in Map<int, DateTime>.from(data.kanaRowLastCleared).entries)
          '${entry.key}': entry.value.toIso8601String()
      },
    };
