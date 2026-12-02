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
    return _codec.decode({for (final key in SaveKeys.all) key: prefs.get(key)});
  }

  @override
  Future<void> save(AppSaveData data) async {
    final prefs = await _getPreferences();
    for (final entry in _codec.encode(data).entries) {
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
