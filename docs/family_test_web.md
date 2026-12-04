# 家族テスト用Web完全版

Flutter 3.50.0で、リポジトリのルートから実行する。公開用と家族テスト用は出力先を分ける。

## 通常公開用（無料版）

```sh
flutter pub get --enforce-lockfile
flutter build web --release --dart-define=MANABI_WEB_EDITION=public --output=build/web-public
```

公開サイトの配信元は `build/web-public` に指定する。通常の `flutter build web --release` も無料版。

## 家族テスト用（完全版）

```sh
flutter pub get --enforce-lockfile
flutter build web --release --dart-define=MANABI_WEB_EDITION=family-test --output=build/web-family-test
```

起動時から購入権限が有効になる。ゲーム内の学習順・保存は通常どおり。Apple取引や模擬購入の保存値は使用しない。このフラグはWebに限定され、iOSでは従来どおりStoreKitで判定する。

## アクセスを制限して配信する

1. Netlifyなどで家族テスト専用のサイトを作成する。配信前に、サイト全体へ招待制ログインまたはパスワード保護を設定する。Netlifyではプランでアクセス保護を利用できることを確認する。
2. 保護設定が公開されたすべてのデプロイURLに適用されることを確認し、`build/web-family-test` の内容を検証専用サイトに配信する。公開サイトのビルドコマンド・環境設定・配信元には家族テスト設定を入れない。
3. 未認証のプライベートウィンドウで、トップページと `main.dart.js` の直リンクが保護されることを確認する。認証後に家族テスト用の完全版が起動することを確認し、招待した家族に共有する。
4. URLだけで閲覧できる公開サイトや公開プレビューには家族テスト版を配置しない。アクセス制御はホスティング側が担当する。ダウンロード済みの成果物は再配布できるため、ビルド自体に共有パスワード等を埋め込まない。

## 権限の自動テスト

```sh
flutter test test/family_web_entitlements_test.dart --platform chrome
flutter test test/family_web_entitlements_test.dart --platform chrome --dart-define=MANABI_WEB_EDITION=family-test --dart-define=MANABI_EXPECT_FAMILY_WEB=true
flutter test test/family_web_entitlements_test.dart --dart-define=MANABI_WEB_EDITION=family-test
```

通常Web・家族テストWeb・非Webで起動時の権限を比較する。
