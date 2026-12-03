# まなびペットで作業する際のルール

- [README](README.md) と [現行仕様](docs/current_spec.md) を起点とし、変更対象に関係するファイルのみ調査する。
- 過去のREADMEや [アーカイブ](docs/archive/README.md) は、履歴や不具合の経緯を確認する必要がある場合に参照する。
- AppController、AppStore、CareCoordinatorと機能別ディレクトリを含む既存のアーキテクチャを維持する。
- 作業ブランチを使い、mainへ直接マージしない。
- 関連テストを実行し、完了時に結果を報告する。ドキュメントのみの変更では関連リンクを確認する。
- 変更をコミット・Pushし、基準ブランチに対するDraft PRを作成する。
