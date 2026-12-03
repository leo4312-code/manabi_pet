# Prototype 15 Voice patch — もじの音声出題

- LV1: 「あいうえお」の音声を聞き、3枚の文字から選ぶ（お手本の文字を表示しない）。
- LV2: 絵と読み上げた単語を手掛かりに、最初の文字を選ぶ。単語自体は画面に表示しない。
- LV3: 絵と最初の文字、読み上げた単語を手掛かりに、最後の文字を選ぶ。
- 「おとを きく」をタップすると読み上げる。再生ボタンで繰り返し聞ける。
- Safariの音声自動再生制限を考慮し、音声ボタンのタップから再生開始する。
- 読み上げ前は選択できない。選択後のヒント、3問、報酬、記録は従来どおり。
- flutter_tts ^4.2.5 を追加。端末の音声機能を使用するため音声ファイル・API課金なし。
- 日本語音声の品質・声種は端末/OS/browserに依存。iPad Safariで実機確認してください。

適用：差分ZIPの lib/games/hiragana_game.dart, pubspec.yaml, test/hiragana_game_test.dart を上書き。
flutter pub get / dart format lib test / flutter analyze / flutter test / flutter run -d chrome

iPadでは音量/消音設定、Safari音声再生を確認してください。ネットワーク・OSによっては日本語音声が利用できない場合があります。
