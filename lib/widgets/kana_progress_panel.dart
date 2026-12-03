import 'package:material_ui/material_ui.dart';

import '../core/persistence/app_save_data.dart';
import '../services/kana_catalog.dart';
import '../services/kana_progress.dart';

class KanaProgressPanel extends StatelessWidget {
  const KanaProgressPanel({super.key, required this.data});
  final AppSaveData data;

  @override
  Widget build(BuildContext context) {
    final confident = KanaCatalog.kana
        .where((kana) =>
            KanaProgress.status(data, kana) == KanaPracticeStatus.confident)
        .length;
    final review = KanaCatalog.kana
        .where((kana) =>
            KanaProgress.status(data, kana) == KanaPracticeStatus.review)
        .length;
    return ExpansionTile(
      title: const Text('もじの練習状況'),
      subtitle: Text('よくできる $confident / 46文字 ・ 復習おすすめ $review文字'),
      children: [
        const Text('練習記録からの目安です。正解・誤答回数はこの版以降の記録です。',
            style: TextStyle(fontSize: 13)),
        for (var row = 0; row < KanaCatalog.rows.length; row++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(KanaCatalog.rowNames[row],
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Wrap(spacing: 6, runSpacing: 4, children: [
                for (final kana in KanaCatalog.rows[row])
                  Chip(
                      label: Text(
                          '$kana ${KanaProgress.label(KanaProgress.status(data, kana))}\n'
                          '正解 ${data.kanaCorrectAnswers[kana] ?? 0} ・ 誤答 ${data.kanaWrongAnswers[kana] ?? 0}',
                          style: const TextStyle(fontSize: 13))),
              ]),
            ]),
          ),
      ],
    );
  }
}
