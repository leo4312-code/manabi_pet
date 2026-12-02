import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/core/persistence/legacy_save_codec.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/inspect_save_data.dart';
import 'support/legacy_persistence_fixtures.dart';

void main() {
  const codec = LegacySaveCodec();
  for (final name in ['empty', 'full', 'partial']) {
    test('store loads $name without any write or deletion', () async {
      final input = legacyFixture(name, 'input');
      SharedPreferences.setMockInitialValues(input);
      final data = await SharedPreferencesAppStore().load();
      expect(inspectSaveData(data), legacyInitialState(name));
      final prefs = await SharedPreferences.getInstance();
      expect({for (final key in prefs.getKeys()) key: prefs.get(key)}, input);
    });
    test('store writes $name in the exact old format and restores it',
        () async {
      final input = legacyFixture(name, 'input');
      SharedPreferences.setMockInitialValues(input);
      final store = SharedPreferencesAppStore();
      final data = await store.load();
      await store.save(data);
      final prefs = await SharedPreferences.getInstance();
      final raw = {for (final key in prefs.getKeys()) key: prefs.get(key)};
      final expected = legacyFixture(name, 'after_tap')
        ..['friendship'] = data.friendship;
      expect(raw, expected);
      expect(inspectSaveData(await store.load()), legacyInitialState(name));
      expect(inspectSaveData(codec.decode(raw)), legacyInitialState(name));
    });
  }

  test('setter insertion order matches the old empty-store writer', () async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferencesAppStore().save(AppSaveData());
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().toList(),
        legacyFixture('empty', 'after_tap').keys.toList());
  });

  test('null optional values do not remove previously stored or unknown keys',
      () async {
    SharedPreferences.setMockInitialValues({
      'v10_latest_topic': '旧分野',
      'v10_latest_activity': 'invalid',
      'last_clear_1': 'invalid',
      'custom_key': 6.7,
    });
    await SharedPreferencesAppStore().save(AppSaveData());
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('v10_latest_topic'), '旧分野');
    expect(prefs.getString('v10_latest_activity'), 'invalid');
    expect(prefs.getString('last_clear_1'), 'invalid');
    expect(prefs.getDouble('custom_key'), 6.7);
  });

  test('preferences acquisition failures propagate without fallback writes',
      () async {
    SharedPreferences.setMockInitialValues({'coins': 9});
    final failure = StateError('backend unavailable');
    final store =
        SharedPreferencesAppStore(getPreferences: () => Future.error(failure));
    await expectLater(store.load(), throwsA(same(failure)));
    await expectLater(store.save(AppSaveData()), throwsA(same(failure)));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'coins'});
    expect(prefs.getInt('coins'), 9);
  });

  test('preferences are acquired once at each existing load/save call',
      () async {
    SharedPreferences.setMockInitialValues({});
    var calls = 0;
    final store = SharedPreferencesAppStore(getPreferences: () {
      calls++;
      return SharedPreferences.getInstance();
    });
    final data = await store.load();
    expect(calls, 1);
    await store.save(data);
    expect(calls, 2);
  });
}
