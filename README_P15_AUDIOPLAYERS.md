# Prototype 15 - 単音WAV再生版

添付の `a.wav`、`i.wav`、`u.wav`、`e.wav`、`o.wav` をそのまま利用します。`flutter_tts` は使用しません。

## インストール

1. 差分ZIPの `lib/`、`test/`、`assets/`、`pubspec.yaml` を既存プロジェクトに上書きする。
2. `flutter pub get`
3. `dart format lib test`
4. `flutter analyze`
5. `flutter test`
6. `flutter run -d chrome` で音声再生テスト
7. `flutter build web --release` でiPad Safari用にビルドし、Webサーバーまたはホスティングから配信する。

## 問題仕様

- LV1：発音された「あ・い・う・え・お」を選択
- LV2：絵を見せ、単語の頭文字となる単音を再生
- LV3：部分的な文字列と絵を表示し、最後の単音を再生

単語全体の読み上げは未対応です。単語を音節ごとに合成して読み上げる実装はしていません。
音声が再生開始できたとアプリが判定すると選択肢を有効化しますが、実際に音が聞こえたかは端末側で確認してください。

## 注意

提供音源の商用利用可否は元の配布元のライセンスに従います。本パッチにはユーザーが提供したWAV音源を含みます。
