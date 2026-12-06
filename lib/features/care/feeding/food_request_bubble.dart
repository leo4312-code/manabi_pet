import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/application/app_controller.dart';
import '../../../core/model/food_request.dart';

/// Offers an optional request while the room is idle. Existing requests wait
/// silently during care and do not expire.
class FoodRequestBubble extends StatefulWidget {
  const FoodRequestBubble({
    super.key,
    required this.controller,
    required this.visible,
    required this.isCareIdle,
    required this.child,
  });

  static const firstOfferDelay = Duration(seconds: 45);
  static const cooldown = Duration(seconds: 90);
  static const busyRetry = Duration(seconds: 5);

  final AppController controller;
  final bool visible;
  final bool Function() isCareIdle;
  final Widget child;

  @override
  State<FoodRequestBubble> createState() => _FoodRequestBubbleState();
}

class _FoodRequestBubbleState extends State<FoodRequestBubble> {
  final _random = Random();
  Timer? _timer;
  FoodRequest? _previous;
  FoodRequest? _request;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(covariant FoodRequestBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_requestChanged);
      _previous = null;
      _attach();
    }
  }

  void _attach() {
    _request = widget.controller.foodRequest;
    widget.controller.addListener(_requestChanged);
    _schedule(FoodRequestBubble.firstOfferDelay);
  }

  void _requestChanged() {
    final request = widget.controller.foodRequest;
    if (request == _request) return;
    if (_request != null) _previous = _request;
    setState(() => _request = request);
    _schedule(FoodRequestBubble.cooldown);
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = _request == null ? Timer(delay, _offer) : null;
  }

  void _offer() {
    if (widget.controller.isDisposed) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!widget.visible ||
        !widget.isCareIdle() ||
        ModalRoute.of(context)?.isCurrent != true ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      _schedule(FoodRequestBubble.busyRetry);
      return;
    }
    final candidates =
        FoodRequest.values.where((food) => food != _previous).toList();
    widget.controller
        .requestFood(candidates[_random.nextInt(candidates.length)]);
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_requestChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final request = _request;
    if (!widget.visible || request == null || !widget.isCareIdle()) {
      return widget.child;
    }
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('food-request-bubble'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF3),
          border: Border.all(color: const Color(0xFFB5D5DC)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          request.prompt,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 17,
            color: Color(0xFF645351),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
