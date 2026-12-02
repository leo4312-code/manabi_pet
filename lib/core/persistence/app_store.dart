import 'app_save_data.dart';

/// Persistence boundary only; no UI, rewards or state ownership.
abstract interface class AppStore {
  Future<AppSaveData> load();
  Future<void> save(AppSaveData data);
}
