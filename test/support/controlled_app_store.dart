import 'dart:async';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/app_store.dart';

/// Each write is explicitly acknowledged or failed by the test.
class ControlledAppStore implements AppStore {
  ControlledAppStore(this.data);
  AppSaveData data;
  final List<AppSaveData> started = [];
  final List<AppSaveData> completed = [];
  final List<Completer<void>> acknowledgements = [];

  @override
  Future<AppSaveData> load() async => data;

  @override
  Future<void> save(AppSaveData snapshot) async {
    started.add(snapshot);
    final ack = Completer<void>();
    acknowledgements.add(ack);
    await ack.future;
    data = snapshot;
    completed.add(snapshot);
  }
}

Future<void> drainMicrotasks() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.value();
  }
}
