# 保存処理の抽出：段階0〜1

基準は `575c33fba5ba1cdca02590394848b167939079eb`、作業ブランチは `refactor/persistence-extraction`、SDKはFlutter 3.50.0 / Dart 3.14.0です。
作業前に基準コミットの取得とクリーンな作業ツリーを確認しました。
設計の根拠は[architecture_refactoring_plan.md](https://github.com/leo4312-code/manabi_pet/blob/29fadf8a7a29a1d0bd6f7f80b658c777f51fe671/docs/architecture_refactoring_plan.md)です。

## 分離した責務

- `AppStore`: 保存／復元だけのインターフェース。
- `SharedPreferencesAppStore`: 既存のSharedPreferences APIによる読み書き。削除／全消去は行いません。
- `LegacySaveCodec`: 既存キー、型、初期値、日時、JSON、ListとSetの変換。
- `SaveKeys`: 64個の通常範囲のキーと、分野・レベル・行別キーの組み立て。
- `AppSaveData`: 保存呼び出し時の33項目の値をコピーする不変DTO。MapとSetもコピーします。
- `main.dart`: 状態は引き続きHomeScreenが所有し、`_load()`／`_save()`だけがStoreへ委譲します。

AppControllerへの移行、画面分割、ゲーム／お世話／ショップの仕様変更は行っていません。
テスト注入のため、ManabiPetAppとHomeScreenに任意のAppStore引数を追加しました。通常起動は従来のPreferences実装を使用します。
UIのWidget構造、保存を呼ぶ操作・回数・位置は維持しています。起動・キャンセル時には保存しません。

## 保存形式と互換性

新しいキーや保存スキーマ番号、単一JSONへの移行はありません。整数／bool／StringList／ISO 8601／JSON文字列の型を維持しています。
初期値はcoins=20、friendship=0、apples=1、strawberries=0、cakes=0です。plant配置のキー欠落時は所有状態を使います。
読み込み時の範囲外値は自動で正規化せず、従来どおり操作時に親密度をクランプします。
欠落日時・最近の記録は書き込まず、以前の値や未知キーを削除しません。JSONはint値だけ取り込み、従来の不正データの扱いを維持します。
書き込みは既存のsetterと順番・逐次awaitを使用し、boolのfalse戻り値をエラー化しない従来の挙動も維持します。

変更前のアプリを実行し、以下を `test/fixtures/persistence/` に記録しました。

1. 保存データなし：初期値、起動時の無保存、通常の保存37キー。
2. 全キー：64キーと未知の旧キー、所有・配置・全分野／行／文字の履歴、タイムゾーン付き日時。
3. 部分／不正データ：キー欠落、範囲外値、重複・不正レベル文字列、不正日時、混在JSON値、未知の文字ID。

`*_initial_state.json` は旧アプリが読み込んだ全33項目、`*_after_tap.json` は旧アプリが1回タップ後に保存した値です。
新Codecの出力で期待値を再生成せず、この固定結果と比較しています。

新規テストは、旧Fixtureの読み込み・新保存結果の旧形式との一致、往復復元、未知キー／欠落日時の保持、型エラー、スナップショットの独立性を確認します。
FakeStoreでは、起動と復元、読み込み中の画面、破棄後の読み込み、保存待ち中の更新、食事・購入・学習完了・お風呂・お昼寝の保存回数を確認します。
かなの問題単位の記録がセッション完了前に保存され、途中終了でも残ることも確認します。音声プラットフォームはテスト内だけでモックしています。

## 検証コマンド

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web --release
```

2026-12-02に上記4コマンドの成功を確認しました。解析は指摘なし、全125件（既存90件＋保存互換性35件）のテストが合格しました。
`pubspec.yaml` と `pubspec.lock` に基準コミットからの差分はありません。

## 残課題

- 保存対象状態の所有者はまだHomeScreenです。AppController、画面分割、Feature-first移動は後続段階で扱います。
- 書き込みキュー、デバウンス、複数キーのトランザクション、複数タブの同期、保存失敗UIは導入していません。
- データ型が不正な場合の自動修復や、保存APIのfalse戻り値の扱いの改善は別の変更として検討します。
- テスト用Fixture／FakeStoreは実ユーザーの保存データを使用しません。iPadの実機確認は未実施です。
- マージ先は `integration/pet-care-v1`。mainとPR #2〜#5のマージ・クローズ・説明変更は行いません。
