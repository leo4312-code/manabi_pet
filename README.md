# まなびペット

3〜5歳向けのFlutterアプリです。ふわまると遊びながら、かず・かたち・なかまわけ・ならびかた・もじを学びます。学習でコインを獲得し、ショップで食べ物やおもちゃ、家具を選べます。

## 開発を始める

GitHub Codespacesではリポジトリの開発コンテナがFlutter 3.50.0を用意します。環境の定義は [`.devcontainer/`](.devcontainer/) を参照してください。

```sh
flutter pub get --enforce-lockfile
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 3000 --no-web-resources-cdn
```

Codespacesでは「ポート」から3000番のプレビューを開きます。iPad Safariでの確認は [iPad検証版の手順](docs/ipad_test_release.md#ipadのsafariでの確認手順) を参照してください。

## ドキュメント

- [現行仕様と関連資料](docs/current_spec.md)
- [Codex向け作業ルール](AGENTS.md)
- [過去の開発記録と不具合調査](docs/archive/README.md)
