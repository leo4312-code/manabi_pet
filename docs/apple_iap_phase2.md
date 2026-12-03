# Appleアプリ内課金 Phase 2

iOS/iPadOSではFlutter公式の `in_app_purchase` を使用する。商品IDは `manabi_pet_full_unlock`、種別は非消耗型。日本の想定価格は500円で、画面はApp Storeから取得した価格・通貨のローカライズ済み表示を使用する。月額課金はない。

ホームの「おとな」を長押しし、「完全版のご案内」で価格を確認できる。購入と復元のボタンは保護者確認を通過してから表示する。購入の開始・保留・成功・失敗・取消を扱い、購入や復元の処理中は重複操作を抑える。取消後もそのまま無料体験に戻れる。

## 購入権限を信頼する条件

- 購入通知は検証のきっかけとしてのみ使用する。iOS側のStoreKit 2が `VerificationResult.verified` と認めた、現在有効かつ取り消されていない対象商品の非消耗型取引と照合する。購入通知からの照合では取引IDも一致させる。
- 取引が有効と確認できた場合に権限を反映する。完了処理が必要な通知は検証後に `completePurchase` を実行する。未検証の取引は解放・完了せず、完了処理に失敗した取引は再通知で再試行する。署名で確認できた取り消しも反映する。
- 起動時と前面復帰時はOSが持つ検証済みの現在の権限を読む。保護者による復元では明示的に `AppStore.sync()` を呼び、同期した履歴を確認する。取得不能や通常の空スナップショットで、確認済み権限を消さない。明示同期後の確定的な未購入、または検証済みの取り消しは反映する。
- 本番権限のためのSharedPreferencesキーを追加していない。OSが取引を確認できないコールドスタートでは、確認できるまで無料体験として動作する。Webの模擬購入は明示的に有効化したデバッグビルドのみ。Webリリースとその他の未対応環境ではApple購入処理を起動しない。

### セキュリティ上の残課題

この方式は通常の端末上でStoreKitの署名検証に依存する。改造済みクライアントの耐性、Webへの購入権限の共有、端末外での返金追跡が必要になった場合はサーバー検証を追加する。Appleの検証ライブラリまたはApp Store Server APIで署名・Bundle ID・環境・商品ID・元取引IDを照合し、元取引IDの重複登録を防いで利用者に紐付ける。App Store Server Notifications V2から返金・取り消しを反映する。取引の検証鍵やAPI秘密鍵はアプリに同梱しない。

## App Store Connect

1. 既存の仮Bundle ID `com.example.manabiPet` に代えて、実際のApp Store Connect登録と一致するBundle ID・署名チームをXcodeで構成する。
2. 有料アプリ契約・税務・銀行情報を設定する。`manabi_pet_full_unlock` を非消耗型で登録し、日本の価格を設定する。名称・説明のローカライズ、審査用スクリーンショット・手順も追加する。
3. 最初のアプリ内課金を対象アプリバージョンに関連付け、アプリとともに審査へ提出する。

## iPadのSandbox・TestFlight

- 対象商品の価格・通貨、買い切り表示、保護者ゲート、購入・復元のボタンを確認する。
- 初回購入、取消、保留からの承認、ネットワーク障害、連打、購入直後のアプリ終了と再起動を確認する。
- 同じAppleアカウントで再インストールして復元し、別アカウント・未購入・返金時の扱いを確認する。
- 復元前後でコイン、親密度、学習、家具の保存が変化しないことを確認する。
- Codex CloudのLinux環境ではXcodeビルド、署名、実機StoreKit、Sandbox/TestFlightは未検証。

[StoreKitの現在の権限](https://developer.apple.com/documentation/storekit/transaction/currententitlements) · [アプリ内課金の登録](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/create-an-in-app-purchase/)
