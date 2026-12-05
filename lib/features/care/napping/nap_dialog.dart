import '../../../core/application/app_controller.dart';
import '../../../widgets/activity_surface.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'nap_session.dart';
import '../../../widgets/fuwamaru.dart';

class NapDialog extends StatefulWidget {
  const NapDialog({super.key, required this.onCompleted, this.reactions});
  final void Function(String message) onCompleted;
  final NapWakeReactions? reactions;

  @override
  State<NapDialog> createState() => _NapDialogState();
}

class _NapDialogState extends State<NapDialog> {
  late final NapSession _session;
  late final Timer _dozeOff;

  @override
  void initState() {
    super.initState();
    _session = NapSession(widget.reactions);
    _dozeOff = Timer(NapSession.dozeOffDelay, () {
      if (mounted) setState(_session.fallAsleep);
    });
  }

  @override
  void dispose() {
    _dozeOff.cancel();
    super.dispose();
  }

  void _wake() {
    if (!_session.wake()) return;
    setState(() {});
    if (_session.claimCompletion()) {
      widget.onCompleted(_session.wakeMessage!);
    }
  }

  String get _label => switch (_session.phase) {
        NapPhase.sleepy => 'ねむい',
        NapPhase.sleeping => 'ねる',
        NapPhase.awake => 'おきる',
      };

  String get _message => switch (_session.phase) {
        NapPhase.sleepy => 'ふわぁ… ねむく なってきたよ',
        NapPhase.sleeping => 'すやすや… おきたら また あそぼうね！',
        NapPhase.awake => _session.wakeMessage!,
      };

  @override
  Widget build(BuildContext context) {
    final awake = _session.phase == NapPhase.awake;
    return ActivityDialog(
      palette: ActivityPalette.rest,
      title: const Text('🌙 ふわまるの おひるね'),
      content: SizedBox(
        width: 400,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Semantics(
            liveRegion: true,
            child: Text(_label,
                key: const ValueKey('nap-phase'),
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: SizedBox(
              height: 240,
              width: double.infinity,
              child: Stack(alignment: Alignment.center, children: [
                const Positioned.fill(
                    child: ActivityBackdrop(
                  tint: Color(0xFFFDEED1),
                  alignment: Alignment.bottomCenter,
                )),
                Positioned(
                  bottom: 5,
                  child: Container(
                    width: 230,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9D0EF),
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
                Fuwamaru(
                  mood: _session.mood,
                  effect: awake ? '✨' : '',
                ),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Text(_message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 14),
          if (awake)
            const Text('なかよし ＋${AppController.napFriendshipReward}！',
                style: TextStyle(fontSize: 20))
          else
            SizedBox(
              width: double.infinity,
              height: 60,
              child: FilledButton.tonal(
                key: const ValueKey('nap-wake-button'),
                onPressed: _session.phase == NapPhase.sleeping ? _wake : null,
                child: const Text('☀️ おこす', style: TextStyle(fontSize: 21)),
              ),
            ),
        ]),
      ),
      actions: [
        if (awake)
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('おへやへ'),
          )
        else
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('やめて おへやへ'),
          ),
      ],
    );
  }
}
