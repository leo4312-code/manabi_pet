import '../../../core/application/app_controller.dart';
import '../../../widgets/activity_surface.dart';
import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'bathing_session.dart';
import '../../../widgets/fuwamaru.dart';

class BathingDialog extends StatefulWidget {
  const BathingDialog({super.key, required this.onCompleted});
  final VoidCallback onCompleted;

  @override
  State<BathingDialog> createState() => _BathingDialogState();
}

class _BathingDialogState extends State<BathingDialog>
    with SingleTickerProviderStateMixin {
  final _session = BathingSession();
  late final AnimationController _shower;
  Offset? _towelPosition;

  @override
  void initState() {
    super.initState();
    _shower = AnimationController(
      vsync: this,
      duration: BathingSession.showerDuration,
    )..addListener(() {
        setState(() => _session.rinseTo(_shower.value));
      });
  }

  @override
  void dispose() {
    _shower.dispose();
    super.dispose();
  }

  void _stroke(DragUpdateDetails details, Size area) {
    if (!Rect.fromLTWH(0, 0, area.width, area.height)
        .contains(details.localPosition)) {
      return;
    }
    setState(() {
      if (_session.phase == BathingPhase.drying) {
        _towelPosition = details.localPosition;
      }
      _session.stroke(details.delta.distance);
    });
    if (_session.claimCompletion()) widget.onCompleted();
  }

  void _startShower() {
    if (!_session.startShower()) return;
    setState(() {});
    AudioScope.cue(context, SoundCue.shower);
    _shower.forward(from: 0);
  }

  String get _instruction => switch (_session.phase) {
        BathingPhase.washing => 'ふわまるを なぞって あわで あらおう！',
        BathingPhase.readyToRinse => 'あわ いっぱい！ シャワーで ながそう！',
        BathingPhase.rinsing => 'シャワーで あわを ながしているよ！',
        BathingPhase.drying => 'タオルで なぞって ふいてあげよう！',
        BathingPhase.complete => 'ぴかぴか！ おふろ きもちよかったよ！',
      };

  double get _progress => switch (_session.phase) {
        BathingPhase.washing => _session.washingProgress,
        BathingPhase.readyToRinse => 1,
        BathingPhase.rinsing => _session.rinsingProgress,
        BathingPhase.drying => _session.dryingProgress,
        BathingPhase.complete => 1,
      };

  @override
  Widget build(BuildContext context) {
    final complete = _session.phase == BathingPhase.complete;
    return ActivityDialog(
      palette: ActivityPalette.care,
      title: const Text('🛁 ふわまるの おふろ'),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Semantics(
            liveRegion: true,
            child: Text(_instruction,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 21)),
          ),
          const SizedBox(height: 14),
          Flexible(
            child: SizedBox(
              height: 280,
              width: double.infinity,
              child: LayoutBuilder(builder: (context, constraints) {
                final area = Size(constraints.maxWidth, constraints.maxHeight);
                return Semantics(
                  label: _session.phase == BathingPhase.drying
                      ? 'ふわまるを タオルで ふく'
                      : 'ふわまるを あわで あらう',
                  child: GestureDetector(
                    key: const ValueKey('bathing-touch-area'),
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (details) => _stroke(details, area),
                    onPanEnd: (_) => setState(() => _towelPosition = null),
                    onPanCancel: () => setState(() => _towelPosition = null),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F5FC),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Stack(alignment: Alignment.center, children: [
                        const Positioned.fill(
                            child: ActivityBackdrop(
                          washRoom: true,
                          tint: Color(0xFFFEEBCA),
                          alignment: Alignment.bottomCenter,
                        )),
                        _BathScene(phase: _session.phase),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              key: const ValueKey('bathing-effects'),
                              painter: BathingEffectsPainter(
                                foam: _session.foam,
                                shower: _session.phase == BathingPhase.rinsing,
                                showerProgress: _session.rinsingProgress,
                              ),
                            ),
                          ),
                        ),
                        if (_session.phase == BathingPhase.drying)
                          Positioned(
                            left: ((_towelPosition?.dx ?? area.width / 2) - 38)
                                .clamp(0.0, max(0.0, area.width - 76)),
                            top: ((_towelPosition?.dy ?? 205) - 22)
                                .clamp(0.0, max(0.0, area.height - 44)),
                            child: IgnorePointer(
                              child: Image.asset(
                                'assets/care/bath_towel.png',
                                key: const ValueKey('bathing-towel'),
                                width: 76,
                                height: 44,
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: _progress,
            minHeight: 12,
            semanticsLabel: _instruction,
          ),
          const SizedBox(height: 12),
          if (complete)
            const Text('なかよし ＋${AppController.bathFriendshipReward}！',
                style: TextStyle(fontSize: 20))
          else
            SizedBox(
              width: double.infinity,
              height: 60,
              child: FilledButton.tonal(
                onPressed: _session.phase == BathingPhase.readyToRinse
                    ? _startShower
                    : null,
                child:
                    const Text('🚿 シャワーを あびる', style: TextStyle(fontSize: 20)),
              ),
            ),
        ]),
      ),
      actions: [
        if (complete)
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

/// Use the same scale for the tub and character on narrow or shallow screens.
class _BathScene extends StatelessWidget {
  const _BathScene({required this.phase});

  final BathingPhase phase;

  @override
  Widget build(BuildContext context) {
    final inTub =
        phase != BathingPhase.drying && phase != BathingPhase.complete;
    const tub = Positioned(
      bottom: 4,
      left: 16,
      right: 16,
      height: 92,
      child: Image(
        key: ValueKey('bath-tub'),
        image: AssetImage('assets/care/bathtub.png'),
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        excludeFromSemantics: true,
      ),
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 310,
        height: 224,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            if (!inTub) tub,
            Positioned(
              top: 0,
              child: phase == BathingPhase.complete
                  ? const _BathCelebration()
                  : const Fuwamaru(),
            ),
            if (inTub) tub,
          ],
        ),
      ),
    );
  }
}

/// Scale the happy pose and its towel together on shallow displays.
class _BathCelebration extends StatelessWidget {
  const _BathCelebration();

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 250,
          height: 205,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Fuwamaru(mood: 'happy', effect: '✨', grounded: true),
              Positioned(
                top: 13,
                width: 115,
                height: 63,
                child: Image.asset(
                  'assets/care/bath_head_towel.png',
                  key: const ValueKey('bathing-head-towel'),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ],
          ),
        ),
      );
}

/// Bubbles surround the existing illustration; animated water washes them off.
class BathingEffectsPainter extends CustomPainter {
  const BathingEffectsPainter({
    required this.foam,
    required this.shower,
    required this.showerProgress,
  });
  final double foam;
  final bool shower;
  final double showerProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radiusX = min(size.width * 0.35, 112.0);
    final bubbles = (foam * 20).ceil();
    final fill = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final outline = Paint()
      ..color = const Color(0xFF89C9E4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < bubbles; i++) {
      final angle = i * 2 * pi / 20;
      final point = center + Offset(cos(angle) * radiusX, sin(angle) * 85);
      final radius = (13.0 + i % 4 * 3) * min(1.0, foam * 4);
      canvas.drawCircle(point, radius, fill);
      canvas.drawCircle(point, radius, outline);
      canvas.drawCircle(point + Offset(-radius * 0.25, -radius * 0.25),
          radius * 0.18, Paint()..color = Colors.white);
    }
    if (shower) {
      final water = Paint()
        ..color = const Color(0xFF47B4E8).withValues(alpha: 0.8)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 16; i++) {
        final x = center.dx - radiusX + (i % 8) * radiusX * 2 / 7;
        final y = ((showerProgress * 5 + i / 16) % 1) * size.height;
        canvas.drawLine(Offset(x, y), Offset(x - 3, y + 15), water);
      }
    }
  }

  @override
  bool shouldRepaint(covariant BathingEffectsPainter oldDelegate) =>
      foam != oldDelegate.foam ||
      shower != oldDelegate.shower ||
      showerProgress != oldDelegate.showerProgress;
}
