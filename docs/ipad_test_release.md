# まなびペット iPad検証版 v1

## 統合元

`integration/ipad-test-v1` の作業基準は `feature/fuwamaru-art-refresh` の **`a58b492b6c62988466a409126fd5e244e7baddf3`**。GitHubの各ブランチを取得し、下表の実装ブランチの先端がすべて基準コミットの祖先であることを確認した。統合ブランチをこの基準から作成したため、重複マージ、チェリーピック、競合解消は発生していない。

| 段階・内容 | ブランチと確認したhead | PR |
| --- | --- | --- |
| 基本機能 | `main` / `146bc84` | — |
| なでなで | `feature/fuwamaru-petting` / `901e9f0` | [#2](https://github.com/leo4312-code/manabi_pet/pull/2) |
| お風呂 | `feature/pet-bathing` / `96c01d4` | [#3](https://github.com/leo4312-code/manabi_pet/pull/3) |
| お昼寝 | `feature/pet-napping` / `dd5e7d7` | [#4](https://github.com/leo4312-code/manabi_pet/pull/4) |
| 第0段階の統合・検証基準 | `integration/pet-care-v1` / `575c33f` | [#5](https://github.com/leo4312-code/manabi_pet/pull/5) |
| 第1段階 保存層の抽出 | `refactor/persistence-extraction` / `8eb7d77` | [#7](https://github.com/leo4312-code/manabi_pet/pull/7) |
| 第2段階 アプリ入口とHomeScreenの抽出 | `refactor/home-screen-extraction` / `cbd647c` | [#8](https://github.com/leo4312-code/manabi_pet/pull/8) |
| 第3段階 AppControllerへの状態集約 | `refactor/app-controller` / `46c389a` | [#9](https://github.com/leo4312-code/manabi_pet/pull/9) |
| 第4段階 CareCoordinatorによる排他制御 | `refactor/care-coordinator` / `8e18ca3` | [#10](https://github.com/leo4312-code/manabi_pet/pull/10) |
| 第5段階A お世話機能の独立化 | `refactor/care-features` / `db9c0b1` | [#12](https://github.com/leo4312-code/manabi_pet/pull/12) |
| 新しいキャラクター画像9種 | `feature/fuwamaru-art-refresh` / `a58b492` | [#13](https://github.com/leo4312-code/manabi_pet/pull/13) |

依存順は `main → integration/pet-care-v1 → persistence-extraction → home-screen-extraction → app-controller → care-coordinator → care-features → fuwamaru-art-refresh`。なでなで・お風呂・お昼寝の各ブランチは既に `integration/pet-care-v1` に入っている。第5段階B・Cの実装は確認できなかった。第0〜5段階を記した設計資料は別ブランチの [PR #6](https://github.com/leo4312-code/manabi_pet/pull/6) にある。

## 実装済み・対象外

- 学習5分野（かず・かたち・なかまわけ・ならびかた・ひらがな）、報酬、学習履歴。
- コインと親密度、食事・おもちゃ・ショップ・家具、タップ・なでなで・お風呂・お昼寝。
- 新しい画像9種は `assets/characters/` に統合済み。通常、喜び、照れ、驚き、考え中、りんご、いちご、ケーキ、汎用食事に使用する。[画像の対応表と比較シート](fuwamaru_art_refresh.md)
- 着せ替えは [素材ブランチ](https://github.com/leo4312-code/manabi_pet/tree/codex/fuwamaru-illustration-library) に画像あり。取得したGitHubブランチ・PRに機能実装は見つからず、機能と独立素材の取り込みは対象外。
- トイレは [PR #11](https://github.com/leo4312-code/manabi_pet/pull/11) のイラストのみ。機能実装は確認できず、取り込み対象外。

## iPadのSafariでの確認手順

検証用のHTTPS URLが準備できたら、同じ通常のSafariタブとURLで操作・再読み込みする。保存は配信元に紐づくため、検証URLと本番URLの保存は別。旧データ互換性を実機で確認するときは、同じ**検証用**オリジンに旧版から新版の順で配信する。

1. ホームを開き、縦・横の両方向で耳・足、各メニュー、スクロール、上下運動を確認する。
2. タップ・なでなでで反応と親密度の更新を見る。親密度80以上のデータでは星の演出も確認する。
3. 食事で種類別画像と在庫減少を確認し、食事の演出中に別のお世話が割り込まないことを確認する。
4. お風呂で洗う・流す・乾かす、お昼寝で寝かせる・起こす。完了時の親密度加算とキャンセル時の無加算を確認する。
5. 学習5分野を開き、正解・報酬・学習履歴を確認する。ひらがなは音声ボタンをタップし、実機で音が聞こえることを確認する。
6. ショップで購入し、おもちゃで遊び、家具の配置を切り替える。Safariを再読み込みし、コイン・親密度・学習履歴・所有品・配置が復元されることを確認する。

## 検証用HTTPSの準備

現在のCloud環境には、ポート3000のHTTP Previewが未設定。所有者のCodex環境で **Edit Environment → HTTP Previews** に `3000` を追加し、**Apply to this chat** で適用すると、Cloudが発行する認証付きHTTPSのプレビューを利用できる。アプリはCloud内で配信し、ローカルPCでの起動は不要。プレビューは稼働中の環境と所有者のアクセス権に紐づく。

再起動時は、Flutter 3.50.0を有効にしたCloudのリポジトリルートで次を実行する。

```sh
flutter pub get --enforce-lockfile
flutter build web --release --no-web-resources-cdn --output=build/web-cloud
python3 -m http.server 3000 --bind 0.0.0.0 --directory build/web-cloud
```

Netlifyは接続済み検証サイト、認証、デプロイ権限を確認できなかったため未公開。Netlifyを使う場合は、既存の検証専用サイトの指定とそのサイトへのデプロイ権限が必要。検証専用サイトの `integration/ipad-test-v1` に対するDeploy PreviewまたはBranch Deployを設定し、Flutter 3.50.0で作成した `build/web-cloud/` を配信対象にする。配信後はiPadからアクセスできるHTTPS URLを確認する。

## 検証結果

Codex Cloudの既存SDK **Flutter 3.50.0 stable / Dart 3.14.0** を使用した。

| コマンド・確認 | 結果 |
| --- | --- |
| `flutter pub get --enforce-lockfile` | 成功。依存宣言・ロックファイルの差分なし |
| `flutter analyze` | 指摘なし |
| `flutter test --reporter expanded` | **全218件合格**。テストファイルの変更なし |
| `flutter build web --release` | 成功。`build/web/` に出力 |
| `flutter build web --release --no-web-resources-cdn --output=build/web-cloud` | 成功。CanvasKitを同梱したCloud確認用ビルド |
| アセットの配信 | キャラクターPNG 9枚とひらがなWAV 46本すべてHTTP 200。リポジトリのファイルと配信内容が一致。各WAVの音声フレームを確認 |
| Chromiumでの操作 | 820 × 1180と1180 × 820でホームを起動。お世話・お風呂・お昼寝・おもちゃ・ショップ・家具と学習5分野への動線を確認。ひらがなの再生操作でWAVをHTTP取得し、もう一度聞ける表示に切り替わった。タップで親密度が保存され、再読み込み後に表示が復元された |
| 旧保存互換性 | 空・一部・全項目の旧保存Fixture、33項目の読み書き、従来の64キー、未知キーと欠落値の扱いを含む既存テストが合格 |

標準ビルドはCloud内Chromiumから `www.gstatic.com` のCanvasKitを取得できず起動が止まった。CanvasKit同梱版は起動したが、`fonts.gstatic.com` もCloudの通信制限で遮断されるため、一部の日本語と絵文字が代替記号になった。画面遷移とラベルはブラウザーのアクセシビリティツリーで確認した。Safariでの文字表示、実際に聞こえる音声、向き変更時の操作性は実機未確認。HTTPS URLの発行と実機確認が残っている。

## GitHub

- 統合・検証記録コミット [b6630b8b170955119d382ae9c7b079ffa89cb2f4](https://github.com/leo4312-code/manabi_pet/commit/b6630b8b170955119d382ae9c7b079ffa89cb2f4)
- [Draft PR #14](https://github.com/leo4312-code/manabi_pet/pull/14) のベースは `main`
