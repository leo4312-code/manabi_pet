import 'package:material_ui/material_ui.dart';

import '../../core/application/app_controller.dart';
import '../../core/care/care_coordinator.dart';
import '../../services/growth_reaction.dart';

abstract interface class CareFeature {
  CareAction get action;
}

typedef CareReaction = CareLease? Function(
  String mood,
  String effect, {
  int durationMs,
  String heldItem,
  CareLease? lease,
});

typedef CareDialog = Future<void> Function(
    {required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible});

/// Provides a feature with the shared care protocol and presentation hooks.
class CareContext {
  const CareContext({
    required this.controller,
    required this.coordinator,
    required this.context,
    required this.canInteract,
    required this.isMounted,
    required this.isDisposing,
    required this.begin,
    required this.showDialog,
    required this.resetPresentation,
    required this.setMessage,
    required this.react,
    required this.jump,
    required this.animateReaction,
  });

  final AppController controller;
  final CareCoordinator coordinator;
  final BuildContext Function() context;
  final bool Function() canInteract;
  final bool Function() isMounted;
  final bool Function() isDisposing;
  final CareLease? Function(CareAction) begin;
  final CareDialog showDialog;
  final ValueChanged<String> resetPresentation;
  final ValueChanged<String> setMessage;
  final CareReaction react;
  final VoidCallback jump;
  final void Function(CareLease, GrowthReaction) animateReaction;

  bool canStart(CareAction action) =>
      canInteract() &&
      controller.entitlements.allowsCare(action.id) &&
      coordinator.canStart(action);

  /// Holds the lease until the route closes and closes the receipt on release.
  Future<void> runModal({
    required CareAction action,
    required String openingMessage,
    required Widget Function(CareLease lease, CareSession session) builder,
    required ValueChanged<bool> onClosed,
  }) =>
      runLeaseDialog(
        action: action,
        openingMessage: openingMessage,
        onClosed: onClosed,
        prepare: (lease) {
          final session = controller.beginCare(action.id);
          if (session == null) return null;
          lease.onRelease(() => controller.closeSession(session));
          return (_) => builder(lease, session);
        },
      );

  Future<void> runLeaseDialog({
    required CareAction action,
    required WidgetBuilder? Function(CareLease lease) prepare,
    required String openingMessage,
    ValueChanged<bool>? onClosed,
  }) async {
    if (!canStart(action)) return;
    final lease = begin(action);
    if (lease == null) return;
    final builder = prepare(lease);
    if (builder == null) {
      lease.cancel();
      return;
    }
    ModalRoute<dynamic>? route;
    lease.onRelease(() {
      if (!isDisposing() &&
          isMounted() &&
          route?.isCurrent == true &&
          (lease.endReason == CareEndReason.cancelled ||
              lease.endReason == CareEndReason.disposed)) {
        route?.navigator?.removeRoute(route!);
      }
    });
    resetPresentation(openingMessage);
    try {
      await showDialog(
        context: context(),
        barrierDismissible: false,
        builder: (context) {
          route = ModalRoute.of(context);
          return builder(context);
        },
      );
    } finally {
      if (lease.isCompleted) {
        lease.end();
      } else {
        lease.cancel();
      }
      if (isMounted() && coordinator.isLatestEnded(lease)) {
        onClosed?.call(lease.isCompleted);
      }
    }
  }
}

class CareShortcut {
  const CareShortcut({
    required this.emoji,
    required this.label,
    required this.color,
    required this.open,
    this.enabled = true,
  });

  final String emoji;
  final String label;
  final Color color;
  final VoidCallback open;
  final bool enabled;
}

class CareMenuButton extends StatelessWidget {
  const CareMenuButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 62,
        child: FilledButton.tonal(
          onPressed: onPressed,
          child: Text(label, style: const TextStyle(fontSize: 20)),
        ),
      );
}
