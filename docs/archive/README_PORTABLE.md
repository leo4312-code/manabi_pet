# まなびペット - 移行用ソース一式（Prototype 13 統合版）

このアーカイブは、Prototype 08 → 09 → 10 → 11 → 12（食事専用画像）→ 13 の更新を順番に統合したものです。旧版との差分パッチではなく、`lib/`・`assets/`・`test/` をまとめています。最新のイチゴ・驚き画像の修正版も反映しています。

## 中身
- `lib/` Flutter/Dart実装（学習4分野、育成、お店、部屋、保護者レポート、表情）
- `assets/characters/` ふわまるの画像9枚
- `test/` 自動テスト
- `pubspec.yaml`, `analysis_options.yaml` パッケージ設定
- `setup_windows.ps1` Windowsでの初期セットアップ
- [過去の更新説明](history/)（配布時の `docs/history/`）

## 別のWindows PCで開始
1. Flutter SDKとDart、VS Code、Flutter/Dart拡張機能をインストールして `flutter doctor` を確認します。
2. ZIPを展開して `manabi_pet` ディレクトリに移動します。
3. PowerShellで以下を実行します。

```powershell
cd <展開先>\manabi_pet
.\setup_windows.ps1
flutter run -d chrome
```

スクリプトの使用を避ける場合:

```powershell
flutter create --project-name manabi_pet --platforms=web,windows,android,ios .
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run -d chrome
```

Android/iOSのネイティブ実行には各OSの追加ツールが必要です。Windows環境からiOS実機ビルドするには別途macOS/Xcode等が必要です。

## 移行時の重要事項
- **既存端末・Chromeの保存データはZIPに含まれません。** `shared_preferences` による保存先は実行環境ごとに異なるため、新しい端末/ブラウザへコピーしただけでは進捗やコインは移行しません。
- 既存ユーザーデータを失いたくない場合は、旧環境を残し、将来エクスポート/インポート機能を追加する方法があります。
- Flutter SDKや依存パッケージの実際の解決結果は新環境に左右されます。`material_ui` は既存プロジェクトのコードで使われていた依存です。元環境の `pubspec.lock` があれば同一バージョンの再現性を高められます。
- この環境ではFlutter SDKがないため、ビルド・`flutter analyze`・`flutter test` の実行確認はできていません。元環境で個別のPrototype 13までに動作が報告された機能とは区別してください。
- モバイル・タブレットのレイアウト最適化は未完了です。

## 最新の差分
- イチゴ食事画像と驚き画像には、最後に生成した体形調整版を採用しました。
- 比率や位置は724×724 PNGにリサイズしていますが、実画面での見た目は改めて確認してください。
- 今回のアーカイブ作成ではゲームのDartロジックを新たに変更していません。
