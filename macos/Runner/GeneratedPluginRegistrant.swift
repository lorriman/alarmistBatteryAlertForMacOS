import Cocoa
import FlutterMacOS
import window_manager // If window_manager is a dependency

@objc class GeneratedPluginRegistrant: NSObject {
    @objc static func register(with registry: FlutterPluginRegistry) {
        WindowManagerPlugin.register(with: registry) // Example registration
    }
}
