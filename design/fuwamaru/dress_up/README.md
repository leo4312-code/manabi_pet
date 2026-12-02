# ふわまる 着せ替え素材

[立ち姿のマスター](../../../assets/characters/fuwamaru_normal.png) に合わせた着せ替え小物8種。青灰色の丸い輪郭、淡い色、控えめな陰影で統一した。[装着プレビュー一覧](preview_sheet.png) では同じ倍率でマスターと8種を比較できる。

## 素材と装着設定

素材、分割レイヤー、個別プレビューは **724 × 724 px の透過 RGBA PNG**。同じサイズのマスターに重ねるときは、全ファイルの画像左上を **(0, 0)**、表示倍率を **1.00**、回転を **0°** とする。下表の座標と寸法は、実際に小物が描かれている範囲を表す。座標の原点は左上で、右が +X、下が +Y。小物の表示領域を切り出して使う場合は、表の左上座標に置く。共通キャンバスのPNGには位置を組み込み済み。

| 小物 | 透過素材 | 装着プレビュー | 小物領域の左上 (X, Y) | 小物領域 (幅 × 高さ) |
| --- | --- | --- | --- | --- |
| ベレー帽 | [PNG](overlays/hat_beret.png) | [装着](previews/hat_beret.png) | (220, 25) | 292 × 151 px |
| とんがり帽子 | [PNG](overlays/hat_pointed.png) | [装着](previews/hat_pointed.png) | (300, 5) | 138 × 174 px |
| 麦わら帽子 | [PNG](overlays/hat_straw.png) | [装着](previews/hat_straw.png) | (190, 29) | 344 × 155 px |
| ピンクのリボン | [PNG](overlays/ribbon_pink.png) | [装着](previews/ribbon_pink.png) | (445, 133) | 138 × 91 px |
| 黄色のリボン | [PNG](overlays/ribbon_yellow.png) | [装着](previews/ribbon_yellow.png) | (445, 133) | 138 × 91 px |
| 水色のリボン | [PNG](overlays/ribbon_blue.png) | [装着](previews/ribbon_blue.png) | (445, 133) | 138 × 91 px |
| お花のポシェット | [PNG](overlays/pouch_flower.png) | [装着](previews/pouch_flower.png) | (183, 381) | 382 × 229 px |
| くまさんのポシェット | [PNG](overlays/pouch_bear.png) | [装着](previews/pouch_bear.png) | (183, 381) | 385 × 219 px |

帽子は頭頂の前面、リボンは画面右側の耳の付け根に配置。ポシェットは画面左側の肩から右側の腰へストラップをかけ、胸の星が見えるようにした。

## 分割レイヤー

帽子とリボンはマスターの前に1枚重ねる。ポシェットも完成済みPNGを1枚重ねて使える。ストラップと本体を個別に扱う場合は、背面から **マスター → 共通ストラップ → ポシェット本体** の順で重ねる。背中側に見える部分はこの正面立ち姿にはない。

| レイヤー | 透過素材 | 内容領域の左上 (X, Y) | 内容領域 (幅 × 高さ) |
| --- | --- | --- | --- |
| 共通ストラップ | [PNG](layers/pouch_strap.png) | (183, 381) | 332 × 150 px |
| お花のポシェット本体 | [PNG](layers/pouch_flower_body.png) | (451, 502) | 114 × 108 px |
| くまさんのポシェット本体 | [PNG](layers/pouch_bear_body.png) | (448, 502) | 120 × 98 px |

この配置はマスターの立ち姿で確認済み。座り・寝姿への装着位置は未検証。
