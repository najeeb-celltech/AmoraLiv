import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var savedBrightness: CGFloat?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.amoraliv.app/pip",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "setMaxBrightness":
        if self?.savedBrightness == nil {
          self?.savedBrightness = UIScreen.main.brightness
        }
        UIScreen.main.brightness = 1.0
        result(true)
      case "restoreBrightness":
        if let prev = self?.savedBrightness {
          UIScreen.main.brightness = prev
          self?.savedBrightness = nil
        }
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
