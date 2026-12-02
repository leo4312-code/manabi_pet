# 第5段階A お世話機能の独立化

第4段階の実装コミット `1680556688dc10c1fcdaf72cc6cde19174b590a4` と、その後の文書コミットを含む `refactor/care-coordinator` の最新head `8e18ca32c72ecc49e98b70e5136930d78d51f72d` を基準にした。作業ブランチは `refactor/care-features`。

## 機能と依存関係

| 機能 | IDとポリシー | 責務 | 主な依存先 |
| --- | --- | --- | --- |
| なでなで | `petting`・`incidental`。タップは `tap`・`incidental` | ジェスチャー、タップとストロークの反応、表情順 | `PettingGesture`、`PettingReactions`、`FuwamaruExpressions`、Controllerの `tapPet`／`pet` |
| 食事 | `feeding`・`replaceableTimed` | 在庫付きメニュー、食べ物の選択、2.4秒の演出 | `AppState` の在庫、Controllerの `feed`、`PetReaction` |
| お風呂 | `bathing`・`exclusiveModal` | お世話メニューの入口、洗う・流す・乾かす操作、完了演出 | `BathingDialog`／`BathingSession`、Controllerの `completeBath` |
| お昼寝 | `napping`・`exclusiveModal` | ホームのショートカット、寝る・起きる操作と起床時の反応 | `NapDialog`／`NapSession`／`NapWakeReactions`、Controllerの `completeNap` |
| おもちゃ | `toy`・`incidental` | ホームのショートカット、所有状態付きメニュー、遊ぶ反応 | Controllerの `owned`／`playToy`、`PetReaction` |

各機能の `entry.dart` は操作ポリシーと開始処理を公開し、メニューに出る機能はボタンまたはショートカットの情報も公開する。`app/care_feature_registry.dart` が各entryを静的に登録し、お世話メニューを食事3種 → お風呂の順に組み立てる。なでなでとタップはキャラクター操作のまま。ホームの6ボタンの順序を維持する。

`features/care/care_feature.dart` の `CareContext` は共有Controller、Coordinator、共通表示のコールバックを渡す。お風呂とお昼寝で共通のモーダル手順もここに置いた。Lease解放時にControllerの操作セッションを閉じ、キャンセル・破棄時は対象の表示中のRouteを終了する。完了後もRouteを閉じるまで排他を維持する。永続状態の変更はAppController、排他の判断と古いタイマーの無効化はCareCoordinatorで引き続き行う。

## 移動・新規ファイル

| 種別 | ファイル |
| --- | --- |
| 登録と共通接続 | `lib/app/care_feature_registry.dart`、`lib/features/care/care_feature.dart` |
| 機能の入口 | `lib/features/care/{petting,feeding,bathing,napping,playing}/entry.dart` |
| なでなでへ移動 | `petting/petting_service.dart`、`petting/pet_interaction.dart` |
| お風呂へ移動 | `bathing/bathing_session.dart`、`bathing/bathing_dialog.dart` |
| お昼寝へ移動 | `napping/nap_session.dart`、`napping/nap_dialog.dart` |
| 画面での接続 | `lib/features/home/presentation/{home_screen.dart,widgets/home_menu.dart,widgets/home_room.dart}` |
| テスト | `test/care_feature_registry_test.dart`。既存の結合テストは登録済み機能の公開入口への呼び出しに移行 |

移動したモデルとWidgetの旧importパスには互換exportを残した。HomeScreenはController・Coordinatorの注入と所有権、Leaseの所有と破棄、部屋、共通の表情・ジャンプ表示、ナビゲーション、学習とショップを担当する。分離前は **1,344行**、分離後は **1,066行**（`wc -l`）。

## 次の段階に向けた残課題

- 第5段階Bに向けて、HomeScreenに残る学習の進行・画面と、各分野の出題処理の境界を切り出す。旧importの互換exportの整理は参照元の移行後に行う。
- 着せ替えなど報酬のないモーダルを追加する場合は、既存の排他ポリシーを利用する。今回の共通モーダル手順は、お風呂・お昼寝の完了セッションを扱う。
- iPadで、ホームのメニュー順、タップ・なでなで、食事の置き換え、入浴と昼寝の完了・キャンセル、再読み込み後の保存値を実機確認する。

## 自動検証

2026年12月2日、Flutter 3.50.0 / Dart 3.14.0 で確認。

| コマンド | 結果 |
| --- | --- |
| `flutter pub get --enforce-lockfile` | 成功。ロックファイル差分なし |
| `flutter analyze` | 指摘なし |
| `flutter test --reporter expanded` | 全209件合格。既存207件の検証に、登録ID・ポリシーとメニュー表示順の2件を追加 |
| `flutter build web --release` | 成功。`build/web/` に出力 |

既存の結合テストで、各機能の起動と終了、入浴・昼寝の排他、食事中の制御、完了時の親密度、キャンセル時の無加算、連続操作・古いcallback、Home再描画時の状態、旧保存との互換性を確認した。旧Home内部メソッドを直接呼んでいたテストは型付きの公開入口へ切り替え、拒否や副作用の検証は維持した。

## GitHub

- 実装・検証コミット [c484e02aa0a9c6b7e9f5fbea2b1609494f8446c3](https://github.com/leo4312-code/manabi_pet/commit/c484e02aa0a9c6b7e9f5fbea2b1609494f8446c3)
- [Draft PR #12](https://github.com/leo4312-code/manabi_pet/pull/12) の対象は `refactor/care-coordinator`
