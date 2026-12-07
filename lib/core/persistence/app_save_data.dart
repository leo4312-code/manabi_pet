import '../model/learning_telemetry.dart';
import '../model/outfit.dart';
import '../model/room_furniture.dart';
import '../audio/audio_settings.dart';

/// Immutable persistence values shared with the controller's current AppState.
class AppSaveData {
  AppSaveData({
    Map<OutfitSlot, Accessory> outfit = const {},
    Set<RoomFurniture> alternateFurniture = const {},
    Set<String> ownedExpansion = const {},
    Set<RoomFurniture> placedExpansion = const {},
    this.petRoomPosition = PetRoomPosition.roaming,
    this.audio = defaultAudioSettings,
    this.coins = 20,
    this.friendship = 0,
    this.apples = 1,
    this.strawberries = 0,
    this.cakes = 0,
    this.hasBall = false,
    this.hasPlant = false,
    this.hasTeddy = false,
    this.hasRug = false,
    this.hasLamp = false,
    bool? plantPlaced,
    this.rugPlaced = false,
    this.lampPlaced = false,
    this.learningTelemetry = const LearningTelemetry.empty(),
    this.latestTopic,
    this.latestActivity,
    Set<int> clearedLevels = const {},
    Set<int> shapeClearedLevels = const {},
    Set<int> sortingClearedLevels = const {},
    Set<int> patternClearedLevels = const {},
    Set<int> englishClearedLevels = const {},
    Set<int> kanaClearedLevels = const {},
    Set<int> kanaClearedRows = const {},
    Map<String, int> sessionCompletions = const {},
    Map<String, int> v11Mistakes = const {},
    Map<String, int> v11Hints = const {},
    Map<String, int> kanaAttempts = const {},
    Map<String, int> kanaFirstTryCorrect = const {},
    Map<String, int> kanaHintUses = const {},
    Map<String, int> kanaCorrectAnswers = const {},
    Map<String, int> kanaWrongAnswers = const {},
    Map<int, DateTime> lastCleared = const {},
    Map<int, DateTime> shapeLastCleared = const {},
    Map<int, DateTime> sortingLastCleared = const {},
    Map<int, DateTime> patternLastCleared = const {},
    Map<int, DateTime> englishLastCleared = const {},
    Map<int, DateTime> kanaLastCleared = const {},
    Map<int, DateTime> kanaRowLastCleared = const {},
  })  : ownedExpansion = Set.unmodifiable(ownedExpansion),
        placedExpansion = Set.unmodifiable(placedExpansion.where(
          (item) => item.expanded && ownedExpansion.contains(item.name),
        )),
        outfit = Map.unmodifiable({
          for (final entry in outfit.entries)
            if (!entry.value.purchased ||
                ownedExpansion.contains(entry.value.name))
              entry.key: entry.value,
        }),
        plantPlaced = plantPlaced ?? hasPlant,
        alternateFurniture = Set.unmodifiable(alternateFurniture.where(
          (item) => switch (item) {
            RoomFurniture.lamp => hasLamp && lampPlaced,
            RoomFurniture.plant => hasPlant && (plantPlaced ?? hasPlant),
            RoomFurniture.rug => hasRug && rugPlaced,
            _ => item.hasAlternate &&
                placedExpansion.contains(item) &&
                ownedExpansion.contains(item.name),
          },
        )),
        clearedLevels = Set<int>.unmodifiable(clearedLevels),
        shapeClearedLevels = Set<int>.unmodifiable(shapeClearedLevels),
        sortingClearedLevels = Set<int>.unmodifiable(sortingClearedLevels),
        patternClearedLevels = Set<int>.unmodifiable(patternClearedLevels),
        englishClearedLevels = Set.unmodifiable(englishClearedLevels),
        kanaClearedLevels = Set<int>.unmodifiable(kanaClearedLevels),
        kanaClearedRows = Set<int>.unmodifiable(kanaClearedRows),
        sessionCompletions = Map<String, int>.unmodifiable(sessionCompletions),
        v11Mistakes = Map<String, int>.unmodifiable(v11Mistakes),
        v11Hints = Map<String, int>.unmodifiable(v11Hints),
        kanaAttempts = Map<String, int>.unmodifiable(kanaAttempts),
        kanaFirstTryCorrect =
            Map<String, int>.unmodifiable(kanaFirstTryCorrect),
        kanaHintUses = Map<String, int>.unmodifiable(kanaHintUses),
        kanaCorrectAnswers = Map<String, int>.unmodifiable(kanaCorrectAnswers),
        kanaWrongAnswers = Map<String, int>.unmodifiable(kanaWrongAnswers),
        lastCleared = Map<int, DateTime>.unmodifiable(lastCleared),
        shapeLastCleared = Map<int, DateTime>.unmodifiable(shapeLastCleared),
        sortingLastCleared =
            Map<int, DateTime>.unmodifiable(sortingLastCleared),
        patternLastCleared =
            Map<int, DateTime>.unmodifiable(patternLastCleared),
        englishLastCleared = Map.unmodifiable(englishLastCleared),
        kanaLastCleared = Map<int, DateTime>.unmodifiable(kanaLastCleared),
        kanaRowLastCleared =
            Map<int, DateTime>.unmodifiable(kanaRowLastCleared);

  final Map<OutfitSlot, Accessory> outfit;
  final Set<RoomFurniture> alternateFurniture;

  final Set<String> ownedExpansion;
  final Set<RoomFurniture> placedExpansion;
  final PetRoomPosition petRoomPosition;

  bool ownsFurniture(RoomFurniture item) => switch (item) {
        RoomFurniture.lamp => hasLamp,
        RoomFurniture.plant => hasPlant,
        RoomFurniture.rug => hasRug,
        _ => ownedExpansion.contains(item.name),
      };

  RoomSpot? roomSpot(RoomFurniture item) {
    final visible = switch (item) {
      RoomFurniture.lamp => hasLamp && lampPlaced,
      RoomFurniture.plant => hasPlant && plantPlaced,
      RoomFurniture.rug => hasRug && rugPlaced,
      _ => placedExpansion.contains(item),
    };
    if (!visible) return null;
    return alternateFurniture.contains(item)
        ? RoomSpot.alternate
        : RoomSpot.original;
  }

  final AudioSettings audio;
  final int coins;
  final int friendship;
  final int apples;
  final int strawberries;
  final int cakes;
  final bool hasBall;
  final bool hasPlant;
  final bool hasTeddy;
  final bool hasRug;
  final bool hasLamp;
  final bool plantPlaced;
  final bool rugPlaced;
  final bool lampPlaced;
  final LearningTelemetry learningTelemetry;
  final String? latestTopic;
  final DateTime? latestActivity;
  final Set<int> clearedLevels;
  final Set<int> shapeClearedLevels;
  final Set<int> sortingClearedLevels;
  final Set<int> patternClearedLevels;
  final Set<int> englishClearedLevels;
  final Set<int> kanaClearedLevels;
  final Set<int> kanaClearedRows;
  final Map<String, int> sessionCompletions;
  final Map<String, int> v11Mistakes;
  final Map<String, int> v11Hints;
  final Map<String, int> kanaAttempts;
  final Map<String, int> kanaFirstTryCorrect;
  final Map<String, int> kanaHintUses;
  final Map<String, int> kanaCorrectAnswers;
  final Map<String, int> kanaWrongAnswers;
  final Map<int, DateTime> lastCleared;
  final Map<int, DateTime> shapeLastCleared;
  final Map<int, DateTime> sortingLastCleared;
  final Map<int, DateTime> patternLastCleared;
  final Map<int, DateTime> englishLastCleared;
  final Map<int, DateTime> kanaLastCleared;
  final Map<int, DateTime> kanaRowLastCleared;
}
