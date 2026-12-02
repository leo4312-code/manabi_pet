import 'dart:convert';
import 'dart:io';

Map<String, Object> legacyFixture(String name, String suffix) =>
    Map<String, Object>.from(jsonDecode(
        File('test/fixtures/persistence/${name}_$suffix.json')
            .readAsStringSync()) as Map);

Map<String, Object?> legacyInitialState(String name) =>
    Map<String, Object?>.from(jsonDecode(
        File('test/fixtures/persistence/${name}_initial_state.json')
            .readAsStringSync()) as Map);
