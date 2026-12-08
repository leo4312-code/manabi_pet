#!/usr/bin/env python3
"""Read-only preflight report for the first App Store submission.

Default: prints blockers, returns success so normal development CI can run.
--strict: returns non-zero while any required publishing prerequisite remains.
Requires only Python 3 standard library and a repository checkout.
"""
import argparse
import plistlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

def report():
    checks = []
    def add(name, ok, detail):
        checks.append((name, bool(ok), detail))

    project = (ROOT / "ios/Runner.xcodeproj/project.pbxproj").read_text(encoding="utf-8")
    plist_path = ROOT / "ios/Runner/Info.plist"
    with plist_path.open("rb") as fh:
        plist = plistlib.load(fh)
    pubspec = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")

    ids = re.findall(r"PRODUCT_BUNDLE_IDENTIFIER\s*=\s*([^;]+);", project)
    app_ids = [name.strip().strip('"') for name in ids if not name.strip().strip('"').endswith(".RunnerTests")]
    add("本番Bundle ID", bool(app_ids) and len(set(app_ids)) == 1
        and all(not x.startswith(("com.example.", "org.example.")) for x in app_ids),
        ", ".join(sorted(set(app_ids))) or "未設定")

    teams = re.findall(r"DEVELOPMENT_TEAM\s*=\s*([^;]+);", project)
    add("署名Team ID", bool(teams) and all(x.strip().strip('"') for x in teams),
        "リポジトリでの指定あり" if teams else "Xcodeで設定が必要（未確認）")

    add("iOSホーム画面名", plist.get("CFBundleDisplayName") == "まなびペット",
        str(plist.get("CFBundleDisplayName")))
    add("公開バージョン", bool(re.search(r"^version:\s*\d+\.\d+\.\d+\+\d+\s*$", pubspec, re.M)),
        (re.search(r"^version:.*$", pubspec, re.M) or ["不明"])[0].strip())
    add("購入商品IDの設計文書",
        "manabi_pet_full_unlock" in (ROOT / "docs/apple_iap_phase2.md").read_text(encoding="utf-8"),
        "非消耗型ID manabi_pet_full_unlock")

    # External App Store Connect account state, signing secrets, or privacy answers
    # must not be inferred from the repository.
    for name in [
        "Apple Developer Program / App Store Connect 登録",
        "有料アプリ契約・税務・銀行情報",
        "IAP商品登録と日本価格・審査画像",
        "Mac + Xcode 26以降でのiOSビルド",
        "実機Sandbox購入・取消・復元",
        "App Store Connectのプライバシー・年齢区分",
        "プライバシーポリシーURL / サポートURL",
        "App Storeスクリーンショットと審査情報",
        "TestFlight / 最終iPad音声試聴",
    ]:
        checks.append((name, None, "外部または実機で要確認"))

    print("まなびペット iOS公開前チェック（ソースのみの静的検査）")
    print("PASS=コード上の確認 / BLOCK=要修正 / MANUAL=人による確認が必要")
    for name, ok, detail in checks:
        status = "PASS" if ok is True else ("BLOCK" if ok is False else "MANUAL")
        print(f"[{status}] {name}: {detail}")
    return sum(ok is not True for _, ok, _ in checks)

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--strict", action="store_true",
                   help="fail while code blockers or manual confirmations remain")
    args = p.parse_args()
    remaining = report()
    print(f"\n未完了または未確認: {remaining} 項目")
    raise SystemExit(1 if args.strict and remaining else 0)
