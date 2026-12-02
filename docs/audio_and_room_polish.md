# BGM・効果音・部屋背景

作業ブランチは `feature/audio-and-room-polish`。着せ替えとトイレ・手洗いを含む `feature/dressing-and-toilet` の `84704d8`（[Draft PR #16](https://github.com/leo4312-code/manabi_pet/pull/16)）を基準にした。

## 音と表示

| 場面 | 追加素材と動作 |
| --- | --- |
| ホーム | `assets/audio/music/home.wav`。約19秒のやわらかい伴奏をループ。最初のタッチ以降、ホーム表示中かつアプリが前面のときに鳴る。ダイアログ・学習への移動やバックグラウンドで停止し、条件が戻ると再開 |
| 基本操作 | `tap.wav`（ホームメニューなど）、`purchase.wav`（購入成功） |
| 学習 | `success.wav`（正解・かずの必要数を選択）、`error.wav`（選択問題の不正解）、`coin.wav`（学習報酬） |
| お世話 | `eat.wav`、`toy.wav`、`petting.wav`、`bath.wav`、`nap.wav`、`dress.wav`、`flush.wav`、`wash.wav` |
| 部屋背景 | `assets/backgrounds/home_room.jpg`。壁、床、左の窓、右の小さな棚とクッション。中央のふわまると別レイヤーの家具・操作領域を保ち、画面幅によって端の装飾をクロップ |

BGMと効果音はこの作業で作った合成音源。効果音は `assets/audio/effects/` に格納し、既存の `audioplayers` を使う。BGMと操作音は別プレイヤーで、操作音は重ねず新しい音を優先。ひらがなの発音は学習用の別チャンネルで既存音源のまま再生する。

## 設定と保存

ホームの **「🔒 おとな」を長押し → 音の設定** でBGMと効果音を個別にON/OFF。キーのない旧データは両方OFFから始まる。`AppController` が設定を更新し、既存の保存キューと `SharedPreferencesAppStore` を通して `manabi_audio_v1` に有効な項目（`music`、`effects`）を保存する。すべてOFFへ戻すと空リスト。コイン、装着状態、学習履歴などの旧キーは同じ形式。

## 手動確認

1. ホームで「🔒 おとな」を長押しし、「音の設定」でBGMと効果音をONにする。ホームに戻り、最初のタップ後にBGMを確認する。
2. 学習の正誤とコイン獲得、ショップ購入、食事、なでなで、おもちゃ、入浴と昼寝の完了、着せ替え、トイレと手洗いで操作音を確認する。
3. ホームから学習・お世話に移るとBGMが止まり、ホームに戻ると再開することを確認する。ひらがなの発音ボタンは独立して鳴る。
4. 両設定を個別にOFFにし、Safariを同じURLで再読み込みして設定が復元されることを確認する。縦・横で背景、ふわまる、購入済み家具の配置を確認する。

## 残課題

学習・お世話専用のBGMは初期版の対象外。iPad Safari実機で音量バランス、ブラウザーの自動再生制限、バックグラウンド復帰を確認する。

## 検証結果

Flutter 3.50.0 / Dart 3.14.0。

| 検証 | 結果 |
| --- | --- |
| `flutter pub get --enforce-lockfile` | 成功。ロックファイル差分なし |
| `flutter analyze` | 指摘なし |
| `flutter test --reporter expanded` | 全226件合格（既存222件＋追加4件） |
| `flutter build web --release` | 成功。Web成果物の新規音源14点と背景1点を照合 |
| Cloud Chromium | 最初のタップ後にBGM再生、学習メニューで停止、タップ音再生、ホームへ戻ってBGM再開をブラウザーのメディア状態で確認。背景の読み込みも確認 |

追加テストで旧保存との互換性、設定の独立切り替えと復元、BGMの開始・停止・前面復帰、素材のバンドル、幅390 pxでの部屋と音設定の操作を確認。狭い画面で学習メニューの長いラベルが折り返せるよう、ボタンの固定高を最小高に変更した。CloudのChromiumでは配信制限に合わせて同じSDKの同梱CanvasKitを使用した。日本語・絵文字の実表示、聴感、iPad Safariは実機確認が必要。

## GitHub

- 実装・検証コミット [5acb8294329bcfacb3363e1b8f90f14db73d0fe7](https://github.com/leo4312-code/manabi_pet/commit/5acb8294329bcfacb3363e1b8f90f14db73d0fe7)
- [Draft PR #17](https://github.com/leo4312-code/manabi_pet/pull/17) のベースは `feature/dressing-and-toilet`
