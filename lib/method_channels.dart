// Define the MethodChannel
import 'package:flutter/services.dart';

const platform = MethodChannel('com.example.app/Alarmist');

Future<void> showMacOSNotification(
    String title, String body, bool persistent) async {
  try {
    await platform.invokeMethod('showNotification', {
      'title': title,
      'body': body,
      'persistent': persistent,
    });
    print('Notification triggered');
  } on PlatformException catch (e) {
    print('Error triggering notification: ${e.message}');
  }
}

// Function to show the popover
Future<void> showMacOSPopover() async {
  try {
    await platform.invokeMethod('showPopover');
  } on PlatformException catch (e) {
    print('Failed to show popover: ${e.message}');
  }
}

Future<void> hideMacOSDockIcon() async {
  try {
    await platform.invokeMethod('hideDockIcon');
  } on PlatformException catch (e) {
    print('Failed to hide dock icon: ${e.message}');
  }
}

Future<void> showMacOSDockIcon() async {
  try {
    await platform.invokeMethod('showDockIcon');
  } on PlatformException catch (e) {
    print('Failed to show dock icon: ${e.message}');
  }
}

//use after an animation
Future<void> resetMacOSDockIcon() async {
  try {
    await platform.invokeMethod('resetDockIcon');
  } on PlatformException catch (e) {
    print('Failed to show dock icon: ${e.message}');
  }
}

Future<void> resetMacOSStatusBarIcon() async {
  try {
    await platform.invokeMethod('resetStatusBarIcon');
  } on PlatformException catch (e) {
    print('Failed to show status bar icon: ${e.message}');
  }
}

Future<void> animateMacOSStatusBarIcon() async {
  try {
    await platform.invokeMethod('animateStatusBarIcon');
  } on PlatformException catch (e) {
    print('failed to animate icon: ${e.message}');
  }
}

Future<void> animateMacOSDockIcon() async {
  try {
    await platform.invokeMethod('animateDockIcon');
  } on PlatformException catch (e) {
    print('failed to animate icon: ${e.message}');
  }
}

// Function to show the popover
Future<String?> getLogFilePath() async {
  try {
    return await platform.invokeMethod('getLogFilePath');
  } on PlatformException catch (e) {
    print('Failed to get logfilepath: ${e.message}');
  }
}
