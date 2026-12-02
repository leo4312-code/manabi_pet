# まなびペット：保守性・並行開発性の改善計画

調査日：2026-12-02。今回は文書のみを作成し、アプリコード、保存データ、依存関係、CI設定は変更しない。

## 1. 推奨方針と調査対象

推奨するのは、保存処理の抽出 → 画面の抽出 → 保存対象状態の一元化 → お世話の共通契約の固定 → Feature-firstへの移動、の段階的な移行である。
新しい状態管理パッケージは導入せず、Flutter標準の `ChangeNotifier`、`ListenableBuilder`、必要に応じた `InheritedNotifier` を使う。

保存対象状態の所有者は `AppController`、一時的なお世話の排他制御は `CareCoordinator`、SharedPreferencesへの読み書きは `AppStore` の実装に分ける。
なでなで・お風呂・お昼寝は、自分の状態遷移と画面を所有し、共通の契約を通して開始・完了を通知する。
フォルダーを増やすだけでなく、各機能がホーム画面の状態変数や保存処理を直接変更しないことを目標にする。

### 基準コミット

| 対象 | コミット | `lib/main.dart` | `_HomeScreenState`のメソッド | 有効なDartファイル / テストファイル |
|---|---|---:|---:|---:|
| 最新main | `146bc8417431150cef14fb5b15a8e370d8e2855f` | 1,504行 | 45 | 12 / 10 |
| 3機能統合版 | `575c33fba5ba1cdca02590394848b167939079eb` | 1,644行 | 50 | 19 / 21 |

行数は空行・コメントを含む物理行数。メソッド数は `_HomeScreenState` 内の宣言数で、コンストラクター、別クラス、トップレベルの `main()` は含めない。
有効なDartファイル数から `lib/main_backup_v04.dart`、`lib/main_backup_v12.dart` を除外した。テストファイル数は `*_test.dart` のみで、補助ファイルを含めない。

mainはまだ3機能を含まない。PR #2（なでなで）、#3（お風呂）、#4（お昼寝）は未マージで、統合版はDraft PR #5である。
この計画文書のPRはmainを基準とし、機能コードを含めない。実装を始める際は、実機確認後の採用コミットを明示する。統合版を採用する場合は、その承認済みコミットを全作業の共通基準とし、古いmainと混在させない。

調査根拠：

- [mainのソース](https://github.com/leo4312-code/manabi_pet/blob/146bc8417431150cef14fb5b15a8e370d8e2855f/lib/main.dart)
- [統合版のソース](https://github.com/leo4312-code/manabi_pet/blob/575c33fba5ba1cdca02590394848b167939079eb/lib/main.dart)
- [統合版の成功したCI](https://github.com/leo4312-code/manabi_pet/actions/runs/46786683452)：解析、全90件のテスト、Webビルド、ロック固定の依存解決が成功。今回の文書作成時に再実行した結果ではない。

## 2. 現状の責務と依存関係

### クラスと主要メソッド

`ManabiPetApp` はMaterialAppとテーマの設定、`HomeScreen` はStatefulWidgetの入口、`_HomeScreenState` は以下のほぼすべてを担当している。
表の行番号はmain / 統合版の開始行を示す。

| 責務 | 主要メソッド | 開始行の例（main / 統合版） |
|---|---|---|
| 初期化・読み込み | `initState`, `_load` | 96 / 108、101 / 113 |
| 保存 | `_save` | 247 / 259 |
| 演出と優先制御 | `_jump`, `_react`, `reactToTap` | 319 / 331、331 / 344、363 / 377 |
| なでなでの反応・加算 | `reactToPetting` | mainなし / 399 |
| 学習ナビゲーション | `openLearning`, `_openLevelSelection`, `_openKanaRows` | 500 / 527、620 / 647、738 / 765 |
| 学習の記録・報酬 | `_complete`, `_recordActivity`, `_recordCompletion`, `_recordKanaLetter`, `_completeKanaRow`, `_reward` | `_complete`: 686 / 713 |
| 学習ゲームの起動 | `openCountingGame`, `openShapeGame`, `openChoiceGame`, `openHiraganaGame` | 860 / 887、702 / 729、716 / 743、844 / 871 |
| 保護者レポート | `_openParentReport`, `_progressSummary` | 421 / 448、536 / 563 |
| 商品購入・在庫 | `_owned`, `_buy`, `openShop` | 1057 / 1084、1066 / 1093、1099 / 1126 |
| おもちゃ | `_playToy`, `openToys` | 1155 / 1182、1170 / 1198 |
| 家具配置 | `openRoom`, `_roomToggle` | 1205 / 1234、1242 / 1271 |
| 食事 | `openCare`, `_careRow`, `_feedItem` | 1257 / 1375、1280 / 1414、1297 / 1431 |
| お風呂 | `openBath`, `_completeBath` | mainなし / 1286、1320 |
| お昼寝 | `openNap`, `_completeNap` | mainなし / 1329、1365 |
| ホームの描画 | `build`, `_cozyRoom`, `_pill`, `_menuButton` | 1327 / 1462、1397 / 1535 |

「かず」のゲームはダイアログの問題生成・選択状態・ヒント・報酬処理までmainにある。他の3ゲームファイルも、問題生成とFlutterの画面が同じファイルにある。
`_buy()` が `StateSetter refresh` を受け取るように、ドメイン処理とダイアログの再描画が結び付いている。`_load()`、`_save()` は保存対象の全種類を知る。

### 現在の依存の流れ

```mermaid
flowchart TD
  Home[HomeScreen State: UI・状態・操作・保存]
  Games[games: 問題生成とダイアログ]
  Rules[services: 報酬・カタログ・反応・出題補助]
  Care[お風呂・お昼寝・なでなでのモデル]
  Widgets[widgets: キャラクター・操作・ダイアログ]
  Prefs[SharedPreferences]
  Home --> Games
  Home --> Rules
  Home --> Care
  Home --> Widgets
  Home --> Prefs
  Games -->|onActivity・onCompleted・onLetterResult| Home
  Widgets -->|onTap・onPet・onCompleted| Home
```

分離できている部分もある。`RewardService`、`QuestionRotation`、`BathingSession`、`NapSession`、`PettingGesture` などのロジックはすでに小さい。
これらは原則そのまま再利用し、アルゴリズムを改変せずに境界を整える。

### 共有状態

| 種類 | 現在の所有者・例 | 問題・維持すべき性質 |
|---|---|---|
| 永続状態：13項目 | coins、friendship、食べ物3種、所有5種、配置3種 | 学習・購入・お世話から同じ値を更新する |
| 永続状態：5項目 | 分野別完了／再選択／ヒントの3マップ、最近の分野と日時 | 過去データから回数を推定しない |
| 永続状態：15項目 | 5分野のクリア集合・日時、かな行の集合・日時、文字別3マップ | レベル／行／文字別の意味を混同しない |
| 一時的な共通状態 | mood、effect、heldItem、message、jumping、演出世代番号、Gate、浴／昼寝フラグ | 保存しない。古いタイマーが新しい操作を終了させない |
| 機能内の一時状態 | 泡・シャワー・タオルの進捗、昼寝の段階、なでなでの距離・間隔 | ダイアログ／操作終了時に破棄する |
| 生成器の寿命 | HomeのcountRotation・反応選択器、各ゲームのセッション内Rotation | `build()` ごとに作り直すと出題・セリフの重複回避が変わる |

保存対象は合計33項目。画面から読み書きできる可変Map・Setが多く、状態を別オブジェクトへコピーするだけでは二重管理になりやすい。
`_save()` は全状態を複数キーへ順番に書き、呼び出し元の多くは完了を待たない。現時点の不具合と断定するものではないが、責務抽出時には書き込み順序と失敗の扱いを明示する必要がある。

### マージ競合が集中した理由

3機能とも、mainのimport、状態フィールド、`_react()`、食事／おもちゃのガード、開始／完了メソッド、メニューを変更した。
ファイルをホーム画面へ移すだけでは、この集中先が `home_screen.dart` に変わるだけである。共通の操作契約と、機能登録を担当する1つの統合地点も必要になる。

## 3. 推奨するFeature-first構成

以下は最終的な配置案であり、このタスクで作成するコードではない。小さい機能に空の層や抽象クラスを機械的に追加しない。

```text
lib/
  main.dart                         # 起動だけ
  app/
    app.dart                        # ManabiPetApp・テーマ
    bootstrap.dart                  # Store・Controllerの生成と破棄
    app_scope.dart                  # 必要になれば標準InheritedNotifier
    care_feature_registry.dart      # 統合担当が管理するメニュー／機能登録
  core/
    model/
      app_state.dart                # 唯一の保存対象スナップショット
      learning_progress.dart        # 分野ID・進捗・記録の共有型
    application/
      app_controller.dart           # ChangeNotifier・唯一の更新入口
      learning_updates.dart         # 学習結果の純粋な更新規則
      inventory_updates.dart        # 購入・在庫・配置の純粋な更新規則
    persistence/
      app_store.dart                # load/saveの小さいインターフェース
      shared_preferences_app_store.dart
      legacy_save_codec.dart        # 現行キー・型・初期値への変換
      save_keys.dart                # 既存キーの一覧と組み立て
    care/
      care_coordinator.dart         # 排他制御・操作の寿命
      care_lease.dart               # 操作ID・世代・終了契約
    rules/
      reward_service.dart           # 既存の共通報酬規則
    catalog/
      pet_catalog.dart              # 既存商品・価格・親密度段階
  shared/
    pet/
      fuwamaru.dart                  # 画像・汎用演出の描画
      pet_visual.dart               # 表示用の値。保存状態を変更しない
  features/
    home/presentation/              # HomeScreen・部屋・ヘッダー・メニュー
    care/
      feeding/                      # entry.dart、食事メニュー・反応
      petting/                      # entry.dart、距離判定・操作Widget
      bathing/                      # entry.dart、BathingSession・Dialog・描画
      napping/                      # entry.dart、NapSession・Dialog・寝顔描画
      playing/                      # entry.dart、おもちゃメニュー・反応
    learning/
      counting/                     # 問題モデルとダイアログ
      shape/
      choice/                       # なかまわけ・ならびかた
      hiragana/                     # 問題・音声・ダイアログ
      presentation/                 # 分野／レベル選択
    shop/presentation/
    room/presentation/
    parent_report/                  # 日時整形・レポートの表示
test/
  core/                             # 保存互換性・更新・排他制御
  features/                         # lib/featuresと対応する配置
  integration/                      # 複数機能・保存・ナビゲーション
  support/                          # 操作補助・Fixture
docs/
```

`core` はこのアプリ全体で共有する状態・規則であり、汎用フレームワークにはしない。
中央のControllerを別の巨大ファイルにしないため、既存の報酬／カタログを再利用し、学習・在庫の状態変換は純粋な関数へ分ける。ただし書き込みの所有者は増やさない。

### 依存方向

```mermaid
flowchart LR
  App[app: 構成・登録] --> Home[home: 表示とナビゲーション]
  App --> Features[各feature: UIと局所モデル]
  Home --> Core[core: 状態・コマンド・お世話契約]
  Features --> Core
  Features --> Shared[shared: 汎用のキャラクター表示]
  Core --> Store[AppStore実装: SharedPreferences]
```

- featureは他feature、`main.dart`、`HomeScreenState` をimportしない。
- coreとsharedはfeatureの画面、`BuildContext`、`Navigator` を知らない。
- 全機能をimportするのはappの構成・登録ファイルだけ。Homeは渡されたメニュー項目と開始コールバックを表示する。
- SharedPreferencesを直接importするのは保存実装だけ。
- 寝顔描画をnappingへ移す場合、sharedのFuwamaruがnappingをimportする形にはしない。featureから汎用の描画Decorator／Overlayを渡す。最初は現行の描画APIをそのまま移し、この変更は別段階にする。

## 4. 画面・状態・保存の分離契約

### 保存対象状態：AppController

最初はコンストラクターから依存を渡し、画面を `ListenableBuilder` で更新する。深いWidget階層で受け渡しが負担になる場合だけ `InheritedNotifier` を使う。
Controllerはbootstrapで一度生成し、画面の再描画で作り直さない。

`AppState` は不変の値とし、Map・Setもコピーして読み取り専用にする。公開フィールドへの直接加算、Mapへの直接書き込み、Widget側の値の再コピーを禁止する。
coins、friendship、inventory、learningを1つの現在状態から読む。各featureに別々の残高・親密度・進捗Notifierを作らない。

更新入口は、購入、食事、家具配置、学習完了、文字別解答、お世話完了といった意味のあるコマンドにする。
購入では残高と在庫、学習では報酬と進捗と記録を、現在の状態からまとめて計算し、1回の状態更新と通知にする。`StateSetter` や `BuildContext` を引数にしない。
完了IDを同期的に受理してから保存を予約し、保存待ちの連打でも再加算しない。失敗した保存の再試行では、報酬コマンドを再実行しない。

### 一時的なお世話状態：CareCoordinator

全体で1つの操作権 `CareLease` を発行し、操作ID・世代・有効期間を管理する。各featureの段階は引き続き局所モデルが所有する。
Gate、浴中、昼寝中を別々の所有者が書き換える方式をやめ、全体の実行中操作を唯一の判断元にする。

| 現在の状態 | 次の操作の扱い |
|---|---|
| 通常 | タップ・なでなで・食事・おもちゃ・お風呂・お昼寝を許可する |
| 食事中 | タップ・なでなで・おもちゃを無視し、浴／昼寝の開始を拒否。別の食事への置き換えは許可する |
| お風呂／お昼寝中 | 自分の画面内の操作以外は拒否。完了表示中もホームへ戻るまで保持する |
| キャンセル／画面終了 | 自分の操作権を解除。報酬なし。古い終了通知で新しい操作権を解除しない |

`finishCare()` を任意のfeatureから呼ばせず、発行された操作権に対して終了する。古いタイマー・完了通知はIDと世代が一致しなければ無視する。
ジャンプと反応の世代制御を維持し、Timer／AnimationControllerは所有者の終了時に破棄する。アニメーションの毎フレーム通知をAppControllerや保存へ流さない。

feature内の `claimCompletion()` は維持し、共通のコマンド側でも操作IDの受理を一度だけにする。
受理記録はアプリ内の操作寿命に限定して管理し、終了済み操作を無制限に保持しない。新しい永続キーや跨プロセスの厳密なexactly-once保証は導入しない。
旧Gateを移行中に残す場合も、新旧2つの実行中状態へ同時に書き込む方式は避ける。

### 機能登録

各featureは `entry.dart` で安定したID、表示情報、開始処理、操作ポリシーを公開する。
操作ポリシーは「通常の反応」「置き換え可能な時間制のお世話」「終了まで排他的な画面」のような既存の少数の種類で表し、新機能ごとのif分岐をCoordinatorへ追加しない。
完了結果は操作IDと結果を通知し、実際の加算は共通の更新入口へ集約する。タップ／なでなで+1、食事+3／ケーキ+5、おもちゃ+2／くま+3、浴+3、昼寝+2を変更しない。

静的な機能一覧には登録編集が残る。自動ファイル探索、コード生成、EventBusは導入しない。
`app/care_feature_registry.dart` の編集は統合担当に限定し、並行作業者は自分のentryだけを作る。競合をゼロにするのではなく、制御された小さい統合地点へ限定する。

### 保存：AppStoreとLegacySaveCodec

現在の `SharedPreferences` APIを使い続け、DB、単一巨大JSONキー、別のPreferences APIへの移行は同時に行わない。
`load`／`save` を小さい `AppStore` インターフェースにし、テストではFakeを注入する。キーと型への変換はLegacySaveCodecが一括して担当する。

読み込みは一度だけ完了させ、読み込み中は現行同様に操作を許可しない。読み込んだ初期値を自動で保存しない。
保存は変更時の不変スナップショットを直列キューへ入れ、古いスナップショットが後から最新値を上書きしないようにする。
テスト用の `flush()` で予約済み保存を待てるようにする。前の保存が失敗しても後続を永久停止させず、失敗を呼び出し側から把握できるようにする。

これは同一アプリインスタンス内の順序保証であり、SharedPreferencesの複数キー書き込みをDBトランザクションに変えるものではない。
強制終了中の部分保存、複数Safariタブ間の競合、終了直前の永続化保証を強化する場合は、保存形式変更を含めた別計画で扱う。

## 5. 保存データと既存動作の互換性

既存のキーを改名・削除せず、型、初期値、日時形式、JSONの意味を維持する。
`v10`／`v11` は現行の記録キーであり、リファクタリング用の新しいスキーマ番号に置き換えない。

| キー群 | 型・意味 | 移行時の確認 |
|---|---|---|
| `coins`, `friendship`, `apples`, `strawberries`, `cakes` | 整数 | 初期値20、0、1、0、0。親密度の上限処理は更新時に行い、読み込み時の値を勝手に補正しない |
| `has_ball`, `has_plant`, `has_teddy`, `has_rug`, `has_lamp` | bool・所有 | 初期値false、既存の商品IDを維持 |
| `plant_placed`, `rug_placed`, `lamp_placed` | bool・配置 | plantのキー欠落時はhasPlantを使う。rug／lampはfalse |
| `cleared_levels` と `shape/sorting/pattern/kana_cleared_levels` | StringList・レベル集合 | countingには接頭辞がない。数値文字列の解析と集合の意味を維持 |
| `last_clear_<level>` と `shape/sorting/pattern/kana_last_clear_<level>` | ISO 8601文字列 | LV1～3。`DateTime.tryParse` と `toIso8601String` を維持し、UTC化や表示日時の再解釈を同時にしない |
| `kana_lv1_cleared_rows`, `kana_lv1_row_last_clear_<row>` | StringList／日時 | 行は0～9。レベルのクリア集合と別管理 |
| `kana_letter_attempts_v1`, `kana_letter_first_try_v1`, `kana_letter_hints_v1` | JSON文字列・文字→整数 | int値の取り込み、欠落／不正JSON時の空の履歴を維持 |
| `v10_completions_<subject>`, `v11_mistakes_<subject>`, `v11_hints_<subject>` | 整数 | subjectはcounting／shape／sorting／pattern／kana。未存在時0 |
| `v10_latest_topic`, `v10_latest_activity` | 分野文字列／日時 | 未記録時null。過去のクリア集合から推定しない |

通常の範囲で最大64個のキーになるが、日時等は値が存在する場合だけ保存される。全64個が初期状態で存在するという意味ではない。
未知の旧キーは残す。保存時の全消去、存在しない日時キーの自動remove、読み込み時の自動修復保存をしない。
単なる形式抽出と、壊れたデータの修復／範囲外値の正規化は別の変更にする。現行で保証されない型違いへの耐性を、今回の移行だけで保証したことにしない。

次の動作もキー互換だけでは守れないため、特性テストで固定する。

- 学習初回報酬はLV×10。再クリア25%、前回から48時間以上なら50%、端数は現在のroundを使う。完了時の計算時刻を維持する。
- かなLV1は行単位で報酬を持ち、行の完了でLV1のレベル記録も追加する。全10行完了をLV2解放条件に変更しない。
- 分野の完了回数・再選択・ヒントはセッション完了分を記録する。ヒントは問題内で重複カウントしない。
- 文字別attemptsは正解して次へ進んだ問題ごとの記録で、全ての不正解タップ数ではない。ヒントなし初回正解の条件も維持する。
- かなは問題ごとの記録を保存するため、途中終了しても解答済み文字の履歴は残る。「セッション完了時だけ保存」へ統合しない。
- かずは1問、かたち／なかまわけ／ならびかたは3問、かなLV1の行は3問または5問、LV2／3は3問という現行構成を維持する。
- 商品価格、食べ物の消費、家具の所有と配置、食事の置き換え、キャンセル時の無加算を変えない。

## 6. 段階的な移行計画

各段階を小さいPRにし、機械的な移動と振る舞い変更を同じPRへ混ぜない。実装の許可やmainへのマージをこの文書で代行しない。

| 段階 | 最小の作業 | 必要なテスト・完了条件 |
|---|---|---|
| 0：基準固定 | 実機確認済み基準、SDK、キー一覧、既存動作を固定。共有APIの小さい設計を合意 | 統合版の90件を基準にし、保存Fixtureとキー欠落時の期待値を追加。mainを使う場合は既存のimport指摘2件を別途扱う |
| 1：保存抽出 | `_load`／`_save` をStoreとCodecへ移す。Homeの所有状態と保存タイミングは維持。Snapshotは保存用の値であり第2の現在状態にしない | 全キーのread/write、未知キー、不正JSON・日時、plantのfallback、読み込み時に保存しないこと。旧版／新版で保存を相互に読めること |
| 2：入口と画面抽出 | ManabiPetAppとHomeScreenを移動し、mainを起動だけにする。ヘッダー・部屋・メニューを引数付きWidgetへ抽出 | Homeの表示・ナビゲーション・閉じる／戻る・食事・3機能の既存テスト。状態・アニメーション・生成器の寿命を維持 |
| 3：保存対象の一元化 | AppStateの所有をAppControllerへ一度だけ移す。購入・学習・お世話の更新を意味のあるコマンドへ移す | 残高不足、購入重複、在庫消費、報酬境界、レベル／行の解放、文字別記録、保存順序、保存失敗後の後続処理、連打。Homeに同じ値のコピーや書き込みを残さない |
| 4：お世話契約固定 | Gateとmodalフラグ・世代番号をCoordinator／操作権へ集約。既存の局所モデルは維持 | 食事置き換え、浴／昼寝の相互排他、完了表示中のロック、古いclose／Timer／ジャンプ、キャンセル、dispose、二重完了、読み込み前の拒否 |
| 5：Feature-first移動 | 1機能ずつ既存のサービス・Widgetを移し、entryを追加。Countingをmainから切り出す。各問題Factoryも画面と分離 | 移動の前後で外から観測できる結果を一致させる。46文字・10行、正解の一意性、形／色／大きさ、並び方、音声・画像パス、字幕・反応、同じ保存値 |
| 6：互換ラッパー整理 | テストとimportを移行先へ揃え、暫定export／転送メソッドを削除。境界ルールと登録規約をCIへ追加 | 禁止import、直接Preferences使用、feature間参照、重複登録IDを検出。全機能の結合テストとWebビルド、同一配信元での実機再読込 |

段階1～2では、既存の `package:manabi_pet/main.dart` やサービス／Widgetのimportが壊れないよう、必要な公開クラスだけを暫定exportできる。
AppController移行時にはHomeに読み取り専用の転送getterを一時的に残せるが、保存対象の二重コピーや二重更新は残さない。
現在の一部テストはdynamicなHome Stateのメソッドに依存している。期待する振る舞いは維持しつつ、型付きControllerの単体テストと画面の操作テストへ段階的に置き換える。

段階3では33項目の所有をまとめて移すため、段階1で保存用の構造とFixtureを先に用意し、必要なコマンドを揃えてから切り替える。
前半だけ新Controller、後半は独立したHomeの可変フィールドという中途半端な所有状態を公開しない。読み込み・保存の新旧実装を同時に書き込み運用しない。

各コード段階で `flutter analyze`、`flutter test`、`flutter build web --release` を実行する。
SDKは成功した基準のFlutter 3.50.0を使い、CIの依存解決は `--enforce-lockfile` を維持する。SDK変更は別PRで最小のロック差分を検討し、移動PRで依存を大幅更新しない。
現在のプラットフォーム、assets、画面文言は初期の移動PRで変更しない。

## 7. Codexの並行開発規約

1. 全作業に基準コミット、使用SDK、契約の版、許可する変更パス、必須テストを明記する。リファクタリング途中の異なる段階から機能を実装しない。
2. 共有境界を段階4まで先に固定し、その後にfeature単位で作業を分担する。同じ共有ファイルを複数の機能担当へ同時に渡さない。
3. 新しいお世話の通常の変更範囲は `features/care/<name>/` と対応するテスト・専用アセット。main、Home、AppController、保存Codecへ機能別のif分岐を足さない。
4. 機能登録は統合担当が `app/care_feature_registry.dart` にまとめて追加する。登録IDは安定した固有値、表示順は明示値を使う。集約ファイルへの大量のbarrel exportを増やさない。
5. 保存スキーマ、共通API、商品カタログ、新しい表情／アセット契約の変更が必要なら、機能PRに散在させず、共有契約PRとして先にレビューする。
6. 機能は操作権の開始・完了・キャンセルを通知するだけにし、共有フラグ、coins、friendship、進捗、Preferencesを直接書かない。
7. Controllerや生成器を `build()` で生成しない。Timer／AnimationControllerは所有者が破棄し、遅延通知は有効な操作IDを持つことを必須にする。
8. 時計と乱数は必要な箇所に注入できるようにする。既存の `Random` 注入や明示的なnowを活用し、実時間のsleepに依存するテストや外部ライブラリを増やさない。
9. 関係のない整形、バックアップ削除、SDK更新、全ファイルのimport変更を機能PRへ混ぜない。ファイル移動は履歴を追える小さいPRで行う。
10. feature→他feature／app、core／shared→feature／画面、保存層以外→SharedPreferencesのimportを境界テストで検出する。相対importもURIを解決して判定し、全ファイルの単純な文字列検索だけで済ませない。
11. 共有ファイルの競合は片方を捨てず、各機能のテストと結合テストで解消を確認する。mainへ直接コミット・マージせず、統合ブランチで検証してからレビューする。

境界チェックはDart標準のファイル／URI処理で小さく実装できる。現在の未使用バックアップDartは到達するアプリソースから区別し、移設・解析除外は別の整理PRにする。
行数だけを品質ゲートにしない。mainは起動だけ、Homeは表示とナビゲーションだけ、共有Controllerは更新契約だけ、という責務でレビューする。

## 8. リスクと検証の重点

| リスク | 対応・必要な検証 |
|---|---|
| 抽出先が新たな巨大な中心になる | 共通Controllerは唯一の更新入口に限定し、純粋な更新関数と機能内モデルを分ける。登録編集は統合担当に限定 |
| 二重状態／二重保存 | 所有を一度だけ切り替える。全getterの読み元と保存入口を確認し、連続する複数操作後のFixtureを比較 |
| キー欠落・型・初期値の変化 | 旧キー一覧を基準の入力として固定し、新旧Codecの往復と未知キーの保持をテスト |
| 保存の追い越し／失敗 | FakeStoreで意図的に遅延・失敗させ、古い状態の後書きと後続停止を検出。再試行で報酬を重ねない |
| 古い操作が新しい状態を解除 | 世代付き操作権、破棄処理、旧close通知・Timer・連打・再開始のテストを必須にする |
| 記録の意味が変わる | 問題単位とセッション単位を分け、かな途中終了の履歴、行報酬、完了時刻、ヒント重複防止を固定 |
| 再描画で局所モデルが初期化される | Controller／Session／Rotation／反応選択器の寿命を指定し、再描画・戻る・連続セッションを確認 |
| 表示だけが退行する | 画像パス、寝顔Overlay、上下運動、iPad縦横、音声ボタンを確認。データ／演出の分離で毎フレーム保存を防ぐ |
| 異なるSDKによるロック差分が混入 | SDK固定、ロック固定の依存解決、失敗原因の分類。コード移動とSDK互換性対応を別PRにする |
| mainと未マージ統合版の取り違え | 基準SHAと取り込んだ機能をPRへ明記し、90件の統合動作を基準にした計画を古いmainだけで完了扱いにしない |

最初の実装単位は段階0～1とし、保存互換のFixtureを確立してから次へ進む。
今回の成果物はこの計画文書のみである。予定したコード・テスト・状態管理方式はまだ実装しておらず、mainと既存の機能／統合PRは変更しない。
