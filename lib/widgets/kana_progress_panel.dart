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
                  _KanaPracticeChip(data: data, kana: kana),
              ]),
            ]),
          ),
      ],
    );
  }
}

class _KanaPracticeChip extends StatelessWidget {
  const _KanaPracticeChip({required this.data, required this.kana});

  final AppSaveData data;
  final String kana;

  @override
  Widget build(BuildContext context) {
    final attempts = data.kanaAttempts[kana] ?? 0;
    final first = (data.kanaFirstTryCorrect[kana] ?? 0)
        .clamp(0, attempts > 0 ? attempts : 0);
    final hint = data.kanaHintUses[kana] ?? 0;
    final correct = data.kanaCorrectAnswers[kana];
    final wrong = data.kanaWrongAnswers[kana];
    final answerRecord = correct == null && wrong == null
        ? '正解・誤答の記録なし'
        : '正解 ${correct ?? 0} ・ 誤答 ${wrong ?? 0}';
    return Chip(
      label: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              '$kana ${KanaProgress.label(KanaProgress.status(data, kana))}\n$answerRecord',
              style: const TextStyle(fontSize: 13)),
          if (attempts > 0)
            Text('練習 $attempts回 ・ ヒントなし初回正解 $first回 ・ ヒント $hint回',
                style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
