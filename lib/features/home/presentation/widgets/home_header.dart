import 'package:material_ui/material_ui.dart';

/// Header presentation only; the caller supplies values and the report action.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.coins,
    required this.apples,
    required this.friendship,
    required this.friendshipLabel,
    required this.ink,
    required this.onParentReport,
  });
  final int coins;
  final int apples;
  final int friendship;
  final String friendshipLabel;
  final Color ink;
  final VoidCallback onParentReport;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 560;
          final title = Text('まなびペット',
              style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.bold, color: ink));
          final stats = Wrap(
            alignment: compact ? WrapAlignment.center : WrapAlignment.end,
            spacing: 8,
            runSpacing: 6,
            children: [
              HomeStatPill('🪙 $coins', compact: compact),
              HomeStatPill('🍎 $apples', compact: compact),
              HomeStatPill('❤️ $friendshipLabel  $friendship',
                  compact: compact),
              Tooltip(
                message: '保護者向け：長押しして開く',
                child: GestureDetector(
                  onLongPress: onParentReport,
                  child: HomeStatPill('🔒 おとな', compact: compact),
                ),
              ),
            ],
          );
          return compact
              ? Column(children: [title, const SizedBox(height: 6), stats])
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [title, Flexible(child: stats)],
                );
        },
      );
}

class HomeStatPill extends StatelessWidget {
  const HomeStatPill(this.text, {super.key, this.compact = false});
  final bool compact;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 14, vertical: compact ? 6 : 10),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: TextStyle(
                fontSize: compact ? 14 : 18, fontWeight: FontWeight.w600)),
      );
}
