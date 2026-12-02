# ふわまる トイレ用イラスト

3〜5歳向けの「トイレにすわる → みずをながす → てをあらう → できた！」を表す素材。ふわまるの淡い色と青灰色の輪郭に合わせ、トイレはミント色、洗面台は水色、操作ボタンは濃い青緑色にした。

[4場面の比較プレビュー](preview_sheet.png)

## 素材と配置

各素材と個別プレビューは **724 × 724 px の透過RGBA PNG**。共通キャンバスに配置済みなので、合成時は全レイヤーの画像左上を **(0, 0)**、表示倍率を **1.00**、回転を **0°** にする。ふわまるの見える範囲は幅520 px、水平中心 x=326 px で統一し、縦位置は便座、手元、床に合わせた。表の座標は左上原点で、右が +X、下が +Y。内容だけを切り出す場合に使う位置と寸法を示す。

| 透過素材 | 用途 | 内容の左上 (X, Y) | 内容の幅 × 高さ |
| --- | --- | --- | --- |
| [fuwamaru_sitting.png](layers/fuwamaru_sitting.png) | 便座に座る。既存の座り差分を縮小・配置 | (66, 69) | 520 × 413 px |
| [toilet.png](layers/toilet.png) | 子ども用トイレ。ふわまるの背面に置く | (194, 274) | 340 × 368 px |
| [flush_button.png](layers/flush_button.png) | トイレ右側に付ける水滴マークの押しボタン | (483, 327) | 55 × 51 px |
| [fuwamaru_washing.png](layers/fuwamaru_washing.png) | [立ち姿のマスター](../../../assets/characters/fuwamaru_normal.png) を参照した、手を合わせる差分 | (66, 172) | 520 × 418 px |
| [sink_faucet.png](layers/sink_faucet.png) | 子ども用洗面台と蛇口。手元の前に置く | (281, 462) | 226 × 177 px |
| [soap_bubbles.png](layers/soap_bubbles.png) | 手元の泡。洗う場面だけに重ねる | (329, 495) | 50 × 51 px |
| [water_drops.png](layers/water_drops.png) | 蛇口から洗面台へ落ちる水滴 | (393, 495) | 17 × 40 px |
| [fuwamaru_complete.png](layers/fuwamaru_complete.png) | 完了の笑顔。[既存の喜ぶ姿](../../../assets/characters/fuwamaru_happy.png) を縮小・配置 | (66, 216) | 520 × 414 px |

## 個別プレビューと描画順

各行の左から右へ、背面から前面の順に重ねる。水滴と泡はオン・オフできる独立レイヤー。ボタン画像の中心は (510.5, 352.5) px、蛇口の吐水口は (404, 495) px 付近。

| 場面 | 重ね順 |
| --- | --- |
| [1. トイレにすわる](previews/01_sit.png) | トイレ → 座っているふわまる |
| [2. みずをながす](previews/02_flush.png) | トイレ → 座っているふわまる → 流すボタン |
| [3. てをあらう](previews/03_wash.png) | 手を洗うふわまる → 洗面台・蛇口 → 水滴 → 泡 |
| [4. できた！](previews/04_complete.png) | 喜ぶふわまる |
