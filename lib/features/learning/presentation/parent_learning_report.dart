import 'package:material_ui/material_ui.dart';

import '../../../core/model/app_state.dart';
import '../../../core/model/learning_telemetry.dart';
import '../../../games/hiragana_game.dart';
import '../../../services/learning_report.dart';
import '../../../widgets/activity_surface.dart';

class ParentLearningReport extends StatelessWidget {
  const ParentLearningReport({
    super.key,
    required this.data,
    required this.fullAccess,
    required this.onFullEdition,
    required this.onAudioSettings,
  });

  final AppState data;
  final bool fullAccess;
  final VoidCallback onFullEdition;
  final VoidCallback onAudioSettings;

  @override
  Widget build(BuildContext context) {
    final suggested = LearningReport.suggestions(data);
    final recent = LearningReport.recent(data);
    final latest = data.latestActivity;
    final showLegacyLatest = data.latestTopic != null &&
        !recent.any((visit) =>
            visit.completed &&
            visit.topic == data.latestTopic &&
            latest != null &&
            visit.at.isAtSameMomentAs(latest));
    final letters = HiraganaQuestionFactory.rows.expand((row) => row);
    final kana = LearningReport.kanaSummary(data, letters);
    return ActivityDialog(
      palette: ActivityPalette.learning,
      title: const Text('保護者向け まなびレポート'),
      content: SizedBox(
        width: 650,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Heading('分野ごとの学習進捗'),
              if (!fullAccess)
                const Text('無料体験では各分野のLV1達成状況を確認できます。詳しいレポートは完全版で利用できます。'),
              if (!fullAccess)
                for (final topic in LearningReport.topics)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(topic),
                    trailing: Text(data.clearedFor(topic).contains(1)
                        ? 'LV1 達成'
                        : 'LV1 未達成'),
                  ),
              if (fullAccess) ...[
                const Text('挑戦数と正答率は、回答が記録された挑戦から集計します。'),
                for (final topic in LearningReport.topics) _Topic(data, topic),
                const _Heading('得意分野と復習候補'),
                if (suggested.strengths.isEmpty && suggested.review.isEmpty)
                  const Text('各分野で5問の回答が集まると、学習の傾向を表示します。')
                else ...[
                  Text('得意分野　${_join(suggested.strengths)}'),
                  Text('復習候補　${_join(suggested.review)}'),
                ],
                const SizedBox(height: 5),
                const Text('目安は初回正答率80％です。'),
                const _Heading('ひらがな46文字'),
                Text('練習した文字 ${kana.practiced} / 46'),
                const SizedBox(height: 5),
                LinearProgressIndicator(value: kana.practiced / 46),
                const SizedBox(height: 8),
                Text('復習候補　${_join(kana.review)}'),
                const Text('ヒントなしの初回正答が80％未満の文字を表示します。'),
                for (final (index, row) in HiraganaQuestionFactory.rows.indexed)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(HiraganaQuestionFactory.rowNames[index]),
                    subtitle: Text(
                        '${row.where((letter) => (data.kanaAttempts[letter] ?? 0) > 0).length} / ${row.length} 文字を練習'),
                    children: [
                      for (final letter in row) _Letter(data, letter),
                    ],
                  ),
                const _Heading('最近の学習履歴'),
                if (recent.isEmpty && !showLegacyLatest)
                  const Text('学習の記録はまだありません。'),
                if (showLegacyLatest)
                  Text(
                      '最終クリア　${data.latestTopic}　${LearningReport.formatDate(latest)}'),
                for (final visit in recent)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${visit.topic} LV${visit.level}'
                      '${visit.row == null ? '' : ' ${HiraganaQuestionFactory.rowNames[visit.row!]}'}'
                      '　${visit.completed ? 'クリア' : '途中で終了'}\n'
                      '${LearningReport.formatDate(visit.at)}',
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: onFullEdition, child: const Text('完全版のご案内')),
        TextButton(onPressed: onAudioSettings, child: const Text('音の設定')),
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('とじる')),
      ],
    );
  }

  static String _join(List<String> values) =>
      values.isEmpty ? 'まだありません' : values.join('・');
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(label,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      );
}

class _Topic extends StatelessWidget {
  const _Topic(this.data, this.topic);

  final AppState data;
  final String topic;

  @override
  Widget build(BuildContext context) {
    final cleared = data.clearedFor(topic);
    return Card(
      margin: const EdgeInsets.only(top: 9),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$topic　${cleared.intersection({1, 2, 3}).length} / 3レベル',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            LinearProgressIndicator(
                value: cleared.intersection({1, 2, 3}).length / 3),
            if ((data.sessionCompletions[topic] ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text('クリア記録（旧版を含む） ${data.sessionCompletions[topic]}回'),
              ),
            if ((data.v11Mistakes[topic] ?? 0) > 0 ||
                (data.v11Hints[topic] ?? 0) > 0)
              Text(
                  'クリア時の記録（旧版を含む） 誤答 ${data.v11Mistakes[topic] ?? 0}回 ・ ヒント ${data.v11Hints[topic] ?? 0}回'),
            for (var level = 1; level <= 3; level++)
              _Level(level, cleared.contains(level),
                  data.learningTelemetry.levels[(topic, level)]),
          ],
        ),
      ),
    );
  }
}

class _Level extends StatelessWidget {
  const _Level(this.level, this.cleared, this.totals);

  final int level;
  final bool cleared;
  final AnswerTotals? totals;

  static String _percent(double? value) =>
      value == null ? '記録なし' : '${(value * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final answers = totals;
    final rates = LearningReport.rates(answers ?? emptyTotals);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('LV$level　${cleared ? '達成' : '未達成'}'),
          if (answers == null)
            const Text('挑戦数・正答率：記録なし')
          else
            Wrap(
              spacing: 10,
              children: [
                Text('挑戦 ${answers.attempts}回'),
                Text(
                    '全回答 ${_percent(rates.all)}（${answers.correct}/${answers.answers}）'),
                Text('初回 ${_percent(rates.first)}'),
                Text('再挑戦 ${_percent(rates.retry)}'),
              ],
            ),
        ],
      ),
    );
  }
}

class _Letter extends StatelessWidget {
  const _Letter(this.data, this.kana);

  final AppState data;
  final String kana;

  @override
  Widget build(BuildContext context) {
    final attempts = data.kanaAttempts[kana] ?? 0;
    final first = (data.kanaFirstTryCorrect[kana] ?? 0)
        .clamp(0, attempts > 0 ? attempts : 0);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(kana),
      subtitle: Text(attempts <= 0
          ? '練習の記録なし'
          : '練習 $attempts回 ・ ヒントなし初回正解 $first回 ・ ヒント ${data.kanaHintUses[kana] ?? 0}回'),
      trailing: LearningReport.kanaNeedsReview(data, kana)
          ? const Icon(Icons.refresh, semanticLabel: '復習候補')
          : null,
    );
  }
}
