import Flutter
import UIKit
import StoreKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "manabi_pet/storekit_entitlement",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, reply in
      switch call.method {
      case "verify":
        let expectedID = call.arguments as? String
        Task { @MainActor in
          reply(await Self.fullUnlockStatus(expectedID: expectedID))
        }
      case "isNonConsumableProduct":
        Task { @MainActor in
          do {
            let products = try await Product.products(for: ["manabi_pet_full_unlock"])
            reply(products.contains {
              $0.id == "manabi_pet_full_unlock" && $0.type == .nonConsumable
            })
          } catch {
            reply(FlutterError(code: "app_store_product_failed", message: nil, details: nil))
          }
        }
      case "sync":
        Task { @MainActor in
          do {
            try await AppStore.sync()
            reply(nil)
          } catch {
            reply(FlutterError(code: "app_store_sync_failed", message: nil, details: nil))
          }
        }
      default:
        reply(FlutterMethodNotImplemented)
      }
    }
  }

  private static func fullUnlockStatus(expectedID: String?) async -> String {
    let productID = "manabi_pet_full_unlock"
    for await entitlement in Transaction.currentEntitlements {
      switch entitlement {
      case .verified(let purchase)
        where purchase.productID == productID
          && purchase.productType == .nonConsumable
          && purchase.revocationDate == nil
          && (expectedID == nil || expectedID == String(purchase.id)):
        return "owned"
      case .unverified(let purchase, _)
        where purchase.productID == productID
          && (expectedID == nil || expectedID == String(purchase.id)):
        return "unknown"
      default:
        break
      }
    }

    // An empty snapshot is not proof of a refund or revocation.
    if let latest = await Transaction.latest(for: productID) {
      switch latest {
      case .verified(let purchase)
        where purchase.productType == .nonConsumable
          && purchase.revocationDate != nil
          && (expectedID == nil || expectedID == String(purchase.id)):
        return "revoked"
      case .verified(let purchase)
        where purchase.productType == .nonConsumable && expectedID == nil:
        // A previously verified transaction exists, but the current snapshot
        // does not establish ownership or a refund.
        return "unknown"
      case .unverified(let purchase, _)
        where expectedID == nil || expectedID == String(purchase.id):
        return "unknown"
      default:
        break
      }
    }
    return "absent"
  }

}
