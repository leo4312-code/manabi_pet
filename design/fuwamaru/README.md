# ふわまる 表情・ポーズ素材

関連素材は [着せ替え素材](dress_up/README.md) と [トイレ用イラスト](toilet/README.md) を参照。各ページから透過PNG、プレビュー、配置情報を確認できる。

## マスター

添付の立ち姿と見た目が一致する [fuwamaru_normal.png](../../assets/characters/fuwamaru_normal.png) を参照に使用。マスターのキャンバスは 724 × 724 px。

- ほぼ左右対称の白い丸い体。頭頂に丸い毛束、胴の両脇に小さな毛の起伏。短い丸い足が胴の下からのぞく。
- 水色の垂れ耳は頭の左右から外側へ広がり、先端が大きく丸い。輪郭と腕の線はくすんだ青灰色で、角と線端は丸い。
- こげ茶の縦長の目には白い丸いハイライト。頬は淡いピンクの横長の楕円。口は小さな W 字。
- 丸く内側に曲がる腕の間に黄色い星。星の縁は黄橙色。白い体と水色の耳にごく淡い陰影がある。
- 立ち姿の中心は x ≈ 365 px、足元の外輪郭は y ≈ 634 px。表情差分の位置合わせに用いる。

## 納品素材

各素材は 724 × 724 px の透過 RGBA PNG。用途に応じて各ファイルを単独で使用できる。

| 種別 | ファイル | 用途 |
| --- | --- | --- |
| 表情 | [fuwamaru_expression_joy.png](fuwamaru_expression_joy.png) | 正解・ごほうび。弧を描く閉じ目と開いた笑顔 |
| 表情 | [fuwamaru_expression_surprise.png](fuwamaru_expression_surprise.png) | 発見・驚き。マスターの目と小さな丸い口 |
| 表情 | [fuwamaru_expression_sadness.png](fuwamaru_expression_sadness.png) | しょんぼりした反応。困り眉と下向きの口 |
| 表情 | [fuwamaru_expression_sleepy.png](fuwamaru_expression_sleepy.png) | 就寝前・待機。閉じたまぶたと落ち着いた口 |
| ポーズ | [fuwamaru_pose_sitting.png](fuwamaru_pose_sitting.png) | 待機・おすわり。正面向きで足が前に出た姿 |
| ポーズ | [fuwamaru_pose_sleeping.png](fuwamaru_pose_sleeping.png) | 就寝・休憩。目を閉じて横になった姿 |
| 小物 | [fuwamaru_accessory_ribbon.png](fuwamaru_accessory_ribbon.png) | 着せ替え用の淡紫のリボン。立ち姿の画面左上に仮配置 |
| 小物 | [fuwamaru_accessory_nightcap.png](fuwamaru_accessory_nightcap.png) | 就寝前のミント色の帽子。立ち姿の頭頂に仮配置 |
| エフェクト | [fuwamaru_effect_sparkles.png](fuwamaru_effect_sparkles.png) | 正解・ごほうび。画面右上の金色のきらめき |
| エフェクト | [fuwamaru_effect_sleep_z.png](fuwamaru_effect_sleep_z.png) | 眠気・就寝。画面右上の Z マーク |

## 比較と位置合わせ

- [比較シート](fuwamaru_comparison.png) はマスターと各素材を同じ表示倍率で並べた確認用画像。
- 表情4枚はマスターのアルファチャンネルを保持している。見える画素の変更は目・眉・口の周辺に限られる。耳、頬、腕、星、体の輪郭と足元はマスターと同じ。
- 座り・寝姿はマスターを参照した生成差分。足や耳の見え方、輪郭の細部は姿勢に応じて異なる。比較シートで配色、線、毛束、頬、星を照合した。本体の接地線は3姿とも y = 631 px 付近（アルファ値64超）。
- 小物・エフェクトは独立レイヤー。仮配置を基準に、重ねるポーズに応じて必要な分だけ移動する。
