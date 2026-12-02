# ふわまるのキャラクター画像刷新

第5段階Aの `refactor/care-features` を基準に、添付ZIPの9枚を既存の `assets/characters/` に差し替えた。基準・旧画像の保存先はコミット [`db9c0b1b3bc46c5e36d1c6ed8145563da34c3fc0`](https://github.com/leo4312-code/manabi_pet/tree/db9c0b1b3bc46c5e36d1c6ed8145563da34c3fc0/assets/characters)。旧版を戻す際は、そのコミットの `assets/characters/` を復元できる。

## 画像の対応と表示

ZIP内はすでに下表の差し替え先名で格納されていた。実画像の表情・食べ物と [Fuwamaruの画像選択](../lib/widgets/fuwamaru.dart) を照合した。

| 提供画像の名称 | 旧・新共通のファイル名 | 参照条件 | 調整後の描画範囲 (x, y, 幅, 高さ) |
| --- | --- | --- | --- |
| ふわまるの星のおなか.png | `fuwamaru_normal.png` | 通常、眠そう・睡眠時の下絵 | (32, 96, 666, 540) |
| ふわまるの笑顔と黄色い星.png | `fuwamaru_happy.png` | `happy` | (32, 79, 667, 557) |
| はにかむふわまるの星マーク.png | `fuwamaru_shy.png` | `shy` | (42, 59, 646, 577) |
| 驚き顔のふわまると輝く星.png | `fuwamaru_surprised.png` | `surprised` | (45, 41, 641, 595) |
| 考え中のふわまるステッカー.png | `fuwamaru_thinking.png` | `thinking` | (41, 8, 648, 628) |
| りんごを頬張るふわまる.png | `fuwamaru_eating_apple.png` | `eating` ＋ `apple` | (32, 91, 666, 545) |
| いちごを頬張るふわまる.png | `fuwamaru_eating_strawberry.png` | `eating` ＋ `strawberry` | (32, 80, 666, 556) |
| ふわふわうさぎと苺ショートケーキ.png | `fuwamaru_eating_cake.png` | `eating` ＋ `cake` | (32, 92, 667, 544) |
| ふわまるの幸せごはんタイム.png | `fuwamaru_eating.png` | `eating` の汎用表示（食べ物未指定など） | (35, 91, 661, 545) |

`pubspec.yaml` の登録は `assets/characters/`。表示枠は Flutter の220 × 195論理px、`BoxFit.contain` を維持した。なでなで、お風呂、お昼寝は共通のFuwamaru表示を使用する。着せ替えはこの基準ブランチに未実装。

## 画像処理と比較

- 提供画像はすべて1254 × 1254 pxのRGBA PNG。既存のアルファを保持し、外周に広がる薄いにじみを除くため、8ビットのアルファ値12以下を0、13〜23を0〜24に向かう線形値に調整した。24以上は保持した。
- 有効な描画範囲をLanczosで約57.1%に等比縮小し、既存と同じ724 × 724 pxの透明キャンバスに水平中心 x=365、足元 y=635 px（最下段）で配置した。生成された星・記号・食べ物は含めたまま、全身と記号がキャンバスに収まることを確認した。
- 新しい通常画像の有効幅は666 px、旧通常画像の主輪郭は約661 px。両目の濃色部分が既存の睡眠用まぶたの楕円内に収まることを画素座標で確認した。
- [新旧比較シート](assets/fuwamaru_art_refresh_comparison.png) は各ペアの左が旧版、右が新版。同じ倍率で並べ、基本シルエットと足元、食事イラスト、感情記号を確認した。旧版の汎用食事画像はりんご用と同一だったが、新版ではごはんを食べる専用画像になった。

## iPadでの確認項目

1. Safariで起動し、ホームの通常表示で耳・足・星が見えることを確認する。縦向きと横向きで上下運動とジャンプを確認する。
2. タップ・なでなで、学習の開始と正解などで喜び・照れ・驚き・考え中を確認する。画像切替時の位置ずれと戻りを確認する。
3. りんご・いちご・ケーキを与え、それぞれの食べ物と位置を確認する。汎用食事画像は食べ物IDを指定しないウィジェットテストで確認済み。
4. お風呂の泡・水と、お昼寝のまぶた・Zzzが顔や耳に自然に重なることを確認する。親密度80以上では星の演出も確認する。

iPad実機確認は未実施。着せ替えを組み込む際は、新しい通常画像に帽子・リボン・ポシェットの位置が合うか確認が必要。

## 自動検証

Flutter 3.50.0 / Dart 3.14.0 で実施。

| コマンド | 結果 |
| --- | --- |
| `flutter pub get --enforce-lockfile` | 成功、ロックファイル差分なし |
| `flutter analyze` | 指摘なし |
| `flutter test --reporter expanded` | 全218件合格。既存209件に画像9件を追加 |
| `flutter build web --release` | 成功、`build/web/` に出力 |

追加テストは全9状態でアセット選択、表示枠、親密度の星、実際に描画される画像の寸法を確認した。既存テストのなでなで・食事・入浴・お昼寝・アニメーションも合格。Web成果物に入った9枚は差し替え後のファイルとバイト単位で一致した。

## GitHub

- 実装・検証コミット [71f4d192f8d0f81fe5a627ca4b13591d3377e4f9](https://github.com/leo4312-code/manabi_pet/commit/71f4d192f8d0f81fe5a627ca4b13591d3377e4f9)
- [Draft PR #13](https://github.com/leo4312-code/manabi_pet/pull/13)。ベースは `refactor/care-features`
