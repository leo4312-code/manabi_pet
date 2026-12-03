import 'package:audioplayers/audioplayers.dart';

import 'audio_settings.dart';

enum MusicTrack {
  home(.27),
  learning(.19);

  const MusicTrack(this.volume);
  final double volume;

  double volumeFor(bool ducked) => ducked ? volume * .15 : volume;
}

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
  shower,
  nap,
  dress,
  flush,
  wash,
}

abstract interface class AudioOutput {
  Future<void> startMusic(MusicTrack track, {required bool ducked});
  Future<void> setMusicDucked(MusicTrack track, bool ducked);
  Future<void> stopMusic();
  Future<void> playEffect(SoundCue cue);
  Future<void> stopEffects();
  Future<void> dispose();
}

class PlayerAudioOutput implements AudioOutput {
  AudioPlayer? _music;
  AudioPlayer? _effects;

  @override
  Future<void> startMusic(MusicTrack track, {required bool ducked}) async {
    final player = _music ??= AudioPlayer();
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(AssetSource('audio/music/${track.name}.wav'),
        volume: track.volumeFor(ducked));
  }

  @override
  Future<void> setMusicDucked(MusicTrack track, bool ducked) async =>
      _music?.setVolume(track.volumeFor(ducked));

  @override
  Future<void> stopMusic() async => _music?.stop();

  @override
  Future<void> playEffect(SoundCue cue) async {
    final player = _effects ??= AudioPlayer();
    await player.stop();
    await player.play(AssetSource('audio/effects/${cue.name}.wav'),
        volume: .48);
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

/// Owns one player per channel. Track changes and stopping cannot overtake a start.
class AudioService {
  AudioService({AudioOutput? output}) : _output = output ?? PlayerAudioOutput();

  static const _repeatWindow = Duration(milliseconds: 120);
  static const _maxMusicFailures = 2;
  final AudioOutput _output;
  final _clock = Stopwatch()..start();
  final _voiceSessions = <Object>{};
  AudioSettings _settings = defaultAudioSettings;
  MusicTrack? _scene;
  MusicTrack? _playing;
  bool _interacted = false;
  bool _foreground = true;
  bool _ducked = false;
  bool _disposed = false;
  bool _retryBlocked = false;
  int _musicFailures = 0;
  int _effectGeneration = 0;
  SoundCue? _lastEffect;
  Duration _lastEffectAt = Duration.zero;
  Future<void> _musicQueue = Future.value();
  Future<void> _effectQueue = Future.value();

  MusicTrack? get _wanted =>
      !_disposed && _interacted && _foreground && _settings.music
          ? _scene
          : null;

  void unlock() {
    if (_disposed) return;
    if (_interacted && !_retryBlocked) return;
    _interacted = true;
    if (_musicFailures >= _maxMusicFailures) return;
    _retryBlocked = false;
    _syncMusic();
  }

  void setScene(MusicTrack? scene) {
    if (_disposed || _scene == scene) return;
    _scene = scene;
    _resetMusicRetry();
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
    if (previous.music != settings.music) {
      _resetMusicRetry();
      _syncMusic();
    }
    if (previous.effects && !settings.effects) stopEffects();
  }

  /// Returns an idempotent release callback owned by the voice playback.
  void Function() beginVoice() {
    if (_disposed) return () {};
    final token = Object();
    _voiceSessions.add(token);
    if (_voiceSessions.length == 1) {
      stopEffects();
      _syncMusic();
    }
    return () {
      if (_voiceSessions.remove(token) &&
          _voiceSessions.isEmpty &&
          !_disposed) {
        _syncMusic();
      }
    };
  }

  Future<void> play(SoundCue cue) {
    if (_disposed ||
        !_interacted ||
        !_foreground ||
        !_settings.effects ||
        _voiceSessions.isNotEmpty) {
      return Future.value();
    }
    final now = _clock.elapsed;
    if (_lastEffect == cue && now - _lastEffectAt < _repeatWindow) {
      return Future.value();
    }
    _lastEffect = cue;
    _lastEffectAt = now;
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
    _lastEffect = null;
    _effectQueue =
        _effectQueue.then((_) => _ignoreFailure(_output.stopEffects));
  }

  void _resetMusicRetry() {
    _musicFailures = 0;
    _retryBlocked = false;
  }

  void _syncMusic() {
    _musicQueue = _musicQueue.then((_) async {
      final wanted = _wanted;
      final ducked = _voiceSessions.isNotEmpty;
      try {
        if (_playing != null && wanted != _playing) {
          await _output.stopMusic();
          _playing = null;
        }
        // The active route could have changed while waiting for stop.
        if (wanted == null || wanted != _wanted || _retryBlocked) return;
        if (_playing == null) {
          await _output.startMusic(wanted, ducked: ducked);
          _playing = wanted;
          _ducked = ducked;
          _resetMusicRetry();
        } else if (ducked != _ducked) {
          await _output.setMusicDucked(wanted, ducked);
          _ducked = ducked;
        }
      } catch (_) {
        if (wanted == _wanted && wanted != null) {
          _musicFailures++;
          _retryBlocked = true;
        }
      }
    });
  }

  Future<void> _ignoreFailure(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (_) {
      // Audio failures cannot block a game or a save.
    }
  }

  Future<void> settle() => Future.wait([_musicQueue, _effectQueue]);

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _clock.stop();
    _voiceSessions.clear();
    await settle();
    await _ignoreFailure(_output.dispose);
  }
}
