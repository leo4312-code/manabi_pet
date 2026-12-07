import 'learning_telemetry.dart';
import 'package:flutter/foundation.dart';
import '../persistence/app_save_data.dart';
import 'outfit.dart';
import 'room_furniture.dart';
import '../audio/audio_settings.dart';

const _absent = Object();

/// The single immutable current state. Persistence snapshots use the same values.
final class AppState extends AppSaveData {
  AppState({
    super.outfit,
    super.ownedExpansion,
    super.placedExpansion,
    super.petRoomPosition,
    super.alternateFurniture,
    super.audio,
    super.coins,
    super.friendship,
    super.apples,
    super.strawberries,
    super.cakes,
    super.hasBall,
    super.hasPlant,
    super.hasTeddy,
    super.hasRug,
    super.hasLamp,
    super.plantPlaced,
    super.rugPlaced,
    super.lampPlaced,
    super.learningTelemetry,
    super.latestTopic,
    super.latestActivity,
    super.clearedLevels,
    super.shapeClearedLevels,
    super.sortingClearedLevels,
    super.patternClearedLevels,
    super.englishClearedLevels,
    super.kanaClearedLevels,
    super.kanaClearedRows,
    super.sessionCompletions,
    super.v11Mistakes,
    super.v11Hints,
    super.kanaAttempts,
    super.kanaFirstTryCorrect,
    super.kanaHintUses,
    super.kanaCorrectAnswers,
    super.kanaWrongAnswers,
    super.lastCleared,
    super.shapeLastCleared,
    super.sortingLastCleared,
    super.patternLastCleared,
    super.englishLastCleared,
    super.kanaLastCleared,
    super.kanaRowLastCleared,
  });

  factory AppState.fromSaveData(AppSaveData data) => AppState(
        outfit: data.outfit,
        ownedExpansion: data.ownedExpansion,
        placedExpansion: data.placedExpansion,
        petRoomPosition: data.petRoomPosition,
        alternateFurniture: data.alternateFurniture,
        audio: data.audio,
        coins: data.coins,
        friendship: data.friendship,
        apples: data.apples,
        strawberries: data.strawberries,
        cakes: data.cakes,
        hasBall: data.hasBall,
        hasPlant: data.hasPlant,
        hasTeddy: data.hasTeddy,
        hasRug: data.hasRug,
        hasLamp: data.hasLamp,
        plantPlaced: data.plantPlaced,
        rugPlaced: data.rugPlaced,
        lampPlaced: data.lampPlaced,
        learningTelemetry: data.learningTelemetry,
        latestTopic: data.latestTopic,
        latestActivity: data.latestActivity,
        clearedLevels: data.clearedLevels,
        shapeClearedLevels: data.shapeClearedLevels,
        sortingClearedLevels: data.sortingClearedLevels,
        patternClearedLevels: data.patternClearedLevels,
        englishClearedLevels: data.englishClearedLevels,
        kanaClearedLevels: data.kanaClearedLevels,
        kanaClearedRows: data.kanaClearedRows,
        sessionCompletions: data.sessionCompletions,
        v11Mistakes: data.v11Mistakes,
        v11Hints: data.v11Hints,
        kanaAttempts: data.kanaAttempts,
        kanaFirstTryCorrect: data.kanaFirstTryCorrect,
        kanaHintUses: data.kanaHintUses,
        kanaCorrectAnswers: data.kanaCorrectAnswers,
        kanaWrongAnswers: data.kanaWrongAnswers,
        lastCleared: data.lastCleared,
        shapeLastCleared: data.shapeLastCleared,
        sortingLastCleared: data.sortingLastCleared,
        patternLastCleared: data.patternLastCleared,
        englishLastCleared: data.englishLastCleared,
        kanaLastCleared: data.kanaLastCleared,
        kanaRowLastCleared: data.kanaRowLastCleared,
      );

  AppSaveData toSaveData() => this;

  AppState copyWith({
    Map<OutfitSlot, Accessory>? outfit,
    Set<String>? ownedExpansion,
    Set<RoomFurniture>? placedExpansion,
    PetRoomPosition? petRoomPosition,
    Set<RoomFurniture>? alternateFurniture,
    AudioSettings? audio,
    int? coins,
    int? friendship,
    int? apples,
    int? strawberries,
    int? cakes,
    bool? hasBall,
    bool? hasPlant,
    bool? hasTeddy,
    bool? hasRug,
    bool? hasLamp,
    bool? plantPlaced,
    bool? rugPlaced,
    bool? lampPlaced,
    LearningTelemetry? learningTelemetry,
    Object? latestTopic = _absent,
    Object? latestActivity = _absent,
    Set<int>? clearedLevels,
    Set<int>? shapeClearedLevels,
    Set<int>? sortingClearedLevels,
    Set<int>? patternClearedLevels,
    Set<int>? englishClearedLevels,
    Set<int>? kanaClearedLevels,
    Set<int>? kanaClearedRows,
    Map<String, int>? sessionCompletions,
    Map<String, int>? v11Mistakes,
    Map<String, int>? v11Hints,
    Map<String, int>? kanaAttempts,
    Map<String, int>? kanaFirstTryCorrect,
    Map<String, int>? kanaHintUses,
    Map<String, int>? kanaCorrectAnswers,
    Map<String, int>? kanaWrongAnswers,
    Map<int, DateTime>? lastCleared,
    Map<int, DateTime>? shapeLastCleared,
    Map<int, DateTime>? sortingLastCleared,
    Map<int, DateTime>? patternLastCleared,
    Map<int, DateTime>? englishLastCleared,
    Map<int, DateTime>? kanaLastCleared,
    Map<int, DateTime>? kanaRowLastCleared,
  }) =>
      AppState(
        outfit: outfit ?? this.outfit,
        ownedExpansion: ownedExpansion ?? this.ownedExpansion,
        placedExpansion: placedExpansion ?? this.placedExpansion,
        petRoomPosition: petRoomPosition ?? this.petRoomPosition,
        alternateFurniture: alternateFurniture ?? this.alternateFurniture,
        audio: audio ?? this.audio,
        coins: coins ?? this.coins,
        friendship: friendship ?? this.friendship,
        apples: apples ?? this.apples,
        strawberries: strawberries ?? this.strawberries,
        cakes: cakes ?? this.cakes,
        hasBall: hasBall ?? this.hasBall,
        hasPlant: hasPlant ?? this.hasPlant,
        hasTeddy: hasTeddy ?? this.hasTeddy,
        hasRug: hasRug ?? this.hasRug,
        hasLamp: hasLamp ?? this.hasLamp,
        plantPlaced: plantPlaced ?? this.plantPlaced,
        rugPlaced: rugPlaced ?? this.rugPlaced,
        lampPlaced: lampPlaced ?? this.lampPlaced,
        learningTelemetry: learningTelemetry ?? this.learningTelemetry,
        latestTopic: identical(latestTopic, _absent)
            ? this.latestTopic
            : latestTopic as String?,
        latestActivity: identical(latestActivity, _absent)
            ? this.latestActivity
            : latestActivity as DateTime?,
        clearedLevels: clearedLevels ?? this.clearedLevels,
        shapeClearedLevels: shapeClearedLevels ?? this.shapeClearedLevels,
        sortingClearedLevels: sortingClearedLevels ?? this.sortingClearedLevels,
        patternClearedLevels: patternClearedLevels ?? this.patternClearedLevels,
        englishClearedLevels: englishClearedLevels ?? this.englishClearedLevels,
        kanaClearedLevels: kanaClearedLevels ?? this.kanaClearedLevels,
        kanaClearedRows: kanaClearedRows ?? this.kanaClearedRows,
        sessionCompletions: sessionCompletions ?? this.sessionCompletions,
        v11Mistakes: v11Mistakes ?? this.v11Mistakes,
        v11Hints: v11Hints ?? this.v11Hints,
        kanaAttempts: kanaAttempts ?? this.kanaAttempts,
        kanaFirstTryCorrect: kanaFirstTryCorrect ?? this.kanaFirstTryCorrect,
        kanaHintUses: kanaHintUses ?? this.kanaHintUses,
        kanaCorrectAnswers: kanaCorrectAnswers ?? this.kanaCorrectAnswers,
        kanaWrongAnswers: kanaWrongAnswers ?? this.kanaWrongAnswers,
        lastCleared: lastCleared ?? this.lastCleared,
        shapeLastCleared: shapeLastCleared ?? this.shapeLastCleared,
        sortingLastCleared: sortingLastCleared ?? this.sortingLastCleared,
        patternLastCleared: patternLastCleared ?? this.patternLastCleared,
        englishLastCleared: englishLastCleared ?? this.englishLastCleared,
        kanaLastCleared: kanaLastCleared ?? this.kanaLastCleared,
        kanaRowLastCleared: kanaRowLastCleared ?? this.kanaRowLastCleared,
      );

  bool hasSameValues(AppState other) =>
      audio == other.audio &&
      mapEquals(outfit, other.outfit) &&
      setEquals(ownedExpansion, other.ownedExpansion) &&
      setEquals(placedExpansion, other.placedExpansion) &&
      petRoomPosition == other.petRoomPosition &&
      setEquals(alternateFurniture, other.alternateFurniture) &&
      coins == other.coins &&
      friendship == other.friendship &&
      apples == other.apples &&
      strawberries == other.strawberries &&
      cakes == other.cakes &&
      hasBall == other.hasBall &&
      hasPlant == other.hasPlant &&
      hasTeddy == other.hasTeddy &&
      hasRug == other.hasRug &&
      hasLamp == other.hasLamp &&
      plantPlaced == other.plantPlaced &&
      rugPlaced == other.rugPlaced &&
      lampPlaced == other.lampPlaced &&
      learningTelemetry.sameValues(other.learningTelemetry) &&
      latestTopic == other.latestTopic &&
      latestActivity == other.latestActivity &&
      setEquals(clearedLevels, other.clearedLevels) &&
      setEquals(shapeClearedLevels, other.shapeClearedLevels) &&
      setEquals(sortingClearedLevels, other.sortingClearedLevels) &&
      setEquals(patternClearedLevels, other.patternClearedLevels) &&
      setEquals(englishClearedLevels, other.englishClearedLevels) &&
      setEquals(kanaClearedLevels, other.kanaClearedLevels) &&
      setEquals(kanaClearedRows, other.kanaClearedRows) &&
      mapEquals(sessionCompletions, other.sessionCompletions) &&
      mapEquals(v11Mistakes, other.v11Mistakes) &&
      mapEquals(v11Hints, other.v11Hints) &&
      mapEquals(kanaAttempts, other.kanaAttempts) &&
      mapEquals(kanaFirstTryCorrect, other.kanaFirstTryCorrect) &&
      mapEquals(kanaHintUses, other.kanaHintUses) &&
      mapEquals(kanaCorrectAnswers, other.kanaCorrectAnswers) &&
      mapEquals(kanaWrongAnswers, other.kanaWrongAnswers) &&
      mapEquals(lastCleared, other.lastCleared) &&
      mapEquals(shapeLastCleared, other.shapeLastCleared) &&
      mapEquals(sortingLastCleared, other.sortingLastCleared) &&
      mapEquals(patternLastCleared, other.patternLastCleared) &&
      mapEquals(englishLastCleared, other.englishLastCleared) &&
      mapEquals(kanaLastCleared, other.kanaLastCleared) &&
      mapEquals(kanaRowLastCleared, other.kanaRowLastCleared);

  Set<int> clearedFor(String topic) => switch (topic) {
        'かたち' => shapeClearedLevels,
        'なかまわけ' => sortingClearedLevels,
        'ならびかた' => patternClearedLevels,
        'えいご' => englishClearedLevels,
        'もじ' => kanaClearedLevels,
        _ => clearedLevels,
      };

  Map<int, DateTime> lastClearedFor(String topic) => switch (topic) {
        'かたち' => shapeLastCleared,
        'なかまわけ' => sortingLastCleared,
        'ならびかた' => patternLastCleared,
        'えいご' => englishLastCleared,
        'もじ' => kanaLastCleared,
        _ => lastCleared,
      };
}
