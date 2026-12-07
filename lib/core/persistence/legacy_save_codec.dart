import 'learning_telemetry_codec.dart';
import 'dart:convert';
import '../model/outfit.dart';
import '../model/room_furniture.dart';
import '../audio/audio_settings.dart';
import 'app_save_data.dart';
import 'save_keys.dart';

/// Pure conversion of the existing preferences schema, including fallbacks.
class LegacySaveCodec {
  const LegacySaveCodec();

  AppSaveData decode(Map<String, Object?> raw) => AppSaveData(
        audio: _audio(raw[SaveKeys.audio]),
        ownedExpansion: {
          if (raw[SaveKeys.ownedExpansion] case final List<Object?> ids) ...[
            for (final item in Accessory.values)
              if (item.purchased && ids.contains(item.name)) item.name,
            for (final item in RoomFurniture.values)
              if (item.expanded && ids.contains(item.name)) item.name,
          ],
        },
        placedExpansion: {
          if (raw[SaveKeys.placedExpansion] case final List<Object?> ids)
            for (final item in RoomFurniture.values)
              if (item.expanded && ids.contains(item.name)) item,
        },
        petRoomPosition: PetRoomPosition.values.firstWhere(
          (position) => position.name == raw[SaveKeys.petRoomPosition],
          orElse: () => PetRoomPosition.roaming,
        ),
        outfit: _outfit(raw[SaveKeys.outfit]),
        alternateFurniture: {
          if (raw[SaveKeys.alternateFurniture] case final List<Object?> ids)
            for (final item in RoomFurniture.values)
              if (ids.contains(item.name)) item,
        },
        coins: (raw[SaveKeys.coins] as int?) ?? 20,
        friendship: (raw[SaveKeys.friendship] as int?) ?? 0,
        apples: (raw[SaveKeys.apples] as int?) ?? 1,
        strawberries: (raw[SaveKeys.strawberries] as int?) ?? 0,
        cakes: (raw[SaveKeys.cakes] as int?) ?? 0,
        hasBall: (raw[SaveKeys.hasBall] as bool?) ?? false,
        hasPlant: (raw[SaveKeys.hasPlant] as bool?) ?? false,
        hasTeddy: (raw[SaveKeys.hasTeddy] as bool?) ?? false,
        hasRug: (raw[SaveKeys.hasRug] as bool?) ?? false,
        hasLamp: (raw[SaveKeys.hasLamp] as bool?) ?? false,
        plantPlaced: raw[SaveKeys.plantPlaced] as bool?,
        rugPlaced: (raw[SaveKeys.rugPlaced] as bool?) ?? false,
        lampPlaced: (raw[SaveKeys.lampPlaced] as bool?) ?? false,
        learningTelemetry:
            decodeLearningTelemetry(raw[SaveKeys.learningTelemetry]),
        latestTopic: raw[SaveKeys.latestTopic] as String?,
        latestActivity:
            DateTime.tryParse((raw[SaveKeys.latestActivity] as String?) ?? ''),
        clearedLevels: _levels(raw[SaveKeys.clearedLevels]),
        shapeClearedLevels: _levels(raw[SaveKeys.shapeClearedLevels]),
        sortingClearedLevels: _levels(raw[SaveKeys.sortingClearedLevels]),
        patternClearedLevels: _levels(raw[SaveKeys.patternClearedLevels]),
        englishClearedLevels: _levels(raw[SaveKeys.englishClearedLevels]),
        kanaClearedLevels: _levels(raw[SaveKeys.kanaClearedLevels]),
        kanaClearedRows: _levels(raw[SaveKeys.kanaClearedRows]),
        sessionCompletions: {
          for (final entry in SaveKeys.topicIds.entries)
            if (entry.value != 'english' ||
                raw[SaveKeys.completions(entry.value)] != null)
              entry.key: (raw[SaveKeys.completions(entry.value)] as int?) ?? 0
        },
        v11Mistakes: {
          for (final entry in SaveKeys.topicIds.entries)
            if (entry.value != 'english' ||
                raw[SaveKeys.mistakes(entry.value)] != null)
              entry.key: (raw[SaveKeys.mistakes(entry.value)] as int?) ?? 0
        },
        v11Hints: {
          for (final entry in SaveKeys.topicIds.entries)
            if (entry.value != 'english' ||
                raw[SaveKeys.hints(entry.value)] != null)
              entry.key: (raw[SaveKeys.hints(entry.value)] as int?) ?? 0
        },
        kanaAttempts: _kanaCounts(raw[SaveKeys.kanaAttempts]),
        kanaFirstTryCorrect: _kanaCounts(raw[SaveKeys.kanaFirstTryCorrect]),
        kanaHintUses: _kanaCounts(raw[SaveKeys.kanaHintUses]),
        kanaCorrectAnswers: _newKanaCounts(raw[SaveKeys.kanaCorrectAnswers]),
        kanaWrongAnswers: _newKanaCounts(raw[SaveKeys.kanaWrongAnswers]),
        lastCleared: _dates(raw, SaveKeys.levels,
            (level) => SaveKeys.lastClear('counting', level)),
        shapeLastCleared: _dates(raw, SaveKeys.levels,
            (level) => SaveKeys.lastClear('shape', level)),
        sortingLastCleared: _dates(raw, SaveKeys.levels,
            (level) => SaveKeys.lastClear('sorting', level)),
        patternLastCleared: _dates(raw, SaveKeys.levels,
            (level) => SaveKeys.lastClear('pattern', level)),
        englishLastCleared: _dates(raw, SaveKeys.levels,
            (level) => SaveKeys.lastClear('english', level)),
        kanaLastCleared: _dates(
            raw, SaveKeys.levels, (level) => SaveKeys.lastClear('kana', level)),
        kanaRowLastCleared: _dates(raw, SaveKeys.rows, SaveKeys.rowLastClear),
      );

  /// Old keys remain unchanged; new counters are emitted only when populated.
  /// Absence is not deletion.
  Map<String, Object> encode(AppSaveData data) {
    final values = <String, Object>{
      if (data.audio != defaultAudioSettings)
        SaveKeys.audio: encodeAudio(data.audio),
      if (data.ownedExpansion.isNotEmpty)
        SaveKeys.ownedExpansion: data.ownedExpansion.toList()..sort(),
      if (data.placedExpansion.isNotEmpty)
        SaveKeys.placedExpansion: [
          for (final item in data.placedExpansion) item.name,
        ],
      if (data.petRoomPosition != PetRoomPosition.roaming)
        SaveKeys.petRoomPosition: data.petRoomPosition.name,
      if (data.outfit.isNotEmpty)
        SaveKeys.outfit: [for (final item in data.outfit.values) item.name],
      SaveKeys.coins: data.coins,
      SaveKeys.friendship: data.friendship,
      SaveKeys.apples: data.apples,
      SaveKeys.strawberries: data.strawberries,
      SaveKeys.cakes: data.cakes,
      for (final topic in SaveKeys.topicIds.entries)
        if (topic.value != 'english' ||
            data.sessionCompletions.containsKey(topic.key)) ...{
          SaveKeys.completions(topic.value):
              data.sessionCompletions[topic.key] ?? 0,
          SaveKeys.mistakes(topic.value): data.v11Mistakes[topic.key] ?? 0,
          SaveKeys.hints(topic.value): data.v11Hints[topic.key] ?? 0,
        },
      if (!data.learningTelemetry.isEmpty)
        SaveKeys.learningTelemetry:
            encodeLearningTelemetry(data.learningTelemetry),
      if (data.latestTopic != null) SaveKeys.latestTopic: data.latestTopic!,
      if (data.latestActivity != null)
        SaveKeys.latestActivity: data.latestActivity!.toIso8601String(),
      SaveKeys.hasBall: data.hasBall,
      SaveKeys.hasPlant: data.hasPlant,
      SaveKeys.hasTeddy: data.hasTeddy,
      SaveKeys.hasRug: data.hasRug,
      SaveKeys.hasLamp: data.hasLamp,
      SaveKeys.plantPlaced: data.plantPlaced,
      SaveKeys.rugPlaced: data.rugPlaced,
      SaveKeys.lampPlaced: data.lampPlaced,
      if (data.alternateFurniture.isNotEmpty)
        SaveKeys.alternateFurniture: [
          for (final item in RoomFurniture.values)
            if (data.alternateFurniture.contains(item)) item.name,
        ],
      SaveKeys.clearedLevels: data.clearedLevels.map((v) => '$v').toList(),
      SaveKeys.shapeClearedLevels:
          data.shapeClearedLevels.map((v) => '$v').toList(),
      SaveKeys.sortingClearedLevels:
          data.sortingClearedLevels.map((v) => '$v').toList(),
      SaveKeys.patternClearedLevels:
          data.patternClearedLevels.map((v) => '$v').toList(),
      if (data.englishClearedLevels.isNotEmpty)
        SaveKeys.englishClearedLevels:
            data.englishClearedLevels.map((v) => '$v').toList(),
      for (final entry in data.englishLastCleared.entries)
        SaveKeys.lastClear('english', entry.key): entry.value.toIso8601String(),
      SaveKeys.kanaClearedLevels:
          data.kanaClearedLevels.map((v) => '$v').toList(),
      SaveKeys.kanaClearedRows: data.kanaClearedRows.map((v) => '$v').toList(),
      for (final entry in data.kanaRowLastCleared.entries)
        SaveKeys.rowLastClear(entry.key): entry.value.toIso8601String(),
      SaveKeys.kanaAttempts: jsonEncode(data.kanaAttempts),
      SaveKeys.kanaFirstTryCorrect: jsonEncode(data.kanaFirstTryCorrect),
      SaveKeys.kanaHintUses: jsonEncode(data.kanaHintUses),
      if (data.kanaCorrectAnswers.isNotEmpty)
        SaveKeys.kanaCorrectAnswers: jsonEncode(data.kanaCorrectAnswers),
      if (data.kanaWrongAnswers.isNotEmpty)
        SaveKeys.kanaWrongAnswers: jsonEncode(data.kanaWrongAnswers),
      for (final entry in data.lastCleared.entries)
        SaveKeys.lastClear('counting', entry.key):
            entry.value.toIso8601String(),
      for (final entry in data.shapeLastCleared.entries)
        SaveKeys.lastClear('shape', entry.key): entry.value.toIso8601String(),
      for (final entry in data.sortingLastCleared.entries)
        SaveKeys.lastClear('sorting', entry.key): entry.value.toIso8601String(),
      for (final entry in data.patternLastCleared.entries)
        SaveKeys.lastClear('pattern', entry.key): entry.value.toIso8601String(),
      for (final entry in data.kanaLastCleared.entries)
        SaveKeys.lastClear('kana', entry.key): entry.value.toIso8601String(),
    };
    return Map<String, Object>.unmodifiable(values);
  }

  List<String> encodeAudio(AudioSettings settings) => [
        if (settings.music) 'music',
        if (settings.effects) 'effects',
      ];

  AudioSettings _audio(Object? value) => value is List
      ? (music: value.contains('music'), effects: value.contains('effects'))
      : defaultAudioSettings;

  Map<OutfitSlot, Accessory> _outfit(Object? value) {
    if (value is! List) return {};
    final byName = {for (final item in Accessory.values) item.name: item};
    return {
      for (final name in value)
        if (byName[name] case final Accessory item) item.slot: item,
    };
  }

  Set<int> _levels(Object? value) => {
        for (final text in List<String>.from((value as List?) ?? const []))
          if (int.tryParse(text) case final int level) level,
      };
  Map<int, DateTime> _dates(Map<String, Object?> raw, List<int> indices,
          String Function(int) key) =>
      {
        for (final index in indices)
          if (DateTime.tryParse((raw[key(index)] as String?) ?? '')
              case final DateTime date)
            index: date,
      };
  Map<String, int> _kanaCounts(Object? value) {
    final raw = value as String?;
    if (raw == null) return {};
    try {
      final parsed = jsonDecode(raw);
      return {
        if (parsed is Map<String, dynamic>)
          for (final entry in parsed.entries)
            if (entry.value is int) entry.key: entry.value as int,
      };
    } catch (_) {
      return {};
    }
  }

  Map<String, int> _newKanaCounts(Object? value) => value is String
      ? Map.fromEntries(
          _kanaCounts(value).entries.where((entry) => entry.value >= 0))
      : {};
}
