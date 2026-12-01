まなびペット Prototype 12（食べ物別画像版）

【対象】Prototype 12 の更新版（食べ物の絵文字を重ねる方式から変更）

【更新内容】
・リンゴ：既存のリンゴを抱えた画像を再利用
・イチゴ：新たなイチゴを抱えた画像
・ケーキ：新たなケーキを抱えた画像
・3種類とも透明背景／724×724ピクセル
・食べ物の絵文字と半透明背景の重ね表示を削除
・学習・ヒント・コイン・セーブキーは変更しない

【上書きするファイル】
lib/widgets/fuwamaru.dart

【追加する画像】
assets/characters/fuwamaru_eating_apple.png
assets/characters/fuwamaru_eating_strawberry.png
assets/characters/fuwamaru_eating_cake.png

【前提】
Prototype 12 で配布した lib/main.dart を使用してください。
main.dart が heldItem を Fuwamaru に渡す構成である必要があります。
Prototype 11 のままの場合は、Prototype 12 の main.dart も追加で反映してください。
元の assets/characters/fuwamaru_eating.png は残してください（互換用）。

【実行】
cd C:\Flutter\manabi_pet
dart format lib/widgets/fuwamaru.dart
flutter analyze
flutter test
flutter run -d chrome

【動作確認】
1. リンゴ・イチゴ・ケーキを1個ずつ与え、抱えている画像が切り替わること。
2. どの画像にも白い四角い背景や絵文字の重ねがないこと。
3. 食事が終わると通常の画像に戻ること。
4. コイン・親密度・学習記録・家具・ショップが従来どおり動くこと。

※ Flutter SDK によるビルド・実機動作は未検証。
※ イチゴとケーキの画像は既存画像のキャラデザインに合わせた新規イラストで、線や表情に若干の差があります。
