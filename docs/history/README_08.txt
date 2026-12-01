まなびペット Prototype 08 — 育成・部屋づくり

【更新内容】
- 既存の学習4分野（12レベル）、報酬・保存を維持
- 学習メニュー上部に4分野進捗（合計および各分野0〜3）
- 食べ物：りんご、いちご、ケーキ
- おもちゃ：ボール、くまさん
- 家具：おはな、ラグ、ランプ（購入後いつでも表示/非表示を切替）
- 親密度4段階の表示
- 追加購入・所有・配置をローカル保存

【反映】
1. Flutterアプリを終了し、既存プロジェクトをバックアップ。
2. ZIPの lib/main.dart を上書き。
3. ZIPの lib/services/pet_catalog.dart と test/pet_catalog_test.dart を同位置に新規配置。
4. ほかのファイル（shape_game.dart、learning_choice_game.dart、reward_service.dart、fuwamaru.dart）は既存版を利用可。
5. pubspec.yaml と依存パッケージは変更不要。
6. flutter analyze、flutter test、flutter run -d chrome を実行。

【旧セーブ互換】
coins, friendship, apples, has_ball, has_plant, 全分野のクリア履歴を維持。
新規追加キー：strawberries、cakes、has_teddy、has_rug、has_lamp、plant_placed、rug_placed、lamp_placed。
従来のおはな所有者は初回更新時に自動で表示状態として引継ぐ。

【確認項目】
- 4分野の進捗が「まなぶ」の上部に表示される
- 旧コインとクリア履歴が引き継がれる
- いちご/ケーキ購入、食事、所持数・親密度の更新
- くまさん購入、あそぶから利用
- ラグ/ランプ/おはな購入、部屋画面から配置ON/OFF、再読み込み後も保持
- 既存LV1〜3、報酬、ふわまる画像の動作維持

注意：Flutter実ビルドは生成環境で未検証。アニメーションは従来のFlutterアニメーションであり、Flameへの移行は未実施です。
