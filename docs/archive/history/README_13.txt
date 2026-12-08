まなびペット Prototype 13｜ふわまるの感情表現

前提：Prototype 12 食事専用画像版の導入と動作確認が完了していること。

更新するファイル：
  lib/main.dart（上書き）
  lib/widgets/fuwamaru.dart（上書き）
追加するファイル：
  lib/services/fuwamaru_expressions.dart
  test/fuwamaru_expressions_test.dart
  assets/characters/fuwamaru_thinking.png
  assets/characters/fuwamaru_shy.png
  assets/characters/fuwamaru_surprised.png

動作：
- ホームでふわまるを連続タップすると「うれしい→照れる→驚く」の順で変化、4回目で戻る。
- 「まなぶ」を開いたときに短時間「考える」表情を表示する（モーダルの奥に表示される）。
- 食べ物別の画像と通常・うれしい画像は維持。
- ふわまるの反応は約1.45秒後に通常表示へ戻り、連続操作では新しい反応を優先。
- 親密度、コイン、報酬、学習履歴の保存形式は変更なし。
- Prototype 14の待機モーション、将来の学習イベント連動で再利用できるよう状態の選択を分離。

手順：
1. 現在動作しているプロジェクトをバックアップする。
2. 同梱ファイルをパスどおりに上書き・追加する。
3. pubspec.yaml に assets/characters/ のフォルダ指定が既にあることを確認する。
4. VS Code のターミナルで以下を実行する。
   dart format lib/main.dart lib/widgets/fuwamaru.dart lib/services/fuwamaru_expressions.dart test/fuwamaru_expressions_test.dart
   flutter analyze
   flutter test
   flutter run -d chrome

確認：
1. ふわまるを3回タップしたとき、表情が毎回切り替わる。
2. 4回目で最初の表情に戻る。
3. 連続タップ後も通常画像へ戻る。
4. リンゴ・イチゴ・ケーキ専用画像が従来どおり表示される。
5. コイン、育成データ、4分野の学習、学習記録、家具配置が維持される。
6. flutter analyze / flutter test に問題がない。

注：Flutter SDKによるコンパイル・実画面での動作は製作者側では未検証。
