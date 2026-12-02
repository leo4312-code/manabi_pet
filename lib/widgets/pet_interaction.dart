import 'package:material_ui/material_ui.dart';

import '../services/petting_service.dart';

/// Pan and tap recognizers distinguish stroking from an ordinary tap.
class PetInteraction extends StatefulWidget {
  const PetInteraction({
    super.key,
    required this.child,
    required this.onTap,
    required this.onPet,
    required this.pettingEnabled,
  });

  final Widget child;
  final VoidCallback onTap;
  final VoidCallback onPet;
  final bool pettingEnabled;

  @override
  State<PetInteraction> createState() => _PetInteractionState();
}

class _PetInteractionState extends State<PetInteraction> {
  final _gesture = PettingGesture();
  final _clock = Stopwatch()..start();

  @override
  void didUpdateWidget(covariant PetInteraction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.pettingEnabled) _gesture.end();
  }

  @override
  void dispose() {
    _clock.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onPanStart: (_) => _gesture.begin(enabled: widget.pettingEnabled),
        onPanUpdate: (details) {
          if (_gesture.move(details.delta.distance,
              now: _clock.elapsed, enabled: widget.pettingEnabled)) {
            widget.onPet();
          }
        },
        onPanEnd: (_) => _gesture.end(),
        onPanCancel: _gesture.end,
        child: widget.child,
      );
}
