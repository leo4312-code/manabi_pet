import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../widgets/activity_surface.dart';
import '../../../widgets/fuwamaru.dart';
import 'nap_session.dart';

class NapScene extends StatefulWidget {
  const NapScene({super.key, required this.phase});

  final NapPhase phase;

  @override
  State<NapScene> createState() => _NapSceneState();
}

class _NapSceneState extends State<NapScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3300),
  );
  bool _reducedMotion = false;

  void _updateBreathing() {
    if (!_reducedMotion && widget.phase == NapPhase.sleeping) {
      if (!_breath.isAnimating) _breath.repeat();
    } else {
      _breath.reset();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    _updateBreathing();
  }

  @override
  void didUpdateWidget(covariant NapScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateBreathing();
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final awake = widget.phase == NapPhase.awake;
    final covered =
        widget.phase == NapPhase.tuckedIn || widget.phase == NapPhase.sleeping;
    final transition =
        _reducedMotion ? Duration.zero : const Duration(milliseconds: 450);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ActivityBackdrop(
          tint: Color(0xFFFDEED1),
          alignment: Alignment.bottomCenter,
        ),
        FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 320,
            height: 190,
            child: Stack(children: [
              Positioned(
                left: 21,
                bottom: 34,
                width: 121,
                height: 81,
                child: Image.asset('assets/care/nap_pillow.png',
                    excludeFromSemantics: true),
              ),
              if (!awake)
                Positioned(
                  left: 31,
                  bottom: 42,
                  width: 232,
                  height: 127,
                  child: AnimatedBuilder(
                    animation: _breath,
                    child: Image.asset('assets/care/nap_fuwamaru.png',
                        excludeFromSemantics: true),
                    builder: (context, child) => Transform.translate(
                      offset: Offset(0, -1.5 * sin(_breath.value * 2 * pi)),
                      child: child,
                    ),
                  ),
                )
              else
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 18, end: 0),
                    duration: transition,
                    curve: Curves.easeOutCubic,
                    child: const Center(
                      child:
                          Fuwamaru(mood: 'happy', effect: '✨', grounded: true),
                    ),
                    builder: (context, lift, child) => Transform.translate(
                      offset: Offset(0, lift),
                      child: child,
                    ),
                  ),
                ),
              AnimatedPositioned(
                duration: transition,
                curve: Curves.easeOutCubic,
                left: covered ? 143 : 181,
                bottom: covered ? 30 : 4,
                width: covered ? 149 : 116,
                height: covered ? 94 : 54,
                child: AnimatedBuilder(
                  animation: _breath,
                  child: Image.asset('assets/care/nap_duvet.png',
                      excludeFromSemantics: true),
                  builder: (context, child) => Transform.scale(
                    alignment: Alignment.bottomCenter,
                    scaleY: 1 + .012 * sin(_breath.value * 2 * pi),
                    child: child,
                  ),
                ),
              ),
              if (widget.phase == NapPhase.sleeping)
                Positioned(
                  left: 62,
                  top: 20,
                  child: AnimatedBuilder(
                    animation: _breath,
                    child: const ExcludeSemantics(
                      child: Text('Zzz',
                          style: TextStyle(
                              color: Color(0xFF8072A3), fontSize: 22)),
                    ),
                    builder: (context, child) => Opacity(
                      opacity: .75 + .2 * sin(_breath.value * 2 * pi),
                      child: child,
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ],
    );
  }
}
