まなびペット Prototype 07 — なかまわけ・ならびかた・学習4分野進捗

■ 追加内容
- なかまわけ LV1（色）/ LV2（形）/ LV3（色と形）
- おはなをならべよう LV1（AB）/ LV2（AAB/ABB）/ LV3（ABC）
- 各レベル3問、タップ選択式、ランダム生成、ヒント、途中退出可能
- 新学習2分野の独立したクリア履歴・48時間復習報酬・レベル解放
- 「まなぶ」画面に4分野のクリア済みレベル数（各0〜3）を表示
- 学習問題生成に関する追加の自動テスト

■ Windowsへの導入（既存Prototype 06が動作している状態）
1. VS Codeで現在のターミナルを停止する（flutter run中ならq）。
2. PowerShellで次を実行してソースをバックアップ:
   cd C:\Flutter\manabi_pet
   Copy-Item lib\main.dart lib\main_backup_v06.txt
3. ZIPの以下を、プロジェクトの同じ相対パスへコピー（main.dartは上書き）:
   lib/main.dart
   lib/games/learning_choice_game.dart
   test/learning_choice_game_test.dart
4. ZIPにはPrototype 06に必要な既存ファイルも一式収録。
   初回の場合、lib/games/shape_game.dart、lib/services/reward_service.dart、
   lib/widgets/fuwamaru.dart が存在することも確認してください。
5. 既存pubspec.yamlは変更不要。フルセットの画像もZIPに入っていますが、
   すでに表示できている画像ファイルを上書きする必要はありません。
6. 次を順番に実行:
   flutter pub get
   flutter analyze
   flutter test
   flutter run -d chrome

■ 動作確認
- かず、かたち、おみせ、おせわ、ふわまるの表示が従来どおり動く
- なかまわけのLV1〜LV3を順番に3問ずつクリア
- ならびかたのLV1〜LV3を順番に3問ずつクリア
- 4分野の進捗が独立して表示される
- 初回10/20/30コイン、再クリア時は25%、48時間後は50%
- Chromeを再読み込み後、既存の進捗と新分野の進捗が残る

■ セーブデータ互換性
既存キーは変更せず、以下を新規追加:
 sorting_cleared_levels / sorting_last_clear_1..3
 pattern_cleared_levels / pattern_last_clear_1..3

■ 制約
- Flutterのビルド・実機実行は生成側では未実施。Windows側のflutter analyze/testで確認してください。
- 本版では分類は「色・形の一致を選ぶ」形式。ドラッグで箱に仕分ける操作は導入していません。
- 幼児によるタッチ操作のユーザーテストは未実施。
