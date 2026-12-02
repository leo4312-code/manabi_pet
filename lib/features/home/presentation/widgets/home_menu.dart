import '../../../../core/audio/audio_service.dart';
import '../../../audio/audio_scope.dart';
import 'package:material_ui/material_ui.dart';

import '../../../care/care_feature.dart';

/// Presents home navigation and registered care shortcuts in the existing slots.
class HomeMenu extends StatelessWidget {
  const HomeMenu({
    super.key,
    required this.ink,
    required this.onLearning,
    required this.onCare,
    required this.nap,
    required this.onShop,
    required this.toys,
    required this.onRoom,
  });
  final Color ink;
  final VoidCallback onLearning;
  final VoidCallback onCare;
  final CareShortcut nap;
  final VoidCallback onShop;
  final CareShortcut toys;
  final VoidCallback onRoom;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          _HomeMenuButton(
              emoji: '📚',
              label: 'まなぶ',
              action: onLearning,
              color: const Color(0xFFFFD5A2),
              ink: ink),
          _HomeMenuButton(
              emoji: '🍎',
              label: 'おせわ',
              action: onCare,
              color: const Color(0xFFFFCFCF),
              ink: ink),
          _HomeMenuButton(
              emoji: nap.emoji,
              label: nap.label,
              action: nap.open,
              color: nap.color,
              ink: ink,
              enabled: nap.enabled),
          _HomeMenuButton(
              emoji: '🛍️',
              label: 'おみせ',
              action: onShop,
              color: const Color(0xFFCEE9CF),
              ink: ink),
          _HomeMenuButton(
              emoji: toys.emoji,
              label: toys.label,
              action: toys.open,
              color: toys.color,
              ink: ink,
              enabled: toys.enabled),
          _HomeMenuButton(
              emoji: '🏡',
              label: 'おへや',
              action: onRoom,
              color: const Color(0xFFFFE7B3),
              ink: ink),
        ],
      );
}

class _HomeMenuButton extends StatelessWidget {
  const _HomeMenuButton({
    required this.emoji,
    required this.label,
    required this.action,
    required this.color,
    required this.ink,
    this.enabled = true,
  });
  final String emoji;
  final String label;
  final VoidCallback action;
  final Color color;
  final Color ink;
  final bool enabled;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 170,
        height: 94,
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: ink,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24))),
          onPressed: enabled
              ? () {
                  AudioScope.cue(context, SoundCue.tap);
                  action();
                }
              : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 30)),
              Text(label,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
}
