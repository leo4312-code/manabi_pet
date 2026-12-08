まなびペット Prototype 10 — 学習クリア演出と保護者向けレポート

【Prototype 09からの変更】
1. 初回クリア・再クリアで異なるメッセージ、コイン表示、初回のLV1・LV2では次のLV解放表示
2. クリア後の「つぎも まなぶ」は、同じ分野のレベル選択へ戻る
3. ホーム右上に「🔒 おとな」を追加。長押しで保護者向けレポートを開く
4. 保護者向け画面に4分野の進捗（既存データ利用）、合計12レベル、Prototype 10以降のクリア回数と直近の完了分野・日時を表示
5. 保存キーは既存のまま。新しい記録のみ v10_ 接頭辞で追加

【コピーするファイル】
lib/main.dart（上書き）
lib/services/learning_report.dart（追加）
test/learning_report_test.dart（追加）
他のファイルを変更しないこと。Prototype 09を導入済みであること。

【コマンド】
cd C:\Flutter\manabi_pet
dart format lib/main.dart lib/services/learning_report.dart test/learning_report_test.dart
flutter analyze
flutter test
flutter run -d chrome

【テスト項目】
・4分野LV1〜3、お店、お世話、家具、セーブが維持
・新しいLV初回クリアで「はじめてのクリア」、次のLV解放（LV3では解放なし）
・同LVの再クリアで「またできたね」、再クリア報酬
・ホーム右上の「おとな」を長押しするとレポートが開く
・レポートの4分野クリア数が実績と一致
・Prototype 10以降にクリアすると回数・最新分野が更新される
・再読み込み後も新規集計と既存セーブデータが残る

【留意点】
長押しは簡易操作ゲートであり、厳格なペアレンタルゲートではありません。課金や外部リンクを載せる前に保護者用の適切なゲートに置き換えてください。
以前のクリア回数は保存されていないため復元しません。進捗は既存のクリア済みLVから計算します。
Flutter SDKは本生成環境にないため、ビルド/静的解析は未実施です。Windowsで確認してください。
