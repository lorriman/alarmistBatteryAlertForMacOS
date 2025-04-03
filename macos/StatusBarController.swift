
import AppKit
import FlutterMacOS

class StatusBarController {
    // Instance of the status bar
    private var appStatusBar: NSStatusBar

    // Instance of the status bar item
    private var statusBarMenuItem: NSStatusItem

    // Instance of the popover that will display the Flutter UI
    private var flutterUIPopover: NSPopover

    // Reference to the main Flutter window
    private weak var mainFlutterWindow: NSWindow?

    private let methodChannel: FlutterMethodChannel // Add the channel

    private var animateIndex: Int = 1


    // Initializer for the StatusBarController class
    init(_ popover: NSPopover, mainFlutterWindow: NSWindow?, methodChannel: FlutterMethodChannel) {

        self.flutterUIPopover = popover
        self.mainFlutterWindow = mainFlutterWindow
        self.methodChannel = methodChannel
        appStatusBar = NSStatusBar.system
        statusBarMenuItem = appStatusBar.statusItem(withLength: 28.0)

        // Configure the status bar item's button
        if let statusBarMenuButton = statusBarMenuItem.button {
            // Set the button's image
            if let iconImage = NSImage(named: "icon") {
                statusBarMenuButton.image = iconImage
            } else {
                logToFile("Icon image not found, using fallback")
                statusBarMenuButton.title = "App" // Fallback to text
            }

            statusBarMenuButton.image?.size = NSSize(width: 32.0, height: 32.0)
            statusBarMenuButton.image?.isTemplate = true

            // Set the button's action to toggle the popover when clicked
            statusBarMenuButton.action = #selector(togglePopover(sender:))

            statusBarMenuButton.target = self

        } else {
            logToFile("statusBarMenuButton did not assign")
        }
    }



    // Function to toggle the popover when the status bar item's button is clicked
    @objc func togglePopover(sender: AnyObject) {
        if flutterUIPopover.isShown {
            hidePopover(sender)
        } else {
            showPopover(sender)
        }
    }

    // Function to show the popover
    func showPopover(_ sender: AnyObject) {
        if let statusBarMenuButton = statusBarMenuItem.button {
            // Hide the main Flutter window
            mainFlutterWindow?.orderOut(nil)

            // Show the popover
            flutterUIPopover.show(relativeTo: statusBarMenuButton.bounds, of: statusBarMenuButton, preferredEdge: NSRectEdge.maxY)
        }
    }

    // Function to hide the popover
    func hidePopover(_ sender: AnyObject) {
        // Hide the popover
        flutterUIPopover.performClose(sender)

         // Notify Flutter that the popover is hidden
                methodChannel.invokeMethod("onPopoverHidden", arguments: nil) { result in
                    if let error = result as? FlutterError {
                        logToFile("Failed to notify Flutter of popover hidden: \(error.message ?? "Unknown error")")
                    }
                }

        // Show the main Flutter window (optional, if you want to restore it)
        // mainFlutterWindow?.orderFront(nil)
        // logToFile("Main Flutter window shown")
    }

    func animateIcon(){
     if let statusBarMenuButton = statusBarMenuItem.button {
                // Set the button's image
                if let iconImage = NSImage(named: "cherrytop" + String(animateIndex) + ".png") {
                    statusBarMenuButton.image = iconImage
                } else {
                    logToFile("Icon image not found, using fallback")
                    statusBarMenuButton.title = "Alert" // Fallback to text
                }

                statusBarMenuButton.image?.size = NSSize(width: 36.0, height: 36.0)
                statusBarMenuButton.image?.isTemplate = true
       }  else {
                     logToFile("statusBarMenuButton did not assign in animateIcon")
                 }
        animateIndex += 1
           if animateIndex == 3 {
               animateIndex = 1
           }

    }

    func resetIcon(){

           if let statusBarMenuButton = statusBarMenuItem.button {
                // Set the button's image
                if let iconImage = NSImage(named: "icon") {
                    statusBarMenuButton.image = iconImage
                } else {
                    logToFile("Icon image not found, using fallback")
                    statusBarMenuButton.title = "App" // Fallback to text
                }

                statusBarMenuButton.image?.size = NSSize(width: 32.0, height: 32.0)
                statusBarMenuButton.image?.isTemplate = true

                // Set the button's action to toggle the popover when clicked
                statusBarMenuButton.action = #selector(togglePopover(sender:))

                statusBarMenuButton.target = self

            } else {
                logToFile("statusBarMenuButton did not assign")
            }

    }

    @objc func exitApp(_ sender: Any?) {
        NSApplication.shared.terminate(nil)
    }


}

// Global variable for log file path
var globalLogFilePath: String = ""

func logToFile(_ message: String) {
    // Static flag to track first use in current session
    struct LogState {
        static var isFirstUse = true
    }

    NSLog(message)
    let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    let logFileURL = documentsDirectory.appendingPathComponent("app_log.txt")

    // Set the global path variable
    globalLogFilePath = logFileURL.path

    let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .long)
    let logMessage = "[\(timestamp)] \(message)\n"

    // Check if this is the first use and truncate if needed
    if LogState.isFirstUse {
        try? "".write(to: logFileURL, atomically: true, encoding: .utf8)
        LogState.isFirstUse = false
    }

    if let fileHandle = try? FileHandle(forWritingTo: logFileURL) {
        fileHandle.seekToEndOfFile()
        if let data = logMessage.data(using: .utf8) {
            fileHandle.write(data)
        }
        fileHandle.closeFile()
    } else {
        NSLog("logging fallback")
        try? logMessage.write(to: logFileURL, atomically: true, encoding: .utf8)
    }
}
