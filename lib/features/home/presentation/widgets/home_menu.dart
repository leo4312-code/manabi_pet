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
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 16.0;
          const preferredWidth = 170.0;
          const minimumWideButton = 132.0;
          final available = constraints.maxWidth;
          final columns = available >= 6 * minimumWideButton + 5 * spacing
              ? 6
              : available >= 3 * minimumWideButton + 2 * spacing
                  ? 3
                  : 2;
          final buttonWidth = ((available - (columns - 1) * spacing) / columns)
              .clamp(0.0, preferredWidth);
          final compact = columns == 2;
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: spacing,
            runSpacing: compact ? 8 : 12,
            children: [
              _HomeMenuButton(
                  width: buttonWidth,
                  compact: compact,
                  emoji: '📚',
                  label: 'まなぶ',
                  action: onLearning,
                  color: const Color(0xFFFFD5A2),
                  ink: ink),
              _HomeMenuButton(
                  width: buttonWidth,
                  compact: compact,
                  emoji: '🍎',
                  label: 'おせわ',
                  action: onCare,
                  color: const Color(0xFFFFCFCF),
                  ink: ink),
              _HomeMenuButton(
                  width: buttonWidth,
                  compact: compact,
                  emoji: nap.emoji,
                  label: nap.label,
                  action: nap.open,
                  color: nap.color,
                  ink: ink,
                  enabled: nap.enabled),
              _HomeMenuButton(
                  width: buttonWidth,
                  compact: compact,
                  emoji: '🛍️',
                  label: 'おみせ',
                  action: onShop,
                  color: const Color(0xFFCEE9CF),
                  ink: ink),
              _HomeMenuButton(
                  width: buttonWidth,
                  compact: compact,
                  emoji: toys.emoji,
                  label: toys.label,
                  action: toys.open,
                  color: toys.color,
                  ink: ink,
                  enabled: toys.enabled),
              _HomeMenuButton(
                  width: buttonWidth,
                  compact: compact,
                  emoji: '🏡',
                  label: 'もようがえ',
                  action: onRoom,
                  color: const Color(0xFFFFE7B3),
                  ink: ink),
            ],
          );
        },
      );
}

class _HomeMenuButton extends StatelessWidget {
  const _HomeMenuButton({
    required this.width,
    required this.compact,
    required this.emoji,
    required this.label,
    required this.action,
    required this.color,
    required this.ink,
    this.enabled = true,
  });
  final double width;
  final bool compact;
  final String emoji;
  final String label;
  final VoidCallback action;
  final Color color;
  final Color ink;
  final bool enabled;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: compact ? 72 : 94,
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: ink,
              padding:
                  compact ? const EdgeInsets.symmetric(horizontal: 8) : null,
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
              Text(emoji, style: TextStyle(fontSize: compact ? 26 : 30)),
              Text(label,
                  style: TextStyle(
                      fontSize: compact ? 18 : 20,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
}
