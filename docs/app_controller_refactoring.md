# AppControllerへの状態一元化：段階3

## 基準と範囲

基準は第2段階の最新 `cbd647cfa35697a6296a5b8fc5f3e2e0c380714f`、ブランチは `refactor/app-controller` です。
作業開始前にクリーンな作業ツリー、リモートとの差分なし、Flutter 3.50.0 / Dart 3.14.0を確認しました。
第1・第2段階をすべて引き継ぎ、古いmainから作業していません。

## AppStateとAppController

`AppState` は既存の不変 `AppSaveData` を継承し、33項目、初期値、Map／Setの防御的コピーを再利用します。
`copyWith` は新しい不変状態を作り、`toSaveData` は同じ不変値を保存スナップショットとして返します。
Controllerには現在状態を示す `_state` が1つだけあります。保存キューの過去スナップショットは変更できず、第2の可変状態ではありません。

`AppController` はFlutter標準のChangeNotifierです。購入、食事、学習完了などを現在状態から計算し、関連する値を1回のコミットで置き換えます。
純粋な計算は `InventoryUpdates` と `LearningUpdates` に分けています。これらは通知や保存を行わず、Controllerだけがコミットします。
状態値が変わったときに通知し、上限100で同じ親密度を保存する場合などは不要な表示通知を増やしません。
読み込みと保存のエラーはControllerから参照でき、保存失敗は `flush()` からも取得できます。新しい子ども向けのエラー文言や画面は追加していません。

## 所有権とHomeScreen

- ManabiPetAppのStateでControllerを一度生成し、HomeScreenへ渡します。Widgetのbuildで再生成しません。
- AppStoreの任意注入を維持し、Controllerを注入することもできます。単独のHomeScreenは必要なControllerを自分のinitStateで生成します。
- HomeScreenの永続フィールド、Map／Setへの直接書き込み、`_load()`／`_save()`と保存DTOの組み立てを除去しました。
- 既存テストの読み取り参照に対応する33個のgetterは、現在のController状態を返すだけです。setter、別のコピー、可変の共有コレクションはありません。
- HomeScreenは表示、ナビゲーション、メッセージ、演出、Gate、乱数、QuestionRotationを保持します。
- ダイアログはListenableBuilder経由で現在状態を読みます。Game／Bathing／NapのStateとSessionは維持し、再描画で初期化しません。
- Home終了時はリスナーと自分の操作ハンドルを解除します。注入されたControllerを勝手に破棄せず、生成した所有者が破棄します。

初期読み込みは1回のFutureとして共有し、完了するまでコマンドを拒否します。
読み込み失敗時も操作を許可せず、初期値の自動保存や旧データの修復はしません。

## 更新コマンドと記録の意味

| コマンド | 状態遷移 |
|---|---|
| purchase | 現行カタログの価格で残高と在庫／所有／配置を同時更新。残高不足と永久商品の重複を拒否 |
| feed | 食べ物1個を消費し、親密度+3／ケーキ+5。残数不足を拒否 |
| playToy | 所有を確認し、ボール+2／くま+3。おもちゃは消費しない |
| setRoomPlacement | 所有した家具の配置を変更。同じ値は変更・保存しない |
| tapPet / pet | 親密度+1。上限100 |
| completeLearning | 報酬、分野別レベル／日時、完了回数、再選択／ヒント、最近の記録を一度に更新 |
| recordKanaAnswer | 問題単位の解答経験、ヒントなし初回正解、ヒント使用を保存 |
| completeBath / completeNap | 完了1回につき+3／+2。上限100 |

報酬は既存RewardServiceの初回LV×10、再クリア25%、48時間後50%、roundを維持しています。
かなLV1は行単位の報酬を維持し、行を経験するとLV1記録を追加します。全10行完了を新たな条件にしません。
同じ学習完了の日時には1つのnowを使い、報酬も完了時に計算します。日時の型・ISO形式は維持しています。

学習のonActivityは短期の操作ハンドルに保持し、完了時に報酬・進捗と合わせてコミットします。
分野の支援回数は従来どおり完了セッションだけです。かなの問題記録は即時コミットするため、途中終了でも解答済み履歴は残ります。
問題ごとの連番を操作ハンドルと組み合わせて受理し、同じ問題IDの再通知は無視します。別の問題で同じ文字が出る場合は正しく別件として数えます。

## 重複加算と保存順序

学習・お風呂・お昼寝の操作ハンドルはControllerが発行し、発行元、完了済み、終了済みを検証します。
完了を同期的に受理してから状態コミット・保存予約を行うため、保存待ち中の再通知でも再加算しません。
画面終了後の古いハンドルや、別Controllerのハンドルは現在の操作へ影響しません。ハンドルは永続化せず、終了時に解放します。
これはCareCoordinatorではありません。食事・お風呂・お昼寝の排他制御は、引き続きHomeの既存Gateと一時フラグが担当します。

保存は不変スナップショットをFutureの直列キューへ積みます。リスナー通知より先に順序を予約し、通知から再操作された場合も新しい値が先に保存されません。
保存を待っている間もUIとコマンドは更新できます。旧保存が新保存を追い越さないよう、前の保存が完了してから次を開始します。
例外はキュー内で記録し、後続を停止させません。`flush()` はキューが空くまで待ち、最新の未解決エラーを返します。
`retrySave()` は現在スナップショットを保存するだけで、報酬コマンドを再実行しません。
破棄後は新しいコマンド・通知・読み込み結果の適用を拒否しますが、破棄前に受理した保存は完了できます。

第1段階のAppStore、SharedPreferencesAppStore、LegacySaveCodec、SaveKeysは変更していません。
SharedPreferencesのfalse戻り値は従来の扱いのままで、Controllerが扱う保存失敗はAppStoreの例外です。
複数キーのトランザクションや複数タブの同期を保証するものではありません。

## 互換性とテスト

旧Fixtureの全33項目を読み込み、Controller経由で再保存して旧形式との一致を検証します。
64キー、初期値、未知キー、欠落日時、不正JSON／日時の既存扱い、読み込み時の無保存を維持します。
保存キー・データ形式・価格・増減額・ゲームアルゴリズム・画像・音声・画面文言を変更していません。

既存142件を残し、次の必要なテスト操作だけを移行しました。

- HomeのSetへの直接書き込みは「変更できない」ことを追加確認し、既存の保存スナップショット不変性も確認します。
- 保存待ち中のテストは、先に1件だけ開始し、解放後に2件とも同じ順序で保存されることを確認します。
- 再描画テストの家具セットアップは、十分な初期残高からControllerの購入コマンドを使い、3購入とタップの4保存を確認します。State同一性の検証は維持します。

追加36件は、旧Fixture、初期化、残高不足、重複購入、食事・おもちゃ・配置、報酬境界、全分野／行／文字の記録、途中終了、上限100、二重完了、保存順序・再入、失敗回復・再試行、破棄後、アプリ再描画、現在状態を読むショップを検証します。
遅延と失敗はCompleterを使うControlledAppStoreで制御し、実時間のsleepに依存しません。

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web --release
```

2026-12-02にFlutter 3.50.0 / Dart 3.14.0で上記4コマンドの成功を確認しました。
解析は指摘なし、全178件（既存142件＋追加36件）が合格し、Webリリースは `build/web/` に出力されました。
pubspec.yaml、pubspec.lock、既存ゲーム／お世話モデル、保存キー／Codec、CI設定に差分はありません。

## 変更ファイル

- lib/core/model/app_state.dart
- lib/core/application/app_controller.dart
- lib/core/application/inventory_updates.dart
- lib/core/application/learning_updates.dart
- lib/app/app.dart
- lib/features/home/presentation/home_screen.dart
- lib/core/persistence/app_save_data.dart（所有権のコメントのみ）
- test/app_controller_test.dart
- test/app_controller_home_test.dart
- test/support/controlled_app_store.dart
- test/app_store_home_test.dart
- test/home_screen_navigation_test.dart
- docs/app_controller_refactoring.md

## GitHub記録

マージ先は `refactor/home-screen-extraction`、Draft PRとして提出します。
- 実装コミット：[708b5dc0f114a30f10db387dab82f784fec9fdec](https://github.com/leo4312-code/manabi_pet/commit/708b5dc0f114a30f10db387dab82f784fec9fdec)
- Draft PR：[#9](https://github.com/leo4312-code/manabi_pet/pull/9)

この記録のコミットIDは検証した実装を含むコミットを示し、文書記録のみの後続コミットとは区別します。最新のブランチheadはPRの履歴で確認できます。
mainと既存PRのマージ・クローズは行いません。

## 残課題

- 第4段階のCareCoordinatorで、一時的なお世話の排他制御・演出の寿命をまとめます。
- 第5段階で機能ごとの画面・登録・局所モデルをさらに分離します。Homeにはまだナビゲーションと局所UIが残っています。
- 読み込み失敗／保存失敗の表示方針、SharedPreferencesのfalse戻り値、部分保存・複数タブ同期は別の課題です。
- 実機のiPad確認は未実施です。既存データ、学習、音声、各お世話、再読込を確認してください。
