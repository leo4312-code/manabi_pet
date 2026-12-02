# CareCoordinator導入：段階4

## 基準

第3段階の最新head `46c389a870e06476c6073d6f9038f7bac14e98ca` を取得して開始しました。
実装コミット `708b5dc0f114a30f10db387dab82f784fec9fdec` と文書記録の後続コミットを含むこと、クリーンな作業ツリー、リモートとの差分なしを確認しました。
ブランチは `refactor/care-coordinator`、SDKはFlutter 3.50.0 / Dart 3.14.0です。古いmainから作業していません。
マージ先は `refactor/app-controller`、Draft PRで提出します。

## 設計と操作ポリシー

CareCoordinatorは一時的な許可と操作寿命だけを管理します。現在の操作は `active` のCareLeaseが唯一の判断元です。
CareActionのIDとポリシーを受け取り、機能名ごとのif分岐や永続状態を持ちません。
CareLeaseはCoordinatorが発行する操作ID、世代、完了／終了状態、終了理由、Timer、後始末のハンドルです。
`care_lease.dart` はCoordinatorライブラリのpartで、呼び出し元は `care_coordinator.dart` から両方のAPIを利用します。

| ポリシー | 動作 | 現行での用途 |
|---|---|---|
| incidental | 通常反応同士の置き換え可。時間制／モーダル中は開始不可 | タップ、なでなで、おもちゃ、通常の反応 |
| replaceableTimed | 同じ操作IDの時間制操作だけに置き換え可。ほかの反応・モーダルは拒否 | 食事。食べ物の種類にかかわらずfeeding IDを共有 |
| exclusiveModal | 自分の画面操作だけを継続。完了後もcloseまで保持 | お風呂、お昼寝 |

通常反応の途中には食事・モーダルを開始できます。
食事の反応時間は2400ms、なでなでの反応は1200ms、判定距離／間隔は既存のままです。表情・文言・画像・音声を変更していません。
将来の機能は固有IDとこの少数のポリシーを選び、Coordinatorに機能別の分岐を追加しません。

## 旧制御からの移行

HomeScreenからPetAnimationGateの生成／参照、浴中・昼寝中・各報酬済みのフラグ、反応の世代番号を除去しました。
開始許可、モーダル中の判断、完了状態、終了はCareCoordinator／CareLeaseを参照します。新旧の現在状態を二重保持しません。
旧 `pet_animation_gate.dart` は既存API・単体テストのための未使用ユーティリティとして残しますが、アプリ経路で生成・利用しません。

ジャンプは画面の局所演出として残し、Timerのキャンセルと既存の世代判定で最新のジャンプを保護します。排他判定には使いません。
Homeには操作ハンドルの後始末参照と生成／注入資源の所有権だけを残し、機能別の排他フラグを置きません。
PettingGesture、BathingSession、NapSession、乱数、QuestionRotation、各WidgetのStateはそのままです。

## 操作寿命と古い通知の防止

- beginは新しい操作のidentityを先に公開し、その後に前の操作を終了します。前のcleanupやcloseは新しいactiveを解除できません。
- completeはcommitコールバックの前に同期的に受理します。同じLeaseの再通知・再入は拒否し、モーダルの排他を保持します。
- commitが拒否／例外の場合は成功完了として記録しません。
- end／cancelは現在のLeaseだけを終了します。古いLeaseや別の発行元の数値IDは現在の操作に影響しません。
- Timerは操作世代と同じLease内のTimer世代を確認します。同じLeaseの再スケジュールや、キャンセル済みTimerの遅延通知でも誤終了しません。
- 旧操作の終了callbackから新しい操作が始まった場合も、旧視覚リセットは新しい状態を上書きしません。
- cleanupは一度だけ実行し、すでに終了したLeaseへ登録した後始末は直ちに実行します。

Home終了時は自分のLeaseを終了し、所有するCoordinatorだけを破棄します。注入されたCoordinatorは勝手に破棄しません。
Controllerの破棄通知は永続状態のChangeNotifier通知とは別の後始末APIです。CareLease・関連するAppControllerの操作ハンドル・反応Timer・ジャンプTimerを閉じます。
Controllerの破棄や外部キャンセルでモーダルがまだ開いている場合は、その画面だけを終了して機能固有Timerのdisposeへつなぎます。
Home自体の破棄中や、すでにpopされた古いRouteから別の画面を誤終了させないようにしています。

## AppControllerとの責務分担

永続状態33項目、コイン、親密度、履歴、保存はAppControllerだけが所有・更新します。
CareLeaseのcommitコールバックは既存のAppControllerコマンドを呼びます。Coordinatorは加算額を計算せず、保存APIを呼びません。
お風呂・お昼寝では第3段階のCareSessionを再利用し、Leaseの終了時にcloseします。
LeaseとCareSessionの両方で同一操作の完了を一度だけ受理するため、連打や保存待ち中の再通知、旧画面callbackで二重加算しません。
アニメーションのフレーム更新やTimerによる通常表示への復帰は、永続状態更新・保存へ流しません。

## テストと検証

既存178件のテスト・Fixtureは変更せずに維持します。
追加29件では、通常許可、食事中の拒否、食事置き換え、汎用ポリシー、モーダル相互排他、完了後の保持、キャンセル、再入・重複完了、古いclose、Timer世代、cleanup、新操作、破棄、発行元の違いを検証します。
Homeとの結合テストは2400msの食事表示、最新食事、保存待ち中の完了、無加算のキャンセル、Controller破棄時の昼寝終了、再描画、注入資源の所有権を確認します。
ManualCareTimersはキャンセル済みcallbackをあえて届けて世代保護を検証します。画面ではWidgetTesterの仮想時間を使い、実時間のsleepに依存しません。
保存データ・学習・価格・報酬の互換性は既存178件を含む全体検証で確認します。

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web --release
```

2026-12-02にFlutter 3.50.0 / Dart 3.14.0で上記4コマンドの成功を確認しました。
解析は指摘なし、全207件（既存178件＋追加29件）が合格し、Webリリースは `build/web/` に出力されました。
既存のテスト・Fixtureを変更せずに維持し、保存・状態・報酬・購入の互換性検証も合格しています。

## 変更ファイル

- lib/core/care/care_coordinator.dart
- lib/core/care/care_lease.dart
- lib/core/application/app_controller.dart（破棄時の後始末APIのみ）
- lib/features/home/presentation/home_screen.dart
- lib/app/app.dart（任意のCoordinator注入）
- test/care_coordinator_test.dart
- test/care_coordinator_home_test.dart
- test/support/manual_care_timers.dart
- docs/care_coordinator_refactoring.md

AppState、保存キー／Codec／形式、既存の学習・在庫・お世話モデル、pubspec.yaml／pubspec.lock、既存CIは変更しません。

## GitHub記録

- 実装コミット：[1680556688dc10c1fcdaf72cc6cde19174b590a4](https://github.com/leo4312-code/manabi_pet/commit/1680556688dc10c1fcdaf72cc6cde19174b590a4)
- Draft PR：[#10](https://github.com/leo4312-code/manabi_pet/pull/10)
- マージ先：`refactor/app-controller`

ここでは検証した実装コミットを記録し、後続の文書記録だけのコミットと区別します。最新headはPRの履歴で確認できます。
mainと既存PR #2〜#9のマージ・クローズ・説明変更は行いません。

## 残課題と第5段階

第5段階で各お世話の画面・entry・表示定義を機能ごとに移せます。開始時のポリシー選択、Leaseのcomplete／cancel／end、AppControllerコマンドを共通契約として利用します。
全面的なFeature-first移行と機能登録ファイルは今回は作成していません。
資源を閉じるcallbackは同期的な後始末に限定し、価格・保存処理を混在させない規約を維持してください。
iPad実機確認は未実施です。各操作・食事の置き換え・モーダル完了中・画面終了・再読込を後日確認してください。
