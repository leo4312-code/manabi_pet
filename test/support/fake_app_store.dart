import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/app_store.dart';

/// Test-only persistence. It never accesses preferences or owns screen state.
class FakeAppStore implements AppStore {
  FakeAppStore(this.data, {this.loadResult, this.saveAck});
  AppSaveData data;
  final Future<AppSaveData>? loadResult;
  final Future<void>? saveAck;
  int loadCalls = 0;
  final List<AppSaveData> saves = [];

  @override
  Future<AppSaveData> load() async {
    loadCalls++;
    return loadResult == null ? data : await loadResult!;
  }

  @override
  Future<void> save(AppSaveData snapshot) async {
    saves.add(snapshot);
    data = snapshot;
    if (saveAck != null) await saveAck;
  }
}
