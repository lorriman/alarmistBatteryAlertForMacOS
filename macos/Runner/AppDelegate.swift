import Cocoa
import FlutterMacOS
import os.log
import Foundation
import AppKit

@main
class AppDelegate: FlutterAppDelegate {
    // Instance of the status bar controller
    var statusBarController: StatusBarController?
    var channel: FlutterMethodChannel? // Store the channel for later use

    // Instance of the popover that will display the Flutter UI
    var flutterUIPopover = NSPopover()

    private var animateDockIndex: Int = 3 //the first two are B&W for the statusbar

    override init() {
        // Set the popover behavior to transient, meaning it will close when the user clicks outside of it
        flutterUIPopover.behavior = .transient
        //setDockIcon("")
    }

    // Function to determine whether the application should terminate when the last window is closed
    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // Return false to keep the application running even if all windows are closed
        return false
    }

    //quit if secondary instance
    override func applicationWillFinishLaunching(_ notification: Notification) {
            let bundleID = Bundle.main.bundleIdentifier!
            let runningApps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)

            if runningApps.count > 1 {
                for app in runningApps {
                    if app != NSRunningApplication.current {
                        logToFile("2nd instance of app, quitting")
                        app.activate(options: .activateIgnoringOtherApps)
                        NSApp.terminate(nil) // Quit before fully launching
                        exit(0)
                        break
                    }
                }
            }
        }

    // Function called when the application has finished launching
    override func applicationDidFinishLaunching(_ aNotification: Notification) {
        // Get the FlutterViewController from the main Flutter window
        guard let flutterViewController = mainFlutterWindow?.contentViewController as? FlutterViewController else {
            logToFile("Error: Failed to get FlutterViewController")
            return
        }

        // Set the size of the popover
        flutterUIPopover.contentSize = NSSize(width: 360, height: 650) // Change this to your desired size

        // Set the content view controller for the popover to the FlutterViewController
        flutterUIPopover.contentViewController = flutterViewController

        // Initialize the status bar controller with the popover
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.statusBarController = StatusBarController(self.flutterUIPopover,mainFlutterWindow: self.mainFlutterWindow, methodChannel: self.channel!)
            logToFile("StatusBarController initialized")
            if self.statusBarController == nil {
                logToFile("Error: Status bar item button is nil")
            }
        }

        // Hide the default Flutter window instead of closing it
        mainFlutterWindow?.orderOut(nil) // Hide the window
        logToFile(mainFlutterWindow == nil ? "mainFlutterWindow=nil" : "mainFlutterWindow is not nil")

       // Set up the MethodChannel
        channel = FlutterMethodChannel(
            name: "com.example.app/statusbar",
            binaryMessenger: flutterViewController.engine.binaryMessenger
        )

 // Handle method calls from Flutter
        channel?.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
            switch call.method {
            case "showPopover":
                // Call the showPopover function from StatusBarController
                if let statusBarController = self.statusBarController {
                    statusBarController.showPopover(self)
                    result(nil) // Success, no return value
                } else {
                    logToFile("UNAVAILABLE Status bar button not available")
                    result(FlutterError(code: "UNAVAILABLE", message: "Status bar button not available", details: nil))
                }
               case "hideDockIcon":
                self.hideDockIcon()
                result(nil)
               case "showDockIcon":
               self.showDockIcon()
               result(nil)
            case "animateStatusBarIcon":
                self.statusBarController?.animateIcon()
                result(nil)
            case "animateDockIcon":
                self.animateDockIcon()
                result(nil)
            case "resetStatusBarIcon":
                self.statusBarController?.resetIcon()
                result(nil)
            case "resetDockIcon":
                self.resetDockIcon()
                //setDockIcon("AppIcon")
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }


        // Call the superclass's applicationDidFinishLaunching function to perform any additional setup
        super.applicationDidFinishLaunching(aNotification)
    }

    override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Show the popover when the Dock icon is clicked
        if let statusBarController = statusBarController {
            statusBarController.showPopover(self)
        }
        return true
    }

     func showDockIcon() {
            NSApp.setActivationPolicy(.regular)
            //NSApp.activate(ignoringOtherApps: true)
        }

        func hideDockIcon() {
            NSApp.setActivationPolicy(.accessory)
            //mainFlutterWindow?.makeKeyAndOrderFront(nil)
             if let statusBarController = statusBarController {
                        //statusBarController.showPopover(self)
                    }

        }


        func setDockIcon(_ iconAsset : String) {
            // Load your image (e.g., from the asset catalog or a file)
            //assert(iconAsset !="" , NSLog("iconAsset is empty") )
            //assert(iconAsset !="" , {return NSLog("iconAsset is empty string")}() )
            if let newIcon = NSImage(named: iconAsset) {
                // Set the new icon to the Dock
                NSApplication.shared.dockTile.contentView = NSImageView(image: newIcon)
                NSApplication.shared.dockTile.display()
            } else {
                print("Error: Could not load the custom Dock icon image from assets:" + iconAsset)
            }
        }

        func animateDockIcon(){
               setDockIcon("DockAnimate256_" + String(animateDockIndex) )
               animateDockIndex += 1
               if animateDockIndex == 13 {
                   animateDockIndex = 1
               }
        }

        func resetDockIcon(){
            NSApplication.shared.applicationIconImage=nil;
        }



        override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
          return true
        }
}

func consoleLogAssert(_ message: String, line: Int = #line, function: String = #function, file: String = #file) -> String {
    let location = "\(line) \(function) \(file)"
    let s = message + " at " + location
    NSLog(s)
    return s
}


/*
import Cocoa
import FlutterMacOS
import os.log
import Foundation

@main
class AppDelegate: FlutterAppDelegate {
    // Instance of the status bar controller
    var statusBarController: StatusBarController?

    // Instance of the popover that will display the Flutter UI
    var flutterUIPopover = NSPopover()

    override init() {
        logToFile("AppDelegate: FlutterAppDelegate init")
        // Set the popover behavior to transient, meaning it will close when the user clicks outside of it
        flutterUIPopover.behavior = .transient
    }

    // Function to determine whether the application should terminate when the last window is closed
    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // Return false to keep the application running even if all windows are closed
        return false
    }

    // Function called when the application has finished launching
    override func applicationDidFinishLaunching(_ aNotification: Notification) {
        // Get the FlutterViewController from the main Flutter window
        let flutterViewController: FlutterViewController =
            mainFlutterWindow?.contentViewController as! FlutterViewController

        // Set the size of the popover
        flutterUIPopover.contentSize = NSSize(width: 360, height: 650) // Change this to your desired size

        // Set the content view controller for the popover to the FlutterViewController
        flutterUIPopover.contentViewController = flutterViewController

        // Initialize the status bar controller with the popover
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.statusBarController = StatusBarController(self.flutterUIPopover)
            logToFile("StatusBarController initialized")
            if self.statusBarController == nil {
                logToFile("Error: Status bar item button is nil")
            }
        }

        // Hide the default Flutter window instead of closing it
        mainFlutterWindow?.orderOut(nil) // Hide the window
        logToFile(mainFlutterWindow == nil ? "mainFlutterWindow=nil" : "mainFlutterWindow is not nil")

        // Call the superclass's applicationDidFinishLaunching function to perform any additional setup
        super.applicationDidFinishLaunching(aNotification)
    }

    override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Show the popover when the Dock icon is clicked
        if let statusBarController = statusBarController {
            statusBarController.showPopover(self)
        }
        return true
    }
}

*/
/*
import Cocoa
import FlutterMacOS
import os.log
import Foundation
//import package_info_plus_macos // Add this import if using package_info_plus

@main
class AppDelegate: FlutterAppDelegate {
  // Instance of the status bar controller
  var statusBarController: StatusBarController?

  // Instance of the popover that will display the Flutter UI
  var flutterUIPopover = NSPopover.init()

  // Initializer for the AppDelegate class
  override init() {

          logToFile("AppDelegate: FlutterAppDelegate init")
    // Set the popover behavior to transient, meaning it will close when the user clicks outside of it
    flutterUIPopover.behavior = NSPopover.Behavior.transient
  }

  // Function to determine whether the application should terminate when the last window is closed
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    // Return false to keep the application running even if all windows are closed
    return false
  }

  // Function called when the application has finished launching
  override func applicationDidFinishLaunching(_ aNotification: Notification) {
    // Get the FlutterViewController from the main Flutter window
    let flutterViewController: FlutterViewController =
      mainFlutterWindow?.contentViewController as! FlutterViewController

    // Set the size of the popover
    flutterUIPopover.contentSize = NSSize(width: 360, height: 650) // Change this to your desired size

    // Set the content view controller for the popover to the FlutterViewController
    flutterUIPopover.contentViewController = flutterViewController

    // Initialize the status bar controller with the popover
    //statusBarController = StatusBarController.init(flutterUIPopover)


    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
     self.statusBarController = StatusBarController(self.flutterUIPopover)
     logToFile("StatusBarController initialized")
        if self.statusBarController == nil {
        logToFile("Error: Status bar item button is nil")
        }
    }

    // Close the default Flutter window as the Flutter UI will be displayed in the popover
    mainFlutterWindow?.close()

    logToFile(mainFlutterWindow==nil ? "mainFlutterWindow=nil" : "mainFlutterWindow is not nil")


    // Call the superclass's applicationDidFinishLaunching function to perform any additional setup
    super.applicationDidFinishLaunching(aNotification)
  }

  override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Show the popover when the Dock icon is clicked
        if let statusBarController = statusBarController {
            statusBarController.showPopover(self)
        }
        return true
    }
      // Action to exit the app

}
*/
/*
@NSApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
    var statusBarItem: NSStatusItem!
            var flutterViewController: FlutterViewController!
            var window: NSWindow!

            override func applicationDidFinishLaunching(_ notification: Notification) {
        // Create status bar item
        let statusBar = NSStatusBar.system
        statusBarItem = statusBar.statusItem(withLength: NSStatusItem.squareLength)

        // Load the icon from assets
        if let iconPath = Bundle.main.path(forResource: "app_icon", ofType: "png", inDirectory: "assets/icons") {
            let icon = NSImage(contentsOfFile: iconPath)
            icon?.size = NSSize(width: 18, height: 18) // Adjust size for status bar
            statusBarItem.button?.image = icon
        } else {
            statusBarItem.button?.title = "MyApp" // Fallback
        }

        // Create the menu
        let menu = NSMenu()

        // Add "Show" menu item
        menu.addItem(NSMenuItem(title: "Show", action: #selector(showWindow), keyEquivalent: ""))

        // Add "Exit" menu item
        menu.addItem(NSMenuItem(title: "Exit", action: #selector(exitApp), keyEquivalent: "q"))

        // Attach the menu to the status bar item
        statusBarItem.menu = menu

        // Initialize Flutter window
        flutterViewController = FlutterViewController()
        window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
        styleMask: [.titled, .closable, .miniaturizable],
        backing: .buffered,
                defer: false
        )
        window.contentViewController = flutterViewController
        window.center()
        window.miniaturize(nil) // Start minimized
    }

    // Action to show the window
    @objc func showWindow(_ sender: Any?) {
        if window.isMiniaturized {
            window.deminiaturize(nil)
        } else if !window.isVisible {
            window.makeKeyAndOrderFront(nil)
        }
    }

    // Action to exit the app
    @objc func exitApp(_ sender: Any?) {
        NSApplication.shared.terminate(nil)
    }

    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false // Keep app running in menu bar
    }
}
*/
/*
@main
class AppDelegate: FlutterAppDelegate {



//original
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }
  //end original
}
*/
