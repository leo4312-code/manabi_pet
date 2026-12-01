まなびペット Prototype 11 — ヒント・再挑戦・短期重複抑制

【Prototype 10からの変更】
1. かたち：レベルに応じたヒント（角／色／大きさ）
2. なかまわけ・ならびかた：既存の問題別ヒントを利用し、間違えた後も選び直せる
3. かず：「ヒント」で数を順に視覚表示。現在の数合わせ方式は維持
4. 3問の短い学習セッションで、同一問題ができる限り重複しない生成方式
5. 3問完了した場合、かたち・なかまわけ・ならびかたの誤選択回数とヒント利用問題数、かずのヒント使用問題数を保護者レポートに記録。Prototype 11以降のみ。

【更新対象】
lib/main.dart  上書き
lib/games/shape_game.dart  上書き
lib/games/learning_choice_game.dart  上書き
lib/services/question_rotation.dart  新規
 test/question_rotation_test.dart  新規

他のファイルは変更しません。pubspec.yamlの追加変更なし。
既存データ保存キーは変更せず、v11_mistakes_*, v11_hints_* を追加。

【実行】
cd C:\Flutter\manabi_pet
dart format lib test
flutter analyze
flutter test
flutter run -d chrome

【注意】
・正解が理解できたかどうかは記録だけでは判定できません。誤選択とヒントの回数は能力評価ではありません。
・問題候補が少ない場合や既出を避けきれない場合は、有効な問題を優先します。
・かずは正答完了方式のため誤選択回数を計測しません。
・ヒント回数は各出題につき最大1回（明示表示または誤選択で表示）。
・Flutter SDKがこの実行環境にないため、静的解析・ビルドはWindows側で要確認です。
