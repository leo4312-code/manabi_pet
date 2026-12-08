# リポジトリ構成の整理

作業基準は `feature/kana-tts-integration` の `946a905`（[PR #47](https://github.com/leo4312-code/manabi_pet/pull/47) の先端）です。開始時にGit管理下の640ファイルを棚卸ししました。

## 削除の根拠

- コードバックアップは現行のDartコード、テスト、セットアップから参照されていません。旧手順内のバックアップへの言及は、当時の記録として移動先に保存しました。ファイルは基準コミットから復元できます。
- 6つの再エクスポートはお世話Featureへの転送だけを行っていました。リポジトリ内のテストと参照文書をFeatureパスへ移しました。このリポジトリは `publish_to: none` のアプリです。リポジトリ外で旧パスを直接参照する場合は、Featureパスへの変更が必要です。
- `sample.zip` に含まれる `a.wav`、`i.wav`、`u.wav`、`e.wav`、`o.wav` は、同名の既存アセットとバイト単位で一致します。ZIPへの現行参照を確認できなかったため削除しました。
- `docs/current_spec.md` は現行仕様への入口、`docs/archive/` は旧配布手順と不具合調査の保管場所としました。

## 維持したもの

- 既存日本語46音、調整済み日本語46音、英語66音、BGM、効果音。動的に組み立てる参照パスを含め、ファイル名だけでは利用状況を断定できないアセットも維持しました。
- 英語・日本語の `samples.json` は初回生成や試聴の既定入力です。全音のマニフェストと用途が異なります。
- `test/fixtures/persistence/` は旧保存データとの互換性を守る回帰試験に使われています。
- `lib/main.dart` は起動口で、既存の再エクスポートをテストが使用しています。直接依存する外部パッケージ4件にも現在の利用箇所があります。
- Git管理下にビルド出力、DartやPythonのキャッシュはありませんでした。ローカルで作成されるPythonのキャッシュと仮想環境を除外設定に追加しました。

## 今後のリファクタリング候補

- `lib/main.dart` の起動と互換公開の責務を、外部・テストの参照を確認した別変更で整理する。
- 動的参照を含むアセット台帳を作り、ライセンスと実行時の配信範囲を検証しやすくする。
- 英語・日本語のTTSツールが共有する処理を、生成・QAの互換性を確認しながら共通ディレクトリへ移す。

## 削除したファイル

- `assets/audio/hiragana/sample.zip`
- `backups/main_v01.dart`
- `backups/main_v02.dart`
- `lib/main_backup_v03.txt`
- `lib/main_backup_v04.dart`
- `lib/main_backup_v06.txt`
- `lib/main_backup_v07.txt`
- `lib/main_backup_v08.txt`
- `lib/main_backup_v09.txt`
- `lib/main_backup_v10.txt`
- `lib/main_backup_v11.txt`
- `lib/main_backup_v12.dart`
- `lib/services/bathing_session.dart`
- `lib/services/nap_session.dart`
- `lib/services/petting_service.dart`
- `lib/widgets/bathing_dialog.dart`
- `lib/widgets/fuwamaru_backup_v11.txt`
- `lib/widgets/nap_dialog.dart`
- `lib/widgets/pet_interaction.dart`

## 移動したファイル

- `docs/history/README.txt` → `docs/archive/history/README.txt`
- `docs/history/README_08.txt` → `docs/archive/history/README_08.txt`
- `docs/history/README_09.txt` → `docs/archive/history/README_09.txt`
- `docs/history/README_10.txt` → `docs/archive/history/README_10.txt`
- `docs/history/README_11.txt` → `docs/archive/history/README_11.txt`
- `docs/history/README_12_illustrations.txt` → `docs/archive/history/README_12_illustrations.txt`
- `docs/history/README_13.txt` → `docs/archive/history/README_13.txt`

## 更新したファイル

- `.gitignore`
- `docs/archive/README.md`
- `docs/archive/README_PORTABLE.md`
- `docs/current_spec.md`
- `docs/fuwamaru_petting.md`
- `docs/pet_bathing.md`
- `docs/pet_napping.md`
- `test/app_controller_home_test.dart`
- `test/app_store_home_test.dart`
- `test/bathing_dialog_test.dart`
- `test/bathing_home_test.dart`
- `test/bathing_session_test.dart`
- `test/care_coordinator_home_test.dart`
- `test/home_screen_navigation_test.dart`
- `test/nap_dialog_test.dart`
- `test/nap_session_test.dart`
- `test/napping_home_test.dart`
- `test/pet_care_integration_test.dart`
- `test/pet_interaction_test.dart`
- `test/petting_home_test.dart`
- `test/petting_service_test.dart`
- `test/support/napping_actions.dart`
- `docs/repository_cleanup.md`（本記録を追加）
