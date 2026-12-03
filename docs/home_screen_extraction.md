# 入口・ホーム画面の分離：段階2

## 作業基準

- 第1段階の最新コミット：`8eb7d7731ec88d575897b4348016c6198685982b`。
- 第1段階の変更24ファイルがコミット・Push済みで、作業ツリーとリモートとの差分がないことを確認してから開始しました。
- 作業ブランチ：`refactor/home-screen-extraction`。
- SDK：Flutter 3.50.0 / Dart 3.14.0。
- PR #7は未マージで、統合ブランチに第1段階が取り込まれていないため、Draft PRのマージ先は `refactor/persistence-extraction` です。
- [設計資料の段階2](https://github.com/leo4312-code/manabi_pet/blob/29fadf8a7a29a1d0bd6f7f80b658c777f51fe671/docs/architecture_refactoring_plan.md)を基準にしています。古いmainから作業していません。

## 分離内容

| ファイル | 役割 | 行数 |
|---|---|---:|
| `lib/main.dart` | `runApp`と暫定exportだけ | 分離前1,539 → 分離後8 |
| `lib/app/app.dart` | ManabiPetApp、MaterialApp、テーマ、HomeへのStore注入 | 17 |
| `lib/features/home/presentation/home_screen.dart` | HomeScreen、既存の状態・操作・保存委譲・ナビゲーション、描画Widgetの組み立て | 1,400 |
| `lib/features/home/presentation/widgets/home_header.dart` | タイトル、コイン・在庫・親密度、保護者レポートの入口、表示用Pill | 62 |
| `lib/features/home/presentation/widgets/home_room.dart` | 部屋、家具、キャラクターとジェスチャーの表示、メッセージ | 119 |
| `lib/features/home/presentation/widgets/home_menu.dart` | 6つのホームメニュー。値と開始コールバックを受け取る | 110 |

行数は空行・コメントを含む物理行数です。mainの8行には公開APIを維持するための暫定exportも含みます。
全体の行数削減だけを目的とせず、状態の所有と表示の責務を分けています。

ヘッダー・部屋・メニューはStatelessWidgetで、必要な値とコールバックだけを受け取ります。
これらはAppStore、SharedPreferences、HomeScreen Stateを直接操作せず、状態・タイマー・乱数を作りません。
色、文言、余白、サイズ、メニュー順序、既存のGesture／Animation Widgetは維持しました。

## 第1段階と公開APIの維持

- AppStore、SharedPreferencesAppStore、LegacySaveCodec、SaveKeys、AppSaveDataの実装は変更していません。
- ManabiPetAppとHomeScreenの任意の `store` 引数をそのまま維持しています。通常起動は既存のSharedPreferences実装、テストはFakeStoreを使えます。
- `package:manabi_pet/main.dart` からManabiPetAppとHomeScreenを参照できるよう、移動先のクラスを暫定exportしています。二重定義ではなく同じ型です。
- 既存のテスト・Fixture・テスト補助は変更していません。新規テストは `test/home_screen_navigation_test.dart` のみです。
- 保存の呼び出し位置、キー・初期値・データ形式、学習・お世話・購入の処理は変更していません。

## State・Session・演出の寿命

`_HomeScreenState` のフィールドと描画前の操作メソッドを移動しています。
`_store`、Random、QuestionRotation、反応選択器、PetAnimationGateは引き続きStateに保持し、`build()` ごとに作り直しません。
反応とジャンプの世代番号、mounted判定、食事・お風呂・お昼寝の優先制御は維持しました。

HomeRoom内のPetInteractionとFuwamaruは同じ構造・安定した位置に置き、再描画のための新しいKeyを付けていません。
ジェスチャーの間隔・距離、キャラクターのAnimationControllerなどは既存のStateに残ります。
お風呂とお昼寝のSessionは既存Dialog Stateに残り、ホームの再描画で初期化しません。

追加テストはStateの同一性に加え、泡の途中進捗と睡眠段階がホーム・アプリ再描画後も維持されることを確認します。

## 検証

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web --release
```

追加する17件の確認内容：

- mainの暫定exportが移動先と同じ型であること、テーマ、Store注入、ヘッダーの値。
- 6つのメニューの開始・戻る操作と、不要な再読み込み・保存がないこと。
- 保護者レポートを長押しで開いて閉じられること。
- 5分野のレベル選択と戻る操作。画面外の項目は実際にスクロールしてから選びます。
- 親・アプリの再描画、家具表示の変更でもHome、PetInteraction、FuwamaruのStateが維持されること。
- お風呂・お昼寝中の背景再描画でもDialog State、泡の進捗、睡眠段階が維持されること。
- 小画面でスクロールしてメニューへ到達でき、画面の往復でレイアウト例外がないこと。

既存125件は削除・弱体化せずにそのまま実行します。依存追加、SDK変更、pubspec.lock更新、既存CIの変更は行いません。

2026-12-02に上記4コマンドの成功を確認しました。解析は指摘なし、全142件（既存125件＋追加17件）が合格し、Webリリースは `build/web/` に出力されました。
状態フィールドと描画前の操作コード、保存の呼び出し14か所は第1段階と一致しています。core/persistence、既存のgames・services・widgets・テスト／Fixtureは変更していません。

## 次の段階・残課題

- HomeScreenは表示の組み立てを委譲しましたが、保存対象の状態・お世話操作・学習やショップのダイアログ起動はまだ所有しています。
- AppControllerへの移行と保存の一元管理は段階3、CareCoordinatorは段階4、ゲームや各機能のさらなる分割は段階5で扱います。
- 機能登録や共通契約が未分離のため、HomeScreenに対する並行変更の競合はまだ完全には解消していません。
- 暫定exportは既存の呼び出し元・テストの移行後に整理します。
- 実機の見た目・音声・タッチ操作の確認は未実施です。iPadでは縦横表示、全メニュー、3つのお世話、保存復元を確認してください。
- mainと既存の機能PR、第1段階PRはマージ・クローズ・説明変更しません。
