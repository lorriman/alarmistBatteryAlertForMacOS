import Cocoa
import FlutterMacOS
import Foundation
import LaunchAtLogin
import os.log

class MainFlutterWindow: NSWindow {
    override func awakeFromNib() {
        // Create a temporary NSImageView to display the PNG
        let imageView = NSImageView()
        imageView.image = NSImage(named: "icon") // Replace with your PNG's name
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.frame = contentView!.bounds

        // Add the image view to the window
        contentView?.addSubview(imageView)

        let flutterViewController = FlutterViewController()

        /* not working
         flutterViewController.view.wantsLayer = true

               if #available(macOS 10.14, *) {
                    NSLog("setting background")
                               self.appearance = NSAppearance(named: .aqua) // Follows system appearance
                               updateBackgroundColor()
                           } else {
                               // Fallback for older macOS versions
                               self.backgroundColor = .white
                           }
         */
        let windowFrame = frame
        contentViewController = flutterViewController

        // flutterViewController.view.layer?.backgroundColor = NSColor.white.cgColor

        // self.setFrame(windowFrame, display: true)

        /*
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
         */

        RegisterGeneratedPlugins(registry: flutterViewController)
        /*
         DispatchQueue.main.asyncAfter(deadline: .now() ) {
          //   imageView.removeFromSuperview()
         }
         */
        super.awakeFromNib()
    }

    // currently not working
    @objc private func updateBackgroundColor() {
        if #available(macOS 10.14, *) {
            let isDarkMode = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            self.backgroundColor = isDarkMode ? .black : .white
        }
    }
}
