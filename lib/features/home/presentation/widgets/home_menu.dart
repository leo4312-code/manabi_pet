import 'package:material_ui/material_ui.dart';

/// Menu callbacks are owned by HomeScreen, not by this rendering widget.
class HomeMenu extends StatelessWidget {
  const HomeMenu({
    super.key,
    required this.ink,
    required this.onLearning,
    required this.onCare,
    required this.onNap,
    required this.onShop,
    required this.onToys,
    required this.onRoom,
    required this.napEnabled,
  });
  final Color ink;
  final VoidCallback onLearning;
  final VoidCallback onCare;
  final VoidCallback onNap;
  final VoidCallback onShop;
  final VoidCallback onToys;
  final VoidCallback onRoom;
  final bool napEnabled;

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
              emoji: '🌙',
              label: 'おひるね',
              action: onNap,
              color: const Color(0xFFE6DDF5),
              ink: ink,
              enabled: napEnabled),
          _HomeMenuButton(
              emoji: '🛍️',
              label: 'おみせ',
              action: onShop,
              color: const Color(0xFFCEE9CF),
              ink: ink),
          _HomeMenuButton(
              emoji: '⚽',
              label: 'あそぶ',
              action: onToys,
              color: const Color(0xFFDCD4FF),
              ink: ink),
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
          onPressed: enabled ? action : null,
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
