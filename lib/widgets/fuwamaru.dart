import 'dart:math';
import 'package:material_ui/material_ui.dart';

// Food-specific illustrations keep the hands, snack and character aligned.
// All illustrations share a 724x724 transparent canvas.
class Fuwamaru extends StatefulWidget {
  const Fuwamaru(
      {super.key,
      this.mood = 'normal',
      this.effect = '',
      this.friendship = 0,
      this.heldItem = ''});
  final String mood;
  final String effect;
  final int friendship;
  final String heldItem;

  @override
  State<Fuwamaru> createState() => _FuwamaruState();
}

class _FuwamaruState extends State<Fuwamaru>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle;

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  String get _assetPath {
    if (widget.mood == 'eating') {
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
    switch (widget.mood) {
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
    return AnimatedBuilder(
      animation: _idle,
      builder: (context, child) {
        final bob = sin(_idle.value * 2 * pi) * 3.0;
        return Transform.translate(
          offset: Offset(0, bob),
          child: SizedBox(
            width: 250,
            height: 205,
            child: Stack(alignment: Alignment.center, children: [
              // Keep the source image fixed while displaying food-specific illustrations.
              Image.asset(
                _assetPath,
                width: 220,
                height: 195,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Text('ふわまるの がぞうが みつからないよ'),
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
                  child: widget.effect.isEmpty
                      ? const SizedBox(
                          key: ValueKey('none'), width: 48, height: 48)
                      : Text(widget.effect,
                          key: ValueKey(widget.effect),
                          style: const TextStyle(fontSize: 38)),
                ),
              ),
              if (widget.friendship >= 80 && widget.effect.isEmpty)
                const Positioned(
                    top: 12,
                    left: 4,
                    child: Text('✨', style: TextStyle(fontSize: 25))),
            ]),
          ),
        );
      },
    );
  }
}
