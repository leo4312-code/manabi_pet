import 'package:material_ui/material_ui.dart';

enum ActivityPalette {
  learning(Color(0xFFE1EFEA), Color(0xFF28594F)),
  care(Color(0xFFE4EEF8), Color(0xFF365674)),
  rest(Color(0xFFEEE7F6), Color(0xFF584773)),
  shop(Color(0xFFF9E9D2), Color(0xFF754F2C));

  const ActivityPalette(this.tint, this.ink);
  final Color tint;
  final Color ink;
}

class ActivityDialog extends StatelessWidget {
  const ActivityDialog({
    super.key,
    required this.palette,
    required this.title,
    required this.content,
    required this.actions,
    this.headerArt,
  });

  final ActivityPalette palette;
  final Widget title;
  final Widget content;
  final List<Widget> actions;
  final String? headerArt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 48),
            backgroundColor: Color.lerp(palette.tint, palette.ink, 0.10),
            foregroundColor: palette.ink,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            minimumSize: const Size(64, 48),
            foregroundColor: palette.ink,
          ),
        ),
      ),
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: palette.tint, width: 2),
        ),
        backgroundColor: const Color(0xFFFFFBF4),
        titlePadding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        title: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: palette.tint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: palette.ink,
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
            child: Row(
              children: [
                Expanded(child: title),
                if (headerArt case final asset?) ...[
                  const SizedBox(width: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(asset,
                        width: 76,
                        height: 38,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true),
                  ),
                ],
              ],
            ),
          ),
        ),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        content: content,
        actionsPadding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        actions: actions,
      ),
    );
  }
}

/// A decorative layer only. The scene's foreground keeps its own layout and
/// hit targets. The full room stays visible inside wide and narrow stages.
class ActivityBackdrop extends StatelessWidget {
  const ActivityBackdrop({
    super.key,
    this.washRoom = false,
    this.tint = const Color(0xFFFFF3DF),
    this.alignment = Alignment.center,
  });

  final bool washRoom;
  final Color tint;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: ColoredBox(
            color: tint,
            child: Image.asset(
              washRoom
                  ? 'assets/backgrounds/wash_room.jpg'
                  : 'assets/backgrounds/home_room.jpg',
              alignment: alignment,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
        ),
      );
}
