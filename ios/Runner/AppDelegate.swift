import Flutter
import UIKit
import CoreMotion
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let pedometer = CMPedometer()
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    let controller = window!.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(name: "islamy/unlock_reminder",
                                       binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      guard let defaults = UserDefaults(suiteName: "group.app.islamy.prayers") else {
        result(FlutterError(code: "app_group_unavailable",
                            message: "Prayer widget storage is unavailable.", details: nil))
        return
      }
      switch call.method {
      case "widgetOptions":
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let countKey = "istighfar_\(formatter.string(from: Date()))"
        result([
          "battery": defaults.bool(forKey: "battery"),
          "steps": defaults.bool(forKey: "steps"),
          "istighfar": defaults.bool(forKey: "istighfar"),
          "stepsPermission": CMPedometer.authorizationStatus() == .authorized,
          "stepsAvailable": CMPedometer.isStepCountingAvailable(),
          "istighfarCount": defaults.integer(forKey: countKey),
        ])
      case "requestStepsPermission":
        guard CMPedometer.isStepCountingAvailable() else { result(false); return }
        self.pedometer.queryPedometerData(from: Calendar.current.startOfDay(for: Date()), to: Date()) { _, _ in
          DispatchQueue.main.async {
            let granted = CMPedometer.authorizationStatus() == .authorized
            result(granted)
          }
        }
      case "setWidgetOptions":
        guard let arguments = call.arguments as? [String: Bool] else { result(FlutterError(code: "args", message: "Invalid widget options", details: nil)); return }
        for key in ["battery", "steps", "istighfar"] {
          defaults.set(arguments[key] ?? false, forKey: key)
        }
        if #available(iOS 14.0, *) { WidgetCenter.shared.reloadTimelines(ofKind: "PrayerWidget") }
        result(nil)
      case "incrementIstighfar":
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let key = "istighfar_\(formatter.string(from: Date()))"
        defaults.set(defaults.integer(forKey: key) + 1, forKey: key)
        if #available(iOS 14.0, *) { WidgetCenter.shared.reloadTimelines(ofKind: "PrayerWidget") }
        result(defaults.integer(forKey: key))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
