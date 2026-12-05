import 'package:material_ui/material_ui.dart';

import '../../../../core/care/care_coordinator.dart';
import '../../../../services/growth_reaction.dart';
import '../../application/free_roaming_controller.dart';
import '../../room_layout.dart';

/// Keeps the gesture/character subtree stable while its room position changes.
class FreeRoamingPet extends StatefulWidget {
  const FreeRoamingPet({
    super.key,
    required this.layout,
    required this.friendship,
    required this.enabled,
    this.position = PetRoomPosition.roaming,
    this.centered = false,
    required this.coordinator,
    required this.builder,
  });

  final RoomLayout layout;
  final int friendship;
  final bool enabled;
  final bool centered;
  final PetRoomPosition position;
  final CareCoordinator? coordinator;
  final Widget Function((int, GrowthReaction)? motion, bool grounded) builder;

  @override
  State<FreeRoamingPet> createState() => _FreeRoamingPetState();
}

class _FreeRoamingPetState extends State<FreeRoamingPet>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _travel;
  FreeRoamingController? _roaming;
  RoamingMove? _currentMove;
  double _from = .5;
  final Set<int> _pointers = {};
  bool _resumed = true;
  bool _allowed = false;
  bool _configurePending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resumed = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _travel = AnimationController(vsync: this)
      ..addListener(_updatePosition)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _roaming?.arrive();
      });
    _attach();
  }

  void _attach() {
    final coordinator = widget.coordinator;
    if (coordinator == null) return;
    _roaming = FreeRoamingController(coordinator)..addListener(_syncTravel);
  }

  void _configure({bool afterBuild = false}) {
    _allowed = widget.enabled &&
        widget.position == PetRoomPosition.roaming &&
        _resumed &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) == true &&
        !MediaQuery.disableAnimationsOf(context);
    if (afterBuild) {
      if (!_allowed) _travel.stop();
      if (_configurePending) return;
      _configurePending = true;
      // Releasing a lease notifies HomeScreen. Do that after its build ends.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _configurePending = false;
        if (mounted) _applyConfiguration();
      });
    } else {
      _applyConfiguration();
    }
  }

  void _applyConfiguration() {
    _roaming?.configure(
      enabled: _allowed,
      friendship: widget.friendship,
      layout: widget.layout,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _configure(afterBuild: true);
  }

  @override
  void didUpdateWidget(covariant FreeRoamingPet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout.size != widget.layout.size) _travel.stop();
    if (oldWidget.coordinator != widget.coordinator) {
      _detach();
      _attach();
      _roaming?.setInteracting(_pointers.isNotEmpty);
    }
    _configure(afterBuild: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _configure();
  }

  void _updatePosition() {
    final move = _currentMove;
    if (move == null) return;
    final t = Curves.easeInOut.transform(_travel.value);
    _roaming?.position = _from + (move.targetX - _from) * t;
  }

  void _syncTravel() {
    final move = _roaming?.move;
    if (identical(move, _currentMove)) return;
    _travel.stop();
    _currentMove = move;
    if (move != null) {
      _from = _roaming!.position;
      _travel.duration = move.duration;
      _travel.forward(from: 0);
    }
  }

  void _pointerEnded(PointerEvent event) {
    _pointers.remove(event.pointer);
    _roaming?.setInteracting(_pointers.isNotEmpty);
  }

  void _detach() {
    _travel.stop();
    _currentMove = null;
    _roaming?.removeListener(_syncTravel);
    _roaming?.dispose();
    _roaming = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detach();
    _travel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_travel, if (_roaming != null) _roaming!]),
        builder: (_, __) => Positioned(
          key: const ValueKey('home-room-pet'),
          left: (widget.position != PetRoomPosition.roaming
                          ? widget.layout.pinnedPetX(widget.position)
                          : widget.centered
                              ? .5
                              : (_roaming?.position ?? .5))
                      .clamp(widget.layout.minPetX, widget.layout.maxPetX) *
                  widget.layout.size.width -
              widget.layout.petWidth / 2,
          bottom: widget.layout.petBottom,
          height: widget.layout.petHeight,
          width: widget.layout.petWidth,
          child: Listener(
            onPointerDown: (event) {
              _pointers.add(event.pointer);
              _roaming?.setInteracting(true);
            },
            onPointerUp: _pointerEnded,
            onPointerCancel: _pointerEnded,
            child:
                widget.builder(_roaming?.motion, _roaming?.isGrounded ?? false),
          ),
        ),
      );
}
