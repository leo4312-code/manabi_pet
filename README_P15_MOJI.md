# Prototype 15 — もじ・ことば（あいうえお）

新分野「もじ」を追加しました。LV1：同じ文字を探す、LV2：絵と単語の頭文字、LV3：2文字単語の欠けた文字。各レベル3問、重複を避ける問題ローテーション、ヒント・誤答再挑戦、コイン報酬、レベル解放、保護者向けレポート、進捗保存に対応。

**今回の制限:** 音声ファイルは未収録で、読み上げはまだありません。LV2〜3は保護者が問題を読んであげる前提の試作です。音声合成・実音声素材はライセンス確認後、別ステップで追加します。

既存の4学習分野と保存キー、食事優先制御は維持します。

## 置換ファイル
- lib/main.dart
- lib/services/learning_report.dart
- test/learning_report_test.dart

## 追加ファイル
- lib/games/hiragana_game.dart
- test/hiragana_game_test.dart

## 動作確認
`dart format lib test`、`flutter analyze`、`flutter test`、`flutter run -d chrome` を実行。

iPadで「まなぶ」→「もじ」→LV1を3問クリアしてコイン付与、LV2解放、LV2の絵・頭文字、LV3の文字穴埋め、再起動後のクリア記録、保護者レポートを確認してください。
