import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter/services.dart';
import 'package:universal_platform/universal_platform.dart';

import 'app.dart';
import 'settings_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Ensure window manager is initialized
  //await windowManager.ensureInitialized();

  // Configure app to launch at startup (default enabled)

  //await LaunchAtStartup.instance.enable();

  // Window manager setup

  if (UniversalPlatform.isDesktop) {
    await windowManager.ensureInitialized();
    sleep(Duration(seconds: 2));
    WindowOptions windowOptions = const WindowOptions(
      size: Size(360, 650),
      center: true,
      skipTaskbar: false,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.minimize();
      await windowManager.show(); // Ensure it’s still accessible
    });
  }

  // Tray setup
/*  await TrayManager.instance.setIcon('assets/icons/app_icon.ico');
  await TrayManager.instance.setTitle('My App');
  await TrayManager.instance.setContextMenu(
    Menu(
      items: [
        MenuItem(key: 'show', label: 'Show App'),
        MenuItem.separator(),
        MenuItem(key: 'exit', label: 'Exit'),
      ],
    ),
  );
*/
  runApp(const MyApp());

  //const platform = MethodChannel('com.example/macos');
  //await platform.invokeMethod('closeInitialWindow');
}

class BatteryMonitorAppRoot extends StatelessWidget {
  const BatteryMonitorAppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      home: BatteryMonitorApp(),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alarmist Battery Alert',
      theme: ThemeData(
        // Light theme (optional, can be customized further)
        brightness: Brightness.light,
        cupertinoOverrideTheme: const CupertinoThemeData(
          brightness: Brightness.light,
          primaryColor: CupertinoColors.activeBlue,
          applyThemeToAll: true,
          scaffoldBackgroundColor: CupertinoColors.extraLightBackgroundGray,
        ),
      ),
      darkTheme: ThemeData(
        // Dark theme (optional, can be customized further)
        brightness: Brightness.dark,
        cupertinoOverrideTheme: const CupertinoThemeData(
          brightness: Brightness.dark,
          primaryColor: CupertinoColors.activeBlue,
          applyThemeToAll: true,
          scaffoldBackgroundColor: CupertinoColors.darkBackgroundGray,
        ),
      ),
      themeMode: ThemeMode.system, // Follows system theme
      home: CupertinoApp(
        initialRoute: '/main',
        routes: {
          '/main': (context) => BatteryMonitorApp(),
          //'/settings': (context) => SettingsPage(),
        },
        color: CupertinoColors.activeOrange,
        theme: CupertinoThemeData(primaryColor: CupertinoColors.activeOrange),
        home: BatteryMonitorApp(),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
