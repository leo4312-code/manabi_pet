import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/audio_scope.dart';

class EnglishAudioButton extends StatefulWidget {
  const EnglishAudioButton({super.key, required this.asset});

  final String? asset;

  @override
  State<EnglishAudioButton> createState() => _EnglishAudioButtonState();
}

class _EnglishAudioButtonState extends State<EnglishAudioButton> {
  AudioPlayer? _player;
  StreamSubscription<void>? _finished;
  Timer? _guard;
  VoidCallback? _releaseVoice;
  bool _failed = false;

  void _finish() {
    _guard?.cancel();
    _guard = null;
    unawaited(_finished?.cancel());
    _finished = null;
    _releaseVoice?.call();
    _releaseVoice = null;
    final player = _player;
    _player = null;
    if (player != null) {
      unawaited(player.dispose().catchError((Object _) {}));
    }
  }

  Future<void> _play() async {
    final asset = widget.asset;
    if (asset == null || _player != null) return;
    final player = AudioPlayer()..positionUpdater = null;
    setState(() {
      _player = player;
      _failed = false;
    });
    _releaseVoice = AudioScope.of(context)?.beginVoice();
    _finished = player.onPlayerComplete.listen((_) {
      if (mounted && identical(_player, player)) setState(_finish);
    }, onError: (Object _) => _fail(player));
    _guard = Timer(const Duration(seconds: 8), () {
      if (mounted && identical(_player, player)) setState(_finish);
    });
    try {
      await player.play(AssetSource(asset)).timeout(const Duration(seconds: 4));
    } catch (_) {
      _fail(player);
    }
  }

  void _fail(AudioPlayer player) {
    if (mounted && identical(_player, player)) {
      setState(() {
        _finish();
        _failed = true;
      });
    }
  }

  @override
  void dispose() {
    _finish();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.asset == null) {
      return const Text('もじを みて えらぼう');
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      FilledButton.tonalIcon(
        onPressed: _player == null ? _play : null,
        icon: const Icon(Icons.volume_up),
        label: Text(_player == null ? 'えいごを きく' : 'さいせいちゅう'),
      ),
      if (_failed) const Text('おとが でないよ。もじを みて つづけよう'),
    ]);
  }
}
