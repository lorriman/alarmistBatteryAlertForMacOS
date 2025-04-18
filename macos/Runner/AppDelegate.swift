import AppKit
import Cocoa
import FlutterMacOS
import Foundation
import os.log
import UserNotifications



@main
class AppDelegate: FlutterAppDelegate {
    // Instance of the status bar controller
    var statusBarController: StatusBarController?
    var channel: FlutterMethodChannel? // Store the channel for later use

    // Instance of the popover that will display the Flutter UI
    var flutterUIPopover = NSPopover()

    private var animateDockIndex: Int = 3 // the first two are B&W for the statusbar

    override init() {
        // Set the popover behavior to transient, meaning it will close when the user clicks outside of it
        flutterUIPopover.behavior = .transient
        // setDockIcon("")
    }

    // Function to determine whether the application should terminate when the last window is closed
    override func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool {
        // Return false to keep the application running even if all windows are closed
        return false
    }

    // quit if secondary instance
    override func applicationWillFinishLaunching(_: Notification) {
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
        DispatchQueue.main.asyncAfter(deadline: .now()) {
            self.statusBarController = StatusBarController(self.flutterUIPopover, mainFlutterWindow: self.mainFlutterWindow, methodChannel: self.channel!)
            if self.statusBarController == nil {
                logToFile("Error: Status bar item button is nil")
            } else {
                // retired: this is a hack to get the launch window to appear near the status item
                self.statusBarController?.showPopover(self)
                //self.statusBarController?.hidePopover(self)
                //self.statusBarController?.showPopover(self)
            }
        }

        // Hide the default Flutter window instead of closing it
        mainFlutterWindow?.orderOut(nil) // Hide the window

        logToFile(mainFlutterWindow == nil ? "mainFlutterWindow=nil" : "mainFlutterWindow is not nil")

        // Set up the MethodChannel
        channel = FlutterMethodChannel(
            name: "com.example.app/Alarmist",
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
                // setDockIcon("AppIcon")
                result(nil)
            case "getLogFilePath":
                result(globalLogFilePath)
            case "getSwapUsage":
                //logToFile("Method Channel getSwapUsage  invoked")
                if let arguments = call.arguments as? [String: String],
                   let unitString = arguments["unit"],
                   unitString == "gigabytes"
                {
                    result(flutterFetchSwapUsage(unit: .gigabytes))
                } else {
                    result(flutterFetchSwapUsage(unit: .megabytes)) // Default case
                }

       case "showNotification":
           // Extract arguments
           guard let args = call.arguments as? [String: Any],
                 let title = args["title"] as? String,
                 let body = args["body"] as? String,
                 let persistent = args["persistent"] as? Bool else {
               result(FlutterError(code: "INVALID_ARGUMENTS", message: "Title, body, or persistent missing", details: nil))
               return
           }

           // Call the notification function
           self.showNotification(title: title, body: body, persistent: persistent)
           result(nil) // Success

            default:
                result(FlutterMethodNotImplemented)
            }
        }

        // Call the superclass's applicationDidFinishLaunching function to perform any additional setup
        super.applicationDidFinishLaunching(aNotification)
    }



    // Function called when the application is about to quit
    override func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        // Show the popover when the Dock icon is clicked
        if let statusBarController = statusBarController {
            statusBarController.showPopover(self)
        }
        return true
    }

    func showDockIcon() {
        NSApp.setActivationPolicy(.regular)
        // NSApp.activate(ignoringOtherApps: true)
    }

    func hideDockIcon() {
        NSApp.setActivationPolicy(.accessory)
        // mainFlutterWindow?.makeKeyAndOrderFront(nil)
        if let statusBarController = statusBarController {
            // statusBarController.showPopover(self)
        }
    }

    func setDockIcon(_ iconAsset: String) {
        // Load your image (e.g., from the asset catalog or a file)
        // assert(iconAsset !="" , NSLog("iconAsset is empty") )
        // assert(iconAsset !="" , {return NSLog("iconAsset is empty string")}() )
        if let newIcon = NSImage(named: iconAsset) {
            // Set the new icon to the Dock
            NSApplication.shared.dockTile.contentView = NSImageView(image: newIcon)
            NSApplication.shared.dockTile.display()
        } else {
            print("Error: Could not load the custom Dock icon image from assets:" + iconAsset)
        }
    }

    func animateDockIcon() {
        setDockIcon("DockAnimate256_" + String(animateDockIndex))
        animateDockIndex += 1
        if animateDockIndex == 13 {
            animateDockIndex = 1
        }
    }

    func resetDockIcon() {
        NSApplication.shared.applicationIconImage = nil
    }

func showNotification(title: String, body: String, persistent: Bool = false) {
    let center = UNUserNotificationCenter.current()

    // Remove all previous notifications from this app
    center.removeAllDeliveredNotifications()
    center.removeAllPendingNotificationRequests()

    // If title is "clear", return immediately
    if title.lowercased() == "clear" {
        return
    }

    // Request permission
    center.requestAuthorization(options: [.alert, .sound]) { granted, error in
        if let error = error {
            print("Error requesting authorization: \(error)")
            return
        }

        if granted {
            // Create notification content
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default

            if persistent {
                // Configure for persistent notification
                content.categoryIdentifier = "PERSISTENT_NOTIFICATION"
                content.userInfo = ["persistent": true] // Optional for identification
            }

            // Create trigger (immediate)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)

            // Create request
            let request = UNNotificationRequest(identifier: UUID().uuidString,
                                                content: content,
                                                trigger: trigger)

            if persistent {
                // Register a category for persistent behavior
                let dismissAction = UNNotificationAction(identifier: "DISMISS_ACTION",
                                                         title: "Dismiss",
                                                         options: [.destructive])
                let category = UNNotificationCategory(identifier: "PERSISTENT_NOTIFICATION",
                                                      actions: [dismissAction],
                                                      intentIdentifiers: [],
                                                      options: [])
                center.setNotificationCategories([category])
            }

            // Schedule notification
            center.add(request) { error in
                if let error = error {
                    print("Error scheduling notification: \(error)")
                }
            }
        }
    }
}
    override func applicationSupportsSecureRestorableState(_: NSApplication) -> Bool {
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
 @main
 class AppDelegate: FlutterAppDelegate {

 //original
   override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
     return false
   }
   //end original
 }
 */
