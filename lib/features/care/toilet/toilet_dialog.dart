import '../../../widgets/activity_surface.dart';
import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../widgets/fuwamaru.dart';

enum ToiletStep { sitting, flush, flushing, wash, washing, complete }

class ToiletDialog extends StatefulWidget {
  const ToiletDialog({super.key, required this.onCompleted});
  final bool Function() onCompleted;

  static const sittingDuration = Duration(milliseconds: 650);
  static const flushDuration = Duration(milliseconds: 850);
  static const washDuration = Duration(milliseconds: 1400);

  @override
  State<ToiletDialog> createState() => _ToiletDialogState();
}

class _ToiletDialogState extends State<ToiletDialog> {
  ToiletStep _step = ToiletStep.sitting;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(ToiletDialog.sittingDuration, () {
      if (mounted) setState(() => _step = ToiletStep.flush);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _flush() => _animate(
        ToiletStep.flush,
        ToiletStep.flushing,
        ToiletStep.wash,
        ToiletDialog.flushDuration,
      );

  void _wash() => _animate(
        ToiletStep.wash,
        ToiletStep.washing,
        ToiletStep.complete,
        ToiletDialog.washDuration,
      );

  void _animate(ToiletStep expected, ToiletStep active, ToiletStep next,
      Duration duration) {
    if (_step != expected) return;
    AudioScope.cue(
        context, expected == ToiletStep.flush ? SoundCue.flush : SoundCue.wash);
    setState(() => _step = active);
    _timer = Timer(duration, () {
      if (!mounted ||
          _step != active ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      if (next == ToiletStep.complete && !widget.onCompleted()) return;
      if (mounted) setState(() => _step = next);
    });
  }

  Widget _layer(String name) => Image.asset(
        'assets/toilet/$name.png',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );

  Widget _scene() => LayoutBuilder(builder: (context, constraints) {
        final side = constraints.maxWidth;
        final atSink = _step == ToiletStep.wash || _step == ToiletStep.washing;
        final flushReady = _step == ToiletStep.flush;
        final washReady = _step == ToiletStep.wash;
        return SizedBox.square(
          dimension: side,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ActivityBackdrop(washRoom: true, tint: Color(0xFFE9F4F3)),
              if (_step == ToiletStep.complete)
                const Center(child: Fuwamaru(mood: 'happy', effect: '✨'))
              else if (atSink) ...[
                _layer('fuwamaru_washing'),
                _layer('sink_faucet'),
                if (_step == ToiletStep.washing)
                  TweenAnimationBuilder<double>(
                    duration: ToiletDialog.washDuration,
                    tween: Tween(begin: 0, end: 1),
                    builder: (context, t, child) => Stack(
                      fit: StackFit.expand,
                      children: [
                        Transform.translate(
                          offset: Offset(0, math.sin(t * 20) * 4),
                          child: _layer('water_drops'),
                        ),
                        Transform.translate(
                          offset: Offset(math.sin(t * 24) * 7, 0),
                          child: _layer('soap_bubbles'),
                        ),
                      ],
                    ),
                  ),
              ] else ...[
                _layer('toilet'),
                _layer('fuwamaru_sitting'),
                if (_step != ToiletStep.sitting) _layer('flush_button'),
                if (_step == ToiletStep.flushing)
                  Positioned(
                    left: side * 0.37,
                    top: side * 0.68,
                    width: side * 0.20,
                    height: side * 0.10,
                    child: TweenAnimationBuilder<double>(
                      duration: ToiletDialog.flushDuration,
                      tween: Tween(begin: 0, end: 1),
                      builder: (context, t, child) => Opacity(
                        opacity: math.sin(t * math.pi),
                        child: Transform.rotate(
                          angle: t * 2 * math.pi,
                          child: child,
                        ),
                      ),
                      child: const Icon(Icons.water,
                          color: Color(0xFF2786B0), size: 38),
                    ),
                  ),
              ],
              if (flushReady || washReady)
                Align(
                  alignment: flushReady
                      ? const Alignment(0.41, -0.03)
                      : const Alignment(0.20, 0.35),
                  child: Semantics(
                    label: flushReady ? 'トイレのボタン' : 'じゃぐち',
                    button: true,
                    child: SizedBox.square(
                      dimension: 54,
                      child: InkResponse(
                        onTap: flushReady ? _flush : _wash,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xFF178298), width: 2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      });

  @override
  Widget build(BuildContext context) {
    final message = switch (_step) {
      ToiletStep.sitting => 'トイレに すわったよ',
      ToiletStep.flush => 'ボタンを おしてね',
      ToiletStep.flushing => 'おみずが ながれるよ',
      ToiletStep.wash => 'じゃぐちを タップしてね',
      ToiletStep.washing => 'あわで てを あらおう',
      ToiletStep.complete => 'じょうずに できたね！',
    };
    return ActivityDialog(
      palette: ActivityPalette.care,
      title: const Text('🚽 トイレと てあらい'),
      content: SizedBox(
        width: 330,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                  liveRegion: true,
                  child: Text(message, textAlign: TextAlign.center)),
              _scene(),
              if (_step == ToiletStep.flush || _step == ToiletStep.wash)
                FilledButton.icon(
                  style:
                      FilledButton.styleFrom(minimumSize: const Size(160, 56)),
                  onPressed: _step == ToiletStep.flush ? _flush : _wash,
                  icon: const Icon(Icons.water_drop_outlined),
                  label: Text(_step == ToiletStep.flush ? 'みずを ながす' : 'てを あらう'),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => Navigator.pop(context),
          child: const Text('おへやへ'),
        ),
      ],
    );
  }
}
