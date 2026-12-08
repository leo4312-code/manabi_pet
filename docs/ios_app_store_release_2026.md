# 年内App Storeリリース：iOS提出準備（2026-12-08）

## ゴール / 現状

目標：2026年12月18〜21日に**初回審査提出**、審査が承認された場合に年内一般公開。公開日はApple審査に依存するため保証しない。

2026-12-08時点のソース確認：
- Flutter版は `0.15.0+1`。6学習分野、348パターン・ひらがな46文字・英語26字＋40語、お世話・保護者向けレポートを実装済み。
- StoreKit商品ID `manabi_pet_full_unlock`（非消耗型、希望価格500円）、ローカル権限検証と保護者ゲートのコード実装は既存。**App Store Connectでの実商品登録や購入成功を意味しない。**
- `ios/Runner.xcodeproj/project.pbxproj` は `com.example.manabiPet` の仮Bundle IDで、署名Team IDが未設定。アプリ内の本番Bundle IDはApple側で**先に登録したもの**に合わせる。
- iOSホーム画面表示名は `まなびペット` に変更。製品名、ストア表示名は別途ストアで設定。
- GitHub ActionsではFlutter / Webビルド・テストを実行。**Xcode署名、iOS IPA、StoreKit Sandbox/TestFlight実機試験は未検証。**

## 1. Apple側で行う必要がある作業（本人の操作）

1. [Apple Developer Program](https://developer.apple.com/programs/enroll/) の登録状況と、[App Store Connect](https://appstoreconnect.apple.com/) にアクセスできることを確認。
2. App Store Connect「契約／税務／口座情報」で有料アプリ契約・銀行・税務情報の状態を確認。本人情報・認証情報はGitHubへ記録しない。
3. Apple DeveloperのIdentifiersで、一意の本番Bundle ID（逆DNS形式）を決定・登録。決定した**公開可能な識別子のみ**をプロジェクトへ反映。AppleアカウントのTeam IDや資格情報はチャット／PRに貼らない。
4. App Store Connectの「マイApp」からiOSアプリの登録。SKU（内部管理用ID）を設定。価格方式は「無料アプリ」＋ **アプリ内課金**。500円のアプリ販売価格とは異なる。
5. App内課金：`manabi_pet_full_unlock` を「非消耗型」に登録し、日本の価格設定で**500円相当となる価格ポイント**を選択。表示名・説明、審査画像を準備。Appleが提供するローカライズ済み価格をアプリUIに表示。
6. 最初の非消耗型アプリ内課金は、アプリの新規バージョンとともに審査へ提出。

参考：[Apple IAP設定](https://developer.apple.com/help/app-store-connect/configure-in-app-purchase-settings/overview-for-configuring-in-app-purchases/) / [初回IAP審査](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase)。

## 2. Mac / Xcodeでのローカル手順（本人操作・実機試験）

Appleは2026年4月28日以降に提出するiOSアプリにXcode 26以降とiOS 26系SDKを要求：[公式資料](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a)。

```bash
# macOSで作業、FlutterとXcodeをインストール済み
xcodebuild -version
flutter doctor -v

git checkout feature/kana-tts-integration
git pull
flutter pub get --enforce-lockfile
python3 tools/release/ios_preflight.py

# CocoaPodsなど必要なiOS依存のセットアップは flutter doctor の結果に従う
open ios/Runner.xcworkspace
```

XcodeのRunnerターゲット → Signing & Capabilitiesから本人のApple Developer Teamを選び、Automatically manage signingを有効化。Bundle IdentifierをApple Developerで登録した値と一致させる。RunnerTestsターゲットの識別子も整合させる。**署名の秘密鍵・プロビジョニングファイルをGitにコミットしない。**

```bash
# iPadをMacへ接続し、対象機器を選んでデバッグ起動・確認
flutter devices
flutter run -d <YOUR_DEVICE_ID>

# iOS署名とApp Store Connect設定が整ったあとに実行
flutter build ipa --release --build-name=1.0.0 --build-number=1
```

`<YOUR_DEVICE_ID>` は `flutter devices` で確認する。バージョン `1.0.0+1` は初回公開の提案例であり、App Store Connectに登録した版と一致させる。既存の `pubspec.yaml` の `0.15.0+1` をリリース前に確定すること。各アップロードのビルド番号は単調増加にする。

`flutter build ipa` が作成したアーカイブ/IPAをXcode OrganizerまたはTransporterで提出。[Flutter公式iOS配布手順](https://docs.flutter.dev/deployment/ios)。

**注意：このPRはMac実行も実機ストア購入も行っていないため、「iOSビルド成功」とは記録しない。**

## 3. 公開前の実機 Go / No-Go

| 項目 | 合格条件 |
| --- | --- |
| 起動 | iPadへインストールして起動・再起動でクラッシュしない |
| 学習 | 6分野の問題が表示され、誤答→ヒント→再挑戦、コイン、レベル解放、進捗が正しい |
| 音声 | 調整済み日本語46音（採用する場合）と英語66音を実際に聴き、音切れ・音量・誤読を確認 |
| お世話 | 食事、入浴、睡眠、着せ替え、トイレ、模様替えでタップ競合がない |
| 保存 | アプリ終了・端末再起動後、購入権限・コイン・家具・進捗が整合する |
| 無料体験 | 完全版に誘導するが、無料範囲で通常操作を妨げない |
| IAP Sandbox | 無料→購入→解放、キャンセル、保留、購入後再起動、購入済み復元が正常 |
| 審査 | 保護者ゲート、年齢区分・プライバシー回答、ストア表示、サポートURLが整合 |

幼児による12ケースの使いやすさ評価は [こちら](child_usability_test_plan.md)。**子どもの観察で重篤な支障が出た場合だけ公開前に修正**し、軽微な追加機能・問題の増強は公開後へ。

## 4. ストア掲載準備

- アプリ名候補：`まなびペット 〜ふわまると知育〜`。サブタイトル候補：`学んで、おせわして、いっしょに成長。`。実際の文字数制約とApp Store上の名称利用可否は登録時に確認する。
- 3〜5歳向けの学習分野、ゲーム内容、完全版の買い切り範囲を事実に沿って紹介。Cambridge Englishとの語彙照合は**公式認定を示唆しない**。学習成果、受験合格は保証しない。
- 真正なiPad実機画面をスクリーンショットに利用する。少なくとも学習の代表画面、育成、保護者レポート、購入前の機能説明。表示した機能が公開版で実際に利用できることを確認。
- 機能に応じたプライバシーポリシー公開URL、問い合わせ用サポートURLを用意し、App Store Connectに登録。レポートが端末内保存だけか、サードパーティSDKが何を送信するかは**実装・SDKの通信を確認してから**プライバシー申告する。
- Kids Categoryを選ぶ場合はAppleの[Kids向けガイドライン](https://developer.apple.com/app-store/review/guidelines/)に沿って、保護者ゲート・外部リンク・購入動線・データ利用を個別確認する。
- App Reviewへは「無料で試す方法」「保護者向け画面の開き方（ホームの『おとな』長押し）」「購入/復元」「広告なし・非消耗型課金」を説明。実機検証の済んでいない項目を審査情報で成功済みと書かない。

## 5. 静的チェックの実行

```bash
python3 tools/release/ios_preflight.py
# --strict は手動確認が未了の間、意図的に失敗する
python3 tools/release/ios_preflight.py --strict
```

通常モードはGitHub Actionsに載せるため、公開設定が未完了でもジョブを失敗にしない。手動確認の結果は[年内公開チェック表](release_readiness_checklist.md)へ記録する。

## 6. 今すぐ着手すべき順序

1. Apple Developer Program / App Store Connectの登録状況を確認する（本人）。
2. Mac（ローカル・借用・クラウドMacを含む）のXcode 26+環境を確保する（本人）。
3. Bundle IDを確定したら、コードの識別子を変更しPRを作成する（開発）。
4. 商品ID `manabi_pet_full_unlock` を登録し、実機Sandboxで購入/復元を検証する（本人＋開発）。
5. テスト済み画面からApp Storeスクリーンショットと審査情報を完成させる（制作＋本人）。
