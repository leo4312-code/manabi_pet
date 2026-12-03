import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/audio/audio_service.dart';
import 'package:manabi_pet/core/audio/audio_settings.dart';
import 'package:manabi_pet/core/persistence/save_keys.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingOutput implements AudioOutput {
  final calls = <String>[];

  @override
  Future<void> startMusic(MusicTrack track, {required bool ducked}) async =>
      calls.add('start:${track.name}:$ducked');
  @override
  Future<void> setMusicDucked(MusicTrack track, bool ducked) async =>
      calls.add('duck:${track.name}:$ducked');
  @override
  Future<void> stopMusic() async => calls.add('stopMusic');
  @override
  Future<void> playEffect(SoundCue cue) async => calls.add(cue.name);
  @override
  Future<void> stopEffects() async => calls.add('stopEffects');
  @override
  Future<void> dispose() async => calls.add('dispose');
}

class _BlockedOutput extends _RecordingOutput {
  int attempts = 0;

  @override
  Future<void> startMusic(MusicTrack track, {required bool ducked}) async {
    attempts++;
    throw StateError('Autoplay blocked');
  }
}

void main() {
  test('new preferences preserve legacy saves and restore independent toggles',
      () async {
    SharedPreferences.setMockInitialValues({SaveKeys.coins: 27});
    final store = SharedPreferencesAppStore();
    final original = AppController(store);
    await original.initialize();
    expect(original.state.audio, defaultAudioSettings);
    expect(original.state.coins, 27);
    expect((await SharedPreferences.getInstance()).containsKey(SaveKeys.audio),
        isFalse);
    original.setAudioSettings((music: true, effects: false));
    await original.flush();
    original.dispose();

    final reopened = AppController(store);
    await reopened.initialize();
    expect(reopened.state.audio, (music: true, effects: false));
    expect(reopened.state.coins, 27);
    reopened.setAudioSettings((music: false, effects: true));
    await reopened.flush();
    expect((await store.load()).audio, (music: false, effects: true));
    reopened.setAudioSettings((music: false, effects: false));
    await reopened.flush();
    expect((await store.load()).audio, (music: false, effects: false));
    reopened.setAudioSettings(defaultAudioSettings);
    await reopened.flush();
    expect((await store.load()).audio, defaultAudioSettings);
    reopened.dispose();
  });

  test('old explicit mute remains off with the new defaults', () async {
    SharedPreferences.setMockInitialValues({SaveKeys.audio: <String>[]});
    expect((await SharedPreferencesAppStore().load()).audio,
        (music: false, effects: false));
  });

  test('BGM needs a gesture and stops on route, lifecycle and mute changes',
      () async {
    final output = _RecordingOutput();
    final service = AudioService(output: output);
    service.configure((music: true, effects: true));
    service.setScene(MusicTrack.home);
    await service.settle();
    expect(output.calls, isEmpty);
    service.unlock();
    await service.settle();
    expect(output.calls, ['start:home:false']);

    service.setScene(null);
    await service.settle();
    expect(output.calls.last, 'stopMusic');
    await service.play(SoundCue.success);
    expect(output.calls.last, 'success');
    service.setScene(MusicTrack.home);
    await service.settle();
    expect(output.calls.last, 'start:home:false');

    service.setForeground(false);
    await service.settle();
    expect(output.calls, containsAllInOrder(['start:home:false', 'stopMusic']));
    await service.play(SoundCue.coin);
    expect(output.calls, isNot(contains('coin')));
    service.setForeground(true);
    await service.settle();
    expect(output.calls.last, 'start:home:false');
    service.configure((music: false, effects: false));
    await service.settle();
    expect(output.calls.where((event) => event == 'stopMusic'), hasLength(3));
    await service.play(SoundCue.tap);
    expect(output.calls, isNot(contains('tap')));
    await service.dispose();
    expect(output.calls.last, 'dispose');
  });

  test('route switches stop the previous player and speech ducks the new track',
      () async {
    final output = _RecordingOutput();
    final service = AudioService(output: output);
    service.setScene(MusicTrack.home);
    service.unlock();
    await service.settle();

    service.setScene(null);
    service.setScene(MusicTrack.learning);
    await service.settle();
    expect(output.calls,
        ['start:home:false', 'stopMusic', 'start:learning:false']);

    await Future.wait(List.generate(12, (_) => service.play(SoundCue.tap)));
    expect(output.calls.where((call) => call == 'tap'), hasLength(1));
    final release = service.beginVoice();
    await service.settle();
    await service.play(SoundCue.error);
    expect(output.calls,
        containsAllInOrder(['stopEffects', 'duck:learning:true']));
    expect(output.calls, isNot(contains('error')));
    release();
    release();
    await service.settle();
    expect(output.calls.where((call) => call == 'duck:learning:false'),
        hasLength(1));

    service.setScene(null);
    await service.settle();
    expect(output.calls.last, 'stopMusic');
    await service.dispose();
  });

  test('autoplay failure retries only on gestures and stays bounded', () async {
    final output = _BlockedOutput();
    final service = AudioService(output: output);
    service.setScene(MusicTrack.home);
    service.unlock();
    await service.settle();
    expect(output.attempts, 1);
    service.setForeground(false);
    service.setForeground(true);
    await service.settle();
    expect(output.attempts, 1);
    service.unlock();
    await service.settle();
    for (var i = 0; i < 5; i++) {
      service.unlock();
    }
    await service.settle();
    expect(output.attempts, 2);
    service.setScene(MusicTrack.learning);
    await service.settle();
    expect(output.attempts, 3);
    await service.dispose();
  });

  testWidgets('bundles every WAV and the room background', (tester) async {
    await tester.runAsync(() async {
      for (final path in [
        'assets/audio/music/home.wav',
        'assets/audio/music/learning.wav',
        for (final cue in SoundCue.values)
          'assets/audio/effects/${cue.name}.wav',
      ]) {
        final data = await rootBundle.load(path);
        expect(data.getUint32(0), 0x52494646, reason: path);
        expect(data.getUint32(8), 0x57415645, reason: path);
      }
      final room = await rootBundle.load('assets/backgrounds/home_room.jpg');
      expect(room.getUint16(0), 0xffd8);
    });
  });

  testWidgets('narrow room retains pet, furniture and settings interaction',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({
      SaveKeys.hasLamp: true,
      SaveKeys.lampPlaced: true,
      SaveKeys.hasRug: true,
      SaveKeys.rugPlaced: true,
    });
    final output = _RecordingOutput();
    final service = AudioService(output: output);
    await tester.pumpWidget(ManabiPetApp(audioService: service));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final room = tester.widgetList<Container>(find.byType(Container)).where(
          (widget) =>
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).image?.image ==
                  const AssetImage('assets/backgrounds/home_room.jpg'),
        );
    expect(tester.takeException(), isNull, reason: 'initial room');
    expect(room, hasLength(1));
    expect(find.byType(Fuwamaru), findsOneWidget);
    expect(find.byKey(const ValueKey('home-room-lamp')), findsOneWidget);
    await tester.longPress(find.text('🔒 おとな'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull, reason: 'parent report');
    await tester.tap(find.text('音の設定'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull, reason: 'audio settings');
    output.calls.clear();
    await tester.tap(find.widgetWithText(SwitchListTile, 'BGM'));
    await tester.tap(find.widgetWithText(SwitchListTile, '効果音'));
    await tester.pump();
    await tester.tap(find.widgetWithText(SwitchListTile, 'BGM'));
    await tester.tap(find.widgetWithText(SwitchListTile, '効果音'));
    await tester.pump();
    expect(output.calls, isNot(contains('start:home:false')));
    await tester.tap(find.text('もどる').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final report = find.byType(AlertDialog);
    expect(report, findsOneWidget);
    final close =
        find.descendant(of: report, matching: find.byType(TextButton)).last;
    await tester.tap(close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull, reason: 'return to room');
    expect(output.calls, contains('start:home:false'));
    final menu = find.text('まなぶ');
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(output.calls,
        containsAll(['tap', 'stopMusic', 'start:learning:false']));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.dispose();
  });
}
