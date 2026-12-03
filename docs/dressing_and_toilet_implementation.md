# 着せ替えとトイレ・手洗い

## 作業基準

最新の動作確認済み統合ブランチ `integration/ipad-test-v1` の `b9b1f8b`（[PR #14](https://github.com/leo4312-code/manabi_pet/pull/14)）を基準とした。第5段階Aと刷新後のキャラクター9枚は、この基準に含まれる。Codespacesから直接使えるよう、同じ基準のセットアップ `085e3bb`（[PR #15](https://github.com/leo4312-code/manabi_pet/pull/15)）をfast-forwardで取り込んだ。着せ替え・トイレは素材まで制作済みだった。[素材ブランチ `a6305a1`](https://github.com/leo4312-code/manabi_pet/tree/a6305a1/design/fuwamaru) の透過PNGをアプリ用ディレクトリに取り込んだ。

## 着せ替え

ホームの「おせわ → きせかえ」で、帽子・リボン・ポシェットを各1点ずつ同時に装着できる。選択中の状態は画面上部のプレビューへ即時反映し、各カテゴリの「はずす」で外せる。無料でコイン・親密度の変化なし。

| カテゴリ | `assets/dressing/` の画像 |
| --- | --- |
| ぼうし | `hat_beret.png`、`hat_pointed.png`、`hat_straw.png` |
| リボン | `ribbon_pink.png`、`ribbon_yellow.png`、`ribbon_blue.png` |
| ポシェット | `pouch_flower.png`、`pouch_bear.png` |

素材は724 × 724 pxの共通キャンバスに配置済み。描画時は本体の正方形領域と中心・倍率1.00を合わせる。順序は、本体 → ポシェット → 帽子 → リボン → 既存の効果。元のPNGは加工していない。立ち姿（通常）のみ装着を表示し、なでなで・食事など表情が変わる間や、お風呂・お昼寝・トイレ専用シーンでは一時的に隠す。

`AppController.setAccessory` が `OutfitSlot` ごとに選択を更新し、既存の保存キュー・`AppStore` を通して `fuwamaru_outfit_v1` に小物IDの文字列リストを保存する。旧データでキーがなければ未装着。最後の小物を外したときは空リストを保存する。未知・不正なIDは読み飛ばす。

## トイレ・手洗い

ホームの「おせわ → トイレ」で、座る（約0.65秒）→ 流すボタンを押す（約0.85秒の演出）→ 蛇口を押す（約1.4秒の泡と水滴）→ 完了の順に進む。ボタンと蛇口はイラスト内の丸い枠、および下の大きなボタンから操作できる。「おへやへ」で途中でも終了でき、完了前の中断は報酬なし。完了すると親密度に **+2**（上限は既存仕様）を一度だけ反映する。コイン報酬なし。再実行時も完了すれば同じ報酬。

| 場面 | 画像 |
| --- | --- |
| 座る・流す | `assets/toilet/{toilet,fuwamaru_sitting,flush_button}.png` |
| 手洗い | `assets/toilet/{fuwamaru_washing,sink_faucet,water_drops,soap_bubbles}.png` |
| 完了 | 最新版の `assets/characters/fuwamaru_happy.png` |

専用素材は左上 (0, 0)、倍率1.00、同一の724 × 724 pxのキャンバス。便器 → 座り姿 → ボタンと水流、または手洗い姿 → 洗面台 → 水滴と泡の順で描画する。操作中心は画面の正方形内で、流すボタンが約 (510, 351)、蛇口が約 (434, 489)（724 px基準）。水洗時は波のアイコンを動かし、手洗い時は既存の水滴と泡を動かす。

両機能を `CareFeatureRegistry` に登録し、既存の排他モーダル契約を利用する。トイレは `CareLease.complete` とControllerの `CareSession` が同じ完了を一度だけ処理する。退室後に残ったタイマーとコールバックからは加算できない。食事・お風呂・お昼寝のルール、既存の学習・ショップ・報酬・保存キーを維持する。トイレ専用の履歴キーは追加していない。効果音は追加していない。

## CodespacesとiPadでの確認

1. GitHubで `feature/dressing-and-toilet` を選び、**Code → Codespaces → Create codespace**。既存環境を使う場合は変更を保存してこのブランチへ切り替え、**Codespaces: Rebuild Container**。初期化後に `flutter --version` で3.50.0を確認する。
2. 下記コマンドをCodespacesのターミナルで起動し、**Ports** の3000番の転送URLを、権限のあるGitHubアカウントでiPadまたはスマホのSafariから開く。転送ポートの可視性はPrivateを使う。
3. 縦・横それぞれで「きせかえ」を開き、3カテゴリを付ける。カテゴリ内で切り替え、外す、再読み込みで復元を確認する。装着後に食事・なでなで・お風呂・お昼寝を試し、通常に戻ったら小物が再表示されることを確認する。
4. トイレの丸枠を直接タップして水を流し、蛇口をタップして手を洗う。連打、中断、完了後の再実行を試し、完了ごとに親密度が+2され、コインが増えないことを確認する。

```sh
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 3000 --no-web-resources-cdn
```

Codespacesの新規起動、実際のiPad・スマホのSafariでの表示とタッチ、および転送URLへのアクセスはCodex Cloud内では未検証。

## 自動検証

Flutter 3.50.0 / Dart 3.14.0で確認。

| コマンド | 結果 |
| --- | --- |
| `flutter pub get --enforce-lockfile` | 成功。ロックファイル差分なし |
| `flutter analyze` | 指摘なし |
| `flutter test --reporter expanded` | 全222件合格（既存218件＋追加4件）。機能登録の既存テスト2件は追加機能と既存順序を検証 |
| `flutter build web --release` | 成功。Web成果物内の素材15点は制作素材と一致 |
| Cloud Chromium | スマホ相当390 × 720で3カテゴリの装着と再読み込み後の復元を確認。タブレット相当1180 × 820でイラスト内のボタン・蛇口をタップして完了し、親密度+2が保存された |

追加テストは既存保存の読み込み・着せ替えの復元と全解除、全15枚のバンドル、狭い画面での切替・重ね描画・食事時の非表示、トイレの順序制御・連打・中断・再実行・他のお世話との排他を確認した。既存テストで学習、コイン、親密度、食事、なでなで、お風呂、お昼寝、ショップ、保存・復元も合格。

Cloudのブラウザー確認にはCanvasKitを同梱したビルドを使用。外部フォントの通信制限があるため、Cloud内の文字・絵文字の見た目はSafari実機で再確認する。

## GitHub

- 実装・検証コミット [3a65bafd9c4abfe3f8478b5f11a2872555a2e9dd](https://github.com/leo4312-code/manabi_pet/commit/3a65bafd9c4abfe3f8478b5f11a2872555a2e9dd)
- [Draft PR #16](https://github.com/leo4312-code/manabi_pet/pull/16) のベースは `integration/ipad-test-v1`
