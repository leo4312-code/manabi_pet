import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../core/model/outfit.dart';
import '../features/care/dressing/art.dart';
import '../services/growth_reaction.dart';
import 'growth_motion.dart';
import 'sleeping_face.dart';

// Food-specific illustrations keep the hands, snack and character aligned.
// All illustrations share a 724x724 transparent canvas.
class Fuwamaru extends StatefulWidget {
  const Fuwamaru(
      {super.key,
      this.mood = 'normal',
      this.effect = '',
      this.friendship = 0,
      this.outfit = const {},
      this.heldItem = '',
      this.grounded = false,
      this.growthMotion});
  final String mood;
  final String effect;
  final int friendship;
  final String heldItem;
  final (int, GrowthReaction)? growthMotion;
  final bool grounded;
  final Map<OutfitSlot, Accessory> outfit;

  @override
  State<Fuwamaru> createState() => _FuwamaruState();
}

class _FuwamaruState extends State<Fuwamaru> with TickerProviderStateMixin {
  late final AnimationController _idle;
  late final AnimationController _growth;
  late final Listenable _animation;

  void _updateGrowth() {
    final motion = widget.growthMotion;
    if (motion == null) {
      _growth.stop();
    } else {
      _growth.duration = motion.$2.duration;
      _growth.forward(from: 0);
    }
  }

  Duration get _idleDuration => Duration(
      milliseconds: widget.mood == 'sleeping'
          ? 5200
          : widget.mood == 'sleepy'
              ? 3600
              : 2800);

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(
      vsync: this,
      duration: _idleDuration,
    );
    _growth = AnimationController(vsync: this);
    _animation = Listenable.merge([_idle, _growth]);
    _updateIdle();
    _updateGrowth();
  }

  @override
  void didUpdateWidget(covariant Fuwamaru oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.growthMotion != oldWidget.growthMotion) _updateGrowth();
    if (widget.grounded != oldWidget.grounded ||
        _idle.duration != _idleDuration) {
      _updateIdle();
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    _growth.dispose();
    super.dispose();
  }

  void _updateIdle() {
    if (widget.grounded) {
      _idle.stop();
    } else {
      _idle.duration = _idleDuration;
      _idle.repeat();
    }
  }

  String _assetPath(String mood) {
    if (mood == 'eating') {
      switch (widget.heldItem) {
        case 'apple':
          return 'assets/characters/fuwamaru_eating_apple.png';
        case 'strawberry':
          return 'assets/characters/fuwamaru_eating_strawberry.png';
        case 'cake':
          return 'assets/characters/fuwamaru_eating_cake.png';
        default:
          // Compatible with older calls without heldItem.
          return 'assets/characters/fuwamaru_eating.png';
      }
    }
    switch (mood) {
      case 'happy':
        return 'assets/characters/fuwamaru_happy.png';
      case 'shy':
        return 'assets/characters/fuwamaru_shy.png';
      case 'surprised':
        return 'assets/characters/fuwamaru_surprised.png';
      case 'thinking':
        return 'assets/characters/fuwamaru_thinking.png';
      default:
        return 'assets/characters/fuwamaru_normal.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final sleeping = widget.mood == 'sleeping';
    final motion = MediaQuery.disableAnimationsOf(context)
        ? null
        : widget.growthMotion?.$2;
    final mood = motion == GrowthReaction.joy ? 'happy' : widget.mood;
    final displayEffect = sleeping ? 'Zzz' : widget.effect;
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final bob = widget.grounded
            ? 0.0
            : sin(_idle.value * 2 * pi) * (sleeping ? 2.0 : 3.0);
        final art = SizedBox(
          width: 250,
          height: 205,
          child: Stack(alignment: Alignment.center, children: [
            // Keep the source image fixed while displaying food-specific illustrations.
            Image.asset(
              _assetPath(mood),
              width: 220,
              height: 195,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Text('ふわまるの がぞうが みつからないよ'),
              ),
            ),
            if (supportsOutfit(mood))
              for (final slot in outfitDrawOrder)
                if (widget.outfit[slot] case final Accessory item)
                  IgnorePointer(
                    child: Transform.scale(
                      scale: accessoryScale,
                      child: Image.asset(
                        accessoryAsset(item),
                        width: 220,
                        height: 195,
                        fit: BoxFit.contain,
                        gaplessPlayback: false,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
            if (sleeping)
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: ValueKey('sleeping-eyelids'),
                    painter: SleepingFacePainter(),
                  ),
                ),
              ),
            Positioned(
              top: 5,
              right: 3,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: child,
                ),
                child: displayEffect.isEmpty
                    ? const SizedBox(
                        key: ValueKey('none'), width: 48, height: 48)
                    : Text(displayEffect,
                        key: ValueKey(displayEffect),
                        style: TextStyle(
                            fontSize: sleeping ? 28 : 38,
                            color: sleeping ? const Color(0xFF8072A3) : null)),
              ),
            ),
            if (!sleeping && widget.friendship >= 80 && widget.effect.isEmpty)
              const Positioned(
                  top: 12,
                  left: 4,
                  child: Text('✨', style: TextStyle(fontSize: 25))),
          ]),
        );
        return Transform.translate(
          offset: Offset(0, bob),
          child: motion == null
              ? art
              : paintGrowthMotion(motion, _growth.value, art),
        );
      },
    );
  }
}
