import Cocoa
import FlutterMacOS
import LaunchAtLogin
import os.log
import Foundation

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
        NSLog("NSLog MainFlutterWindow: NSWindow awakeFromNib")
        os_log("os_log MainFlutterWindow: NSWindow awakeFromNib")

        // Create a temporary NSImageView to display the PNG
          let imageView = NSImageView()
          imageView.image = NSImage(named: "icon") // Replace with your PNG's name
          imageView.imageScaling = .scaleProportionallyUpOrDown
          imageView.frame = self.contentView!.bounds

          // Add the image view to the window
          self.contentView?.addSubview(imageView)



    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController

     flutterViewController.view.wantsLayer = true
     flutterViewController.view.layer?.backgroundColor = NSColor.white.cgColor

    self.setFrame(windowFrame, display: true)

      
      // Add FlutterMethodChannel platform code
          FlutterMethodChannel(
            name: "launch_at_startup", binaryMessenger: flutterViewController.engine.binaryMessenger
          )
          .setMethodCallHandler { (_ call: FlutterMethodCall, result: @escaping FlutterResult) in
            switch call.method {
            case "launchAtStartupIsEnabled":
              result(LaunchAtLogin.isEnabled)
            case "launchAtStartupSetEnabled":
              if let arguments = call.arguments as? [String: Any] {
                LaunchAtLogin.isEnabled = arguments["setEnabledValue"] as! Bool
              }
              result(nil)
            default:
              result(FlutterMethodNotImplemented)
            }
          }
      
    RegisterGeneratedPlugins(registry: flutterViewController)

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            imageView.removeFromSuperview()
        }

    super.awakeFromNib()
  }
}
