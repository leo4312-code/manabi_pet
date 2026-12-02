import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'audio_settings.dart';

enum SoundCue {
  tap,
  success,
  error,
  coin,
  purchase,
  eat,
  toy,
  petting,
  bath,
  nap,
  dress,
  flush,
  wash,
}

abstract interface class AudioOutput {
  Future<void> startMusic();
  Future<void> stopMusic();
  Future<void> playEffect(SoundCue cue);
  Future<void> stopEffects();
  Future<void> dispose();
}

class PlayerAudioOutput implements AudioOutput {
  AudioPlayer? _music;
  AudioPlayer? _effects;

  @override
  Future<void> startMusic() async {
    final player = _music ??= AudioPlayer();
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(AssetSource('audio/music/home.wav'), volume: .32);
  }

  @override
  Future<void> stopMusic() async => _music?.stop();

  @override
  Future<void> playEffect(SoundCue cue) async {
    final player = _effects ??= AudioPlayer();
    await player.stop();
    await player.play(AssetSource('audio/effects/${cue.name}.wav'),
        volume: .55);
  }

  @override
  Future<void> stopEffects() async => _effects?.stop();

  @override
  Future<void> dispose() async {
    try {
      await _music?.dispose();
    } finally {
      await _effects?.dispose();
    }
  }
}

/// Serializes changes per player so a delayed start cannot outlive mute or exit.
class AudioService {
  AudioService({AudioOutput? output}) : _output = output ?? PlayerAudioOutput();

  final AudioOutput _output;
  AudioSettings _settings = defaultAudioSettings;
  bool _interacted = false;
  bool _home = false;
  bool _foreground = true;
  bool _musicPlaying = false;
  bool _disposed = false;
  int _effectGeneration = 0;
  Future<void> _musicQueue = Future.value();
  Future<void> _effectQueue = Future.value();

  bool get _wantsMusic =>
      !_disposed && _interacted && _home && _foreground && _settings.music;

  void unlock() {
    if (_disposed) return;
    _interacted = true;
    _syncMusic();
  }

  void setHomeVisible(bool visible) {
    if (_disposed || _home == visible) return;
    _home = visible;
    _syncMusic();
  }

  void setForeground(bool foreground) {
    if (_disposed || _foreground == foreground) return;
    _foreground = foreground;
    _syncMusic();
    if (!foreground) stopEffects();
  }

  void configure(AudioSettings settings) {
    if (_disposed || _settings == settings) return;
    final previous = _settings;
    _settings = settings;
    if (previous.music != settings.music) _syncMusic();
    if (previous.effects && !settings.effects) stopEffects();
  }

  Future<void> play(SoundCue cue) {
    if (_disposed || !_foreground || !_settings.effects) return Future.value();
    final generation = ++_effectGeneration;
    return _effectQueue = _effectQueue.then((_) async {
      if (_disposed || !_settings.effects || generation != _effectGeneration) {
        return;
      }
      await _ignoreFailure(() => _output.playEffect(cue));
    });
  }

  void stopEffects() {
    if (_disposed) return;
    _effectGeneration++;
    _effectQueue =
        _effectQueue.then((_) => _ignoreFailure(_output.stopEffects));
  }

  void _syncMusic() {
    _musicQueue = _musicQueue.then((_) async {
      final wanted = _wantsMusic;
      if (wanted == _musicPlaying) return;
      await _ignoreFailure(() async {
        if (wanted) {
          await _output.startMusic();
        } else {
          await _output.stopMusic();
        }
        _musicPlaying = wanted;
      });
    });
  }

  // Playback errors should never block a game or a save. A later gesture retries.
  Future<void> _ignoreFailure(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (_) {}
  }

  Future<void> settle() => Future.wait([_musicQueue, _effectQueue]);

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await settle();
    await _ignoreFailure(_output.dispose);
  }
}
