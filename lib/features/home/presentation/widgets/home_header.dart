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
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('まなびペット',
              style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.bold, color: ink)),
          Flexible(
              child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 6,
            children: [
              HomeStatPill('🪙 $coins'),
              HomeStatPill('🍎 $apples'),
              HomeStatPill('❤️ $friendshipLabel  $friendship'),
              Tooltip(
                message: '保護者向け：長押しして開く',
                child: GestureDetector(
                  onLongPress: onParentReport,
                  child: const HomeStatPill('🔒 おとな'),
                ),
              ),
            ],
          )),
        ],
      );
}

class HomeStatPill extends StatelessWidget {
  const HomeStatPill(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      );
}
