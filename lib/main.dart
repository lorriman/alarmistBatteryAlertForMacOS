import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'package:universal_platform/universal_platform.dart';

import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Ensure window manager is initialized
  //await windowManager.ensureInitialized();

  // Configure app to launch at startup (default enabled)

  //await LaunchAtStartup.instance.enable();

  // Window manager setup

  if (UniversalPlatform.isDesktop) {
    /*
    await windowManager.ensureInitialized();
    //sleep(Duration(seconds: 2));
    WindowOptions windowOptions = const WindowOptions(
      size: Size(360, 650),
      center: true,
      skipTaskbar: false,
      title: "Alarmist Battery Alert",
      windowButtonVisibility: false,
      //titleBarStyle: TitleBarStyle.hidden,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.minimize();
      await windowManager.show(); // Ensure it’s still accessible
    });
  */
    /*
    await TrayManager.instance.setIcon('assets/icons/app_icon.ico');
    await TrayManager.instance.setTitle('My App');
    await TrayManager.instance.setContextMenu(
      Menu(
        items: [
          MenuItem(key: 'show', label: 'Show App'),
          MenuItem.separator(),
          MenuItem(key: 'exit', label: 'Exit'),
        ],
      ),
    ); */
  }

  // Tray setup

  runApp(MyApp());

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
  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      showPerformanceOverlay: false,
      theme: CupertinoThemeData(
        brightness: MediaQuery.of(context).platformBrightness, // Light or dark
        primaryColor: CupertinoColors.systemPurple,
      ),
      localizationsDelegates: [
        // Default Cupertino localizations
        DefaultCupertinoLocalizations.delegate,
        // Material localizations for LicensePage
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations
            .delegate, // Also needed for text directionality
      ],
      supportedLocales: [
        Locale('en', ''), // English
        // Add other supported locales if needed
      ],
      home: const BatteryMonitorApp(),
    );
  }
}

/*
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alarmist Battery Alert',
      theme: ThemeData(
        brightness: Brightness.light,
        cupertinoOverrideTheme: const CupertinoThemeData(
          brightness: Brightness.light,
          primaryColor: CupertinoColors.activeBlue,
          scaffoldBackgroundColor: CupertinoColors.extraLightBackgroundGray,
          textTheme: CupertinoTextThemeData(
            primaryColor: CupertinoColors.black,
            textStyle: TextStyle(
              color: CupertinoColors.black, // Default text color for light mode
              fontSize: 16,
            ),
          ),
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        cupertinoOverrideTheme: const CupertinoThemeData(
          brightness: Brightness.dark,
          primaryColor: CupertinoColors.activeBlue,
          scaffoldBackgroundColor: CupertinoColors.darkBackgroundGray,
          textTheme: CupertinoTextThemeData(
            primaryColor: CupertinoColors.white,
            textStyle: TextStyle(
              color: CupertinoColors.white, // Default text color for dark mode
              fontSize: 16,
            ),
          ),
        ),
      ),
      themeMode: ThemeMode.system,
      home: const BatteryMonitorApp(),
      debugShowCheckedModeBanner: false,
    );
  }
}
*/
