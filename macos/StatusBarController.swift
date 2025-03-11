//
//  StatusBarController.swift
//  Runner
//
//  Created by Gregory Lorriman on 09/03/2025.
//
/*
import AppKit

class StatusBarController {
    private var appStatusBar: NSStatusBar
    private var statusBarMenuItem: NSStatusItem
    private var flutterUIPopover: NSPopover
    private var statusMenu: NSMenu

    init(_ popover: NSPopover) {
        self.flutterUIPopover = popover
        appStatusBar = NSStatusBar.init()
        statusBarMenuItem = appStatusBar.statusItem(withLength: 28.0)
/*
        // Initialize the menu
        statusMenu = NSMenu()

        // Add toggle item for left-click behavior
        let toggleItem = NSMenuItem(title: "show alarmist app", action: #selector(togglePopover(sender:)), keyEquivalent: "")
        toggleItem.target = self
        statusMenu.addItem(toggleItem)

        // Add separator
        statusMenu.addItem(NSMenuItem.separator())

        // Add quit item
        let exitItem = NSMenuItem(title: "Quit", action: #selector(exitApp(_:)), keyEquivalent: "q")
        exitItem.target = self
        statusMenu.addItem(exitItem)
*/
        // Configure the status bar item's button
        if let statusBarMenuButton = statusBarMenuItem.button {
            statusBarMenuButton.image = #imageLiteral(resourceName: "icon")
            statusBarMenuButton.image?.size = NSSize(width: 32.0, height: 32.0)
            statusBarMenuButton.image?.isTemplate = true
        }

        // Set the menu for the status item
        //statusBarMenuItem.menu = statusMenu

        // Make the first item (toggle) activate on left-click
        //statusBarMenuItem.target = self
        statusBarMenuItem.action = #selector(togglePopover(sender:))
    }

    @objc func togglePopover(sender: AnyObject) {
        if flutterUIPopover.isShown {
            hidePopover(sender)
        } else {
            showPopover(sender)
        }
    }

    func showPopover(_ sender: AnyObject) {
        if let statusBarMenuButton = statusBarMenuItem.button {
            flutterUIPopover.show(relativeTo: statusBarMenuButton.bounds, of: statusBarMenuButton, preferredEdge: NSRectEdge.maxY)
        }
    }

    func hidePopover(_ sender: AnyObject) {
        flutterUIPopover.performClose(sender)
    }

    @objc func exitApp(_ sender: Any?) {
        NSApplication.shared.terminate(nil)
    }
}
*/

import AppKit

func logToFile(_ message: String) {
    NSLog(message)
    let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    let logFileURL = documentsDirectory.appendingPathComponent("app_log.txt")

    let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .long)
    let logMessage = "[\(timestamp)] \(message)\n"

    if let fileHandle = try? FileHandle(forWritingTo: logFileURL) {
        fileHandle.seekToEndOfFile()
        if let data = logMessage.data(using: .utf8) {
            fileHandle.write(data)
        }
        fileHandle.closeFile()
    } else {
        NSLog("logging fallback")
        //NSLog( logFileURL.String)
        try? logMessage.write(to: logFileURL, atomically: true, encoding: .utf8)
    }

    //NSLog("Documents Directory: \(documentsDirectory.path)")
}


class StatusBarController {
    // Instance of the status bar
    private var appStatusBar: NSStatusBar

    // Instance of the status bar item
    private var statusBarMenuItem: NSStatusItem

    // Instance of the popover that will display the Flutter UI
    private var flutterUIPopover: NSPopover

    //private var statusMenu: NSMenu // Add menu property

    // Initializer for the StatusBarController class
    init(_ popover: NSPopover) {
        logToFile("StatusBar started initializing")
        self.flutterUIPopover = popover
        appStatusBar = NSStatusBar.system
        statusBarMenuItem = appStatusBar.statusItem(withLength: 28.0)
/*
         statusMenu = NSMenu()
                let exitItem = NSMenuItem(title: "Quit", action: #selector(exitApp(_:)), keyEquivalent: "q")
                exitItem.target = self
                statusMenu.addItem(exitItem)
*/
        // Configure the status bar item's button
        if let statusBarMenuButton = statusBarMenuItem.button {
            // Set the button's image

            if let iconImage = NSImage(named: "icon") {
                statusBarMenuButton.image = iconImage
            } else {
                logToFile("Icon image not found, using fallback")
                statusBarMenuButton.title = "App" // Fallback to text
            }
            //statusBarMenuButton.image = #imageLiteral(resourceName: "icon") // Change this to your desired image




            statusBarMenuButton.image?.size = NSSize(width: 32.0, height: 32.0)
            statusBarMenuButton.image?.isTemplate = true

            // Set the button's action to toggle the popover when clicked
            statusBarMenuButton.action = #selector(togglePopover(sender:))
            statusBarMenuButton.target = self
            logToFile("StatusBar finished initializing")
             //statusBarMenuItem.menu = statusMenu

        } else {
        logToFile("statusBarMenuButton did not assign")
        }
    }

    // Function to toggle the popover when the status bar item's button is clicked
    @objc func togglePopover(sender: AnyObject) {
        if(flutterUIPopover.isShown) {
            hidePopover(sender)
        }
        else {
            showPopover(sender)
        }
    }

    // Function to show the popover
    func showPopover(_ sender: AnyObject) {
        if let statusBarMenuButton = statusBarMenuItem.button {
            flutterUIPopover.show(relativeTo: statusBarMenuButton.bounds, of: statusBarMenuButton, preferredEdge: NSRectEdge.maxY)
        }
    }

    // Function to hide the popover
    func hidePopover(_ sender: AnyObject) {
        flutterUIPopover.performClose(sender)
    }

    @objc func exitApp(_ sender: Any?) {
        NSApplication.shared.terminate(nil)
    }
}
