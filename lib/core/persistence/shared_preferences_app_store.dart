import 'package:shared_preferences/shared_preferences.dart';
import 'app_save_data.dart';
import 'app_store.dart';
import 'legacy_save_codec.dart';
import 'save_keys.dart';

/// Original preferences API and write order. Never clears/removes keys.
class SharedPreferencesAppStore implements AppStore {
  SharedPreferencesAppStore(
      {Future<SharedPreferences> Function()? getPreferences})
      : _getPreferences = getPreferences ?? SharedPreferences.getInstance;
  final Future<SharedPreferences> Function() _getPreferences;
  final LegacySaveCodec _codec = const LegacySaveCodec();

  @override
  Future<AppSaveData> load() async {
    final prefs = await _getPreferences();
    return _codec.decode({
      for (final key in SaveKeys.all) key: prefs.get(key),
      for (final key in SaveKeys.english) key: prefs.get(key),
      for (final key in SaveKeys.kanaHistory) key: prefs.get(key),
      for (final key in SaveKeys.expansion) key: prefs.get(key),
      SaveKeys.outfit: prefs.get(SaveKeys.outfit),
      SaveKeys.audio: prefs.get(SaveKeys.audio),
      SaveKeys.learningTelemetry: prefs.get(SaveKeys.learningTelemetry),
      SaveKeys.alternateFurniture: prefs.get(SaveKeys.alternateFurniture),
    });
  }

  @override
  Future<void> save(AppSaveData data) async {
    final prefs = await _getPreferences();
    final values = _codec.encode(data);
    // Keep old snapshots byte-compatible and still persist removing the last item.
    if (data.outfit.isEmpty && prefs.containsKey(SaveKeys.outfit)) {
      await prefs.setStringList(SaveKeys.outfit, const []);
    }
    if (!values.containsKey(SaveKeys.audio) &&
        prefs.containsKey(SaveKeys.audio)) {
      await prefs.setStringList(SaveKeys.audio, _codec.encodeAudio(data.audio));
    }
    final writes = {
      ...values,
      if (!values.containsKey(SaveKeys.placedExpansion) &&
          prefs.containsKey(SaveKeys.placedExpansion))
        SaveKeys.placedExpansion: const <String>[],
      if (!values.containsKey(SaveKeys.petRoomPosition) &&
          prefs.containsKey(SaveKeys.petRoomPosition))
        SaveKeys.petRoomPosition: 'roaming',
      if (!values.containsKey(SaveKeys.alternateFurniture) &&
          prefs.containsKey(SaveKeys.alternateFurniture))
        SaveKeys.alternateFurniture: const <String>[],
    };
    for (final entry in writes.entries) {
      final value = entry.value;
      // Keep the old sequential setters, including ignoring false results.
      if (value is int) {
        await prefs.setInt(entry.key, value);
      } else if (value is bool) {
        await prefs.setBool(entry.key, value);
      } else if (value is String) {
        await prefs.setString(entry.key, value);
      } else {
        await prefs.setStringList(entry.key, value as List<String>);
      }
    }
  }
}
