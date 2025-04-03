import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' as material;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:universal_platform/universal_platform.dart';
import 'package:window_manager/window_manager.dart';
import 'settings_page.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/services.dart';
import 'alert_bottomsheet.dart';

// Define the MethodChannel
const platform = MethodChannel('com.example.app/statusbar');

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

class BatteryMonitorApp extends StatefulWidget {
  const BatteryMonitorApp({super.key});

  @override
  State<BatteryMonitorApp> createState() => _BatteryMonitorAppState();
}

class _BatteryMonitorAppState extends State<BatteryMonitorApp>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _alertPlayer = AudioPlayer();
  final AudioPlayer _pingPlayer = AudioPlayer();

  //this is for button effects not the icons
  late AnimationController _sweepController;
  late Animation<double> _sweepAnimation;

  //separately - does not use animation widgets above rather timers and methodchannels
  bool _animateIcons = false;

  // State variables
  int _batteryLevel = 0;
  bool _isCharging = false;
  bool _isConnected = false;
  bool _isPaused = false;
  bool _isSnoozed = false;
  bool _isAlerting = false;

  //settings
  int _settingHighChargeLevel = 80;
  int _settingLowChargeLevel = 25;
  //percentage for warning pings
  int _percent = 2;
  String? _settingHighChargePath;
  String? _settingLowChargePath;
  bool _settingRemoveFromDock = false;
  bool _settingPingsEnabled = false;
  bool _settingHighPingEnabled = true;
  bool _settingLowPingEnabled = true;
  bool _settingBringToFrontOnAlert = true;
  bool _settingBringToFrontOnWarning = true;

  int? _prevBatteryLevel;
  final Battery _battery = Battery();
  StreamSubscription<BatteryState>? _batteryStateSubscription;
  BatteryState? _prevBatteryState;

  bool _hasShownAlert = false;
  bool _hasShownHighPing = false;
  bool _hasShownLowPing = false;

  late Timer _timerForStatusBarIconAnimation;
  late Timer _timerForDockIconAnimation;
  Timer? _snoozeTimer;
  Timer? _countdownTimer;
  int _snoozeDurationSeconds = 600; // Default 10 minutes in seconds
  int _remainingSnoozeSeconds = 0;

  //in case of double instantiation, a flutter hazard
  static int _instanceCount = 0;

  @override
  void initState() {
    super.initState();
    print('initState BatteryMonitorApp: ${this.hashCode}');
    _instanceCount++;
    assert(_instanceCount == 1);

    _loadSettings().then((_) {
      _doSettings();
      _initPausebuttonAnimators();
      _initTimerForStatusBarIconAnimation();
      _initTimerForDockIconAnimation();
      _startBatteryMonitoring();
    });
  }

  void _initPausebuttonAnimators() {
    _sweepController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _sweepAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _sweepController,
        curve: Curves.easeInOut,
      ),
    );
  }

  _initTimerForStatusBarIconAnimation() {
    _timerForStatusBarIconAnimation =
        Timer.periodic(const Duration(milliseconds: 150), (timer) async {
      if (_animateIcons) animateMacOSStatusBarIcon();
    });
  }

  _initTimerForDockIconAnimation() {
    _timerForDockIconAnimation =
        Timer.periodic(const Duration(milliseconds: 40), (timer) async {
      if (_animateIcons) animateMacOSDockIcon();
    });
  }

  void _startSnoozeCountdown() {
    _countdownTimer?.cancel();
    _remainingSnoozeSeconds = _snoozeDurationSeconds;
    _countdownTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingSnoozeSeconds > 0) {
          _remainingSnoozeSeconds--;
        } else {
          _isSnoozed = false;
          _countdownTimer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    print('disposing BatteryMonitorApp ');
    _timerForDockIconAnimation.cancel();
    _timerForStatusBarIconAnimation.cancel();
    _snoozeTimer?.cancel();
    _countdownTimer?.cancel();
    _batteryStateSubscription?.cancel();
    _alertPlayer.dispose();
    _pingPlayer.dispose();
    _sweepController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    _settingHighChargeLevel = await prefs.getInt('high_charge') ?? 80;
    _settingLowChargeLevel = await prefs.getInt('low_charge') ?? 20;
    _settingHighPingEnabled = await prefs.getBool('high_ping') ?? false;
    _settingLowPingEnabled = await prefs.getBool('low_ping') ?? false;
    _settingHighChargePath = await prefs.getString('high_charge_path');
    _settingLowChargePath = await prefs.getString('low_charge_path');
    _settingPingsEnabled = await prefs.getBool('warning_pings') ?? false;
    _settingRemoveFromDock = await prefs.getBool('remove_from_dock') ?? false;
    p('MAIN _loadSettings', '_settingRemoveFromDock', _settingRemoveFromDock);
    _settingBringToFrontOnAlert =
        await prefs.getBool('bring_to_front_alert') ?? true;
    _settingBringToFrontOnWarning =
        await prefs.getBool('bring_to_front_warning') ?? false;
  }

  _doSettings() async {
    p('MAIN _doSettings', '_settingRemoveFromDock', _settingRemoveFromDock);
    if (_settingRemoveFromDock)
      hideMacOSDockIcon();
    else
      showMacOSDockIcon();
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('high_charge', _settingHighChargeLevel);
    await prefs.setInt('low_charge', _settingLowChargeLevel);
    await prefs.setBool('high_ping', _settingHighPingEnabled);
    await prefs.setBool('low_ping', _settingLowPingEnabled);
    await prefs.setBool('warning_pings', _settingPingsEnabled);
    await prefs.setBool('remove_from_Dock', _settingRemoveFromDock);
    p('MAIN _saveSettings', '_settingRemoveFromDock', _settingRemoveFromDock);
  }

  void _startBatteryMonitoring() {
    _battery.batteryState.then(_updateBatteryState);
    _batteryStateSubscription =
        _battery.onBatteryStateChanged.listen(_updateBatteryState);
  }

  void _updateBatteryState(BatteryState state) async {
    _isConnected = {BatteryState.charging, BatteryState.connectedNotCharging}
        .contains(state);
    _isCharging = state == BatteryState.charging;
    _batteryLevel = await _battery.batteryLevel;

    if (_prevBatteryState != state) {
      _isSnoozed = false;
      _isPaused = false;
      _animateIcons = false;
      resetBringToFrontFlags();
      resetMacOSDockIcon();
      resetMacOSStatusBarIcon();
      if (ModalRoute.of(context)?.isCurrent == false) {
        Navigator.pop(context);
      }
    }
    _prevBatteryState = state;
    if (mounted)
      setState(() {
        _handleBatteryChanges();
      });
  }

  void resetBringToFrontFlags() {
    _hasShownAlert = false;
    _hasShownHighPing = false;
    _hasShownLowPing = false;
  }

  void _handleBatteryChanges() {
    if (_isPaused || _isSnoozed) {
      _stopAudio();
      return;
    }

    int delta =
        _prevBatteryLevel != null ? _batteryLevel - _prevBatteryLevel! : 0;
    _prevBatteryLevel = _batteryLevel;

    if (_isConnected) {
      if (_batteryLevel >= _settingHighChargeLevel) {
        _playHighChargeAudio();
        _animateIcons = true;
        if (_settingBringToFrontOnAlert && !_hasShownAlert) {
          _bringToFront();
          _hasShownAlert = true;
          if (false)
            showCupertinoModalPopup(
              context: context,
              builder: (context) => BatteryAlertBottomSheet(
                onPause: () {
                  setState(() {
                    _isPaused = true;
                    _stopAudio();
                  });
                  Navigator.pop(context);
                },
                onSnooze: () {
                  setState(() {
                    _isSnoozed = true;
                    _stopAudio();
                    _snoozeTimer?.cancel();
                    _snoozeDurationSeconds = 600; // 10 minutes
                    _snoozeTimer =
                        Timer(Duration(seconds: _snoozeDurationSeconds), () {
                      setState(() => _isSnoozed = false);
                    });
                    _startSnoozeCountdown();
                  });
                  Navigator.pop(context);
                },
              ),
            );

          if (true)
            showCupertinoSheet(
              context: context,
              pageBuilder: (context) => Container(
                height: 300,
                color: CupertinoTheme.of(context).scaffoldBackgroundColor,
                child: BatteryAlertBottomSheet(
                  onPause: () {
                    setState(() {
                      _isPaused = true;
                      _stopAudio();
                    });
                    Navigator.pop(context);
                  },
                  onSnooze: () {
                    setState(() {
                      _isSnoozed = true;
                      _stopAudio();
                      _snoozeTimer?.cancel();
                      _snoozeDurationSeconds = 600; // 10 minutes
                      _snoozeTimer =
                          Timer(Duration(seconds: _snoozeDurationSeconds), () {
                        setState(() => _isSnoozed = false);
                      });
                      _startSnoozeCountdown();
                    });
                    Navigator.pop(context);
                  },
                ),
              ),
            );
        }
      } else if (_settingHighPingEnabled &&
          _batteryLevel >= _settingHighChargeLevel - _percent &&
          _batteryLevel < _settingHighChargeLevel &&
          delta > 0) {
        _playHighPing();
        /* remove ping bring to front
         if (_settingBringToFrontOnWarning && !_hasShownHighPing) {
          _bringToFront();
          _hasShownHighPing = true;
        }*/
      } else {
        _stopAudio();
      }
    } else {
      if (_batteryLevel <= _settingLowChargeLevel) {
        _playLowChargeAudio();
        _animateIcons = true;
        if (_settingBringToFrontOnAlert && !_hasShownAlert) {
          _bringToFront();
          _hasShownAlert = true;
          if (false)
            showCupertinoModalPopup(
              context: context,
              builder: (context) => BatteryAlertBottomSheet(
                onPause: () {
                  setState(() {
                    _isPaused = true;
                    _stopAudio();
                  });
                  Navigator.pop(context);
                },
                onSnooze: () {
                  setState(() {
                    _isSnoozed = true;
                    _stopAudio();
                    _snoozeTimer?.cancel();
                    _snoozeDurationSeconds = 600; // 10 minutes
                    _snoozeTimer =
                        Timer(Duration(seconds: _snoozeDurationSeconds), () {
                      setState(() => _isSnoozed = false);
                    });
                    _startSnoozeCountdown();
                  });
                  Navigator.pop(context);
                },
              ),
            );
          if (true)
            showCupertinoSheet(
              context: context,
              pageBuilder: (context) => Container(
                height: 300,
                color: CupertinoTheme.of(context).scaffoldBackgroundColor,
                child: BatteryAlertBottomSheet(
                  onPause: () {
                    setState(() {
                      _isPaused = true;
                      _stopAudio();
                    });
                    Navigator.pop(context);
                  },
                  onSnooze: () {
                    setState(() {
                      _isSnoozed = true;
                      _stopAudio();
                      _snoozeTimer?.cancel();
                      _snoozeDurationSeconds = 600; // 10 minutes
                      _snoozeTimer =
                          Timer(Duration(seconds: _snoozeDurationSeconds), () {
                        setState(() => _isSnoozed = false);
                      });
                      _startSnoozeCountdown();
                    });
                    Navigator.pop(context);
                  },
                ),
              ),
            );
        }
      } else if (_settingLowPingEnabled &&
          _batteryLevel <= _settingLowChargeLevel + _percent &&
          _batteryLevel > _settingLowChargeLevel &&
          delta < 0) {
        _playLowPing();
        /* remove ping bring to front
        if (_settingBringToFrontOnWarning && !_hasShownLowPing) {
          _bringToFront();
          _hasShownLowPing = true;
        } */
      } else {
        _stopAudio();
      }
    }
  }

  Future<void> _playHighChargeAudio(
      {bool loop = true, bool test = false}) async {
    await _pingPlayer.stop();
    await _alertPlayer.setSource((_settingHighChargePath ?? '') != ''
        ? DeviceFileSource(_settingHighChargePath!)
        : AssetSource('audio/high_charge.m4a'));
    if (loop)
      await _alertPlayer.setReleaseMode(ReleaseMode.loop);
    else
      await _alertPlayer.setReleaseMode(ReleaseMode.stop);
    await _alertPlayer.resume();
    if (mounted)
      setState(() {
        if (!test) _isAlerting = true;
      });
  }

  Future<void> _playLowChargeAudio(
      {bool loop = true, bool test = false}) async {
    await _pingPlayer.stop();
    await _alertPlayer.setSource((_settingLowChargePath ?? '') != ''
        ? DeviceFileSource(_settingLowChargePath!)
        : AssetSource('audio/low_charge.m4a'));
    if (loop)
      await _alertPlayer.setReleaseMode(ReleaseMode.loop);
    else
      await _alertPlayer.setReleaseMode(ReleaseMode.stop);
    await _alertPlayer.resume();
    if (mounted)
      setState(() {
        if (!test) _isAlerting = true;
      });
  }

  Future<void> _bringToFront() async {
    if (UniversalPlatform.isMacOS) await showMacOSPopover();
    //don't resetBringToFrontFlags here, ping flags are affected
  }

  Future<void> _playHighPing() async {
    await _pingPlayer.setSource(AssetSource('audio/ping2.m4a'));
    await _pingPlayer.resume();
  }

  Future<void> _playLowPing() async {
    await _pingPlayer.setSource(AssetSource('audio/low_ping2.m4a'));
    await _pingPlayer.resume();
  }

  Future<void> _stopAudio() async {
    await _alertPlayer.stop();
    await _pingPlayer.stop();
    if (mounted)
      setState(() {
        _isAlerting = false;
      });
  }

  @override
  void onTrayIconMouseDown() {
    windowManager.show();
    windowManager.restore();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    if (menuItem.key == 'exit') {
      windowManager.close();
    } else if (menuItem.key == 'show') {
      windowManager.show();
      windowManager.restore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: material.Theme.of(context).brightness == material.Brightness.dark
          ? _darkTheme()
          : _lightTheme(),
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoTheme.of(context).scaffoldBackgroundColor,
        navigationBar: CupertinoNavigationBar(
          backgroundColor: CupertinoTheme.of(context).barBackgroundColor,
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            child: Icon(
              CupertinoIcons.power,
              color: CupertinoColors.systemRed,
            ),
            onPressed: () {
              exit(0);
            },
          ),
          middle: Text(
            'Alarmist Battery Alert',
            style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
          ),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            child: Icon(
              CupertinoIcons.settings,
              color: CupertinoTheme.of(context).primaryColor,
            ),
            onPressed: () => Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => SettingsPage(
                  onHighChargePathChanged: (path) =>
                      setState(() => _settingHighChargePath = path),
                  onLowChargePathChanged: (path) =>
                      setState(() => _settingLowChargePath = path),
                  playDefaultHigh: () =>
                      _playHighChargeAudio(loop: false, test: true),
                  playDefaultLow: () =>
                      _playLowChargeAudio(loop: false, test: true),
                  onSavedNewSettings: () async {
                    await _loadSettings();
                    p('MAIN CupertinoPageRoute', '_settingRemoveFromDock',
                        _settingRemoveFromDock);
                    await _doSettings();
                  },
                ),
              ),
            ),
/*                .then((value) {
              _loadSettings();
              _doSettings();
            }),*/
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildBatteryStatusSection(),
                const SizedBox(height: 40),
                _buildChargeThresholdControls(),
                const Spacer(),
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  material.ThemeData _lightTheme() {
    return material.ThemeData(
      brightness: material.Brightness.light,
      primaryColor: CupertinoColors.activeBlue,
      scaffoldBackgroundColor: CupertinoColors.extraLightBackgroundGray,
      textTheme: const material.TextTheme(
        headlineSmall: TextStyle(
          fontWeight: FontWeight.bold,
          color: CupertinoColors.black,
        ),
        bodyMedium: TextStyle(color: CupertinoColors.systemGrey),
      ),
    );
  }

  material.ThemeData _darkTheme() {
    return material.ThemeData(
      brightness: material.Brightness.dark,
      primaryColor: CupertinoColors.activeBlue,
      scaffoldBackgroundColor: CupertinoColors.darkBackgroundGray,
      textTheme: const material.TextTheme(
        headlineSmall: TextStyle(
          fontWeight: FontWeight.bold,
          color: CupertinoColors.white,
        ),
        bodyMedium: TextStyle(color: CupertinoColors.systemGrey2),
      ),
    );
  }

  Widget _buildBatteryStatusSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      width: double.infinity,
      decoration: BoxDecoration(
        color: CupertinoTheme.of(context).barBackgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '$_batteryLevel%',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            //to avoid confusion don't show 'discharging' when connected
            '${_isConnected ? "Connected" : "Disconnected"}${_isCharging ? ", Charging" : (_isConnected ? "" : ', Discharging')}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildChargeThresholdControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildThresholdControl(
          pingText: 'pings from 5% before',
          title: 'High Charge Threshold',
          value: _settingHighChargeLevel,
          pingEnabled: _settingHighPingEnabled,
          onChangedValue: (value) async {
            if (value.round() > _settingLowChargeLevel) {
              setState(() {
                _settingHighChargeLevel = value.round();
              });
              await _saveSettings();
            }
          },
          onChangedSwitch: (value) async {
            setState(() {
              _settingHighPingEnabled = value;
            });
            await _saveSettings();
          },
        ),
        const SizedBox(height: 30),
        _buildThresholdControl(
          pingText: 'low pings from 5% before',
          title: 'Low Charge Threshold',
          value: _settingLowChargeLevel,
          pingEnabled: _settingLowPingEnabled,
          onChangedValue: (value) async {
            if (value.round() < _settingHighChargeLevel) {
              setState(() {
                _settingLowChargeLevel = value.round();
              });
              await _saveSettings();
            }
          },
          onChangedSwitch: (value) async {
            setState(() {
              _settingLowPingEnabled = value;
            });
            await _saveSettings();
          },
        ),
        if (_isSnoozed) ...[
          const SizedBox(height: 30), // Equal spacing above
          Container(
            height: 110,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Snoozed ',
                  style: TextStyle(
                    color: CupertinoColors.systemRed,
                    fontWeight: FontWeight.bold,
                    fontSize: 20, // Larger text size
                  ),
                ),
                SizedBox(
                  width: 70, //otherwise it overflows
                  child: Text(
                    '${(_remainingSnoozeSeconds ~/ 60).toString().padLeft(2, '0')}:${(_remainingSnoozeSeconds % 60).toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: CupertinoColors.systemRed,
                      fontWeight: FontWeight.bold,
                      fontSize: 20, // Larger text size
                    ),
                  ),
                ),
              ],
            ),
          ),
          //const SizedBox(height: 60), // Equal spacing below
        ],
      ],
    );
  }

  Widget _buildThresholdControl({
    required String title,
    required int value,
    required bool pingEnabled,
    required Function(double) onChangedValue,
    required Function(bool) onChangedSwitch,
    required String pingText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            '$title: $value%',
            style: TextStyle(
              color: CupertinoTheme.of(context).textTheme.textStyle.color,
            ),
          ),
        ),
        CupertinoSlider(
          value: value.toDouble(),
          min: 0,
          max: 100,
          divisions: 100,
          onChanged: onChangedValue,
          activeColor: CupertinoTheme.of(context).primaryColor,
        ),
        /*Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                pingText,
                style: TextStyle(
                  color: CupertinoTheme.of(context).textTheme.textStyle.color,
                ),
              ),
              CupertinoSwitch(
                value: pingEnabled,
                onChanged: onChangedSwitch,
                activeTrackColor: CupertinoTheme.of(context).primaryColor,
              ),
            ],
          ),
        ),*/
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: AnimatedBuilder(
            animation:
                _isAlerting ? _sweepAnimation : AlwaysStoppedAnimation(0.0),
            builder: (context, child) {
              return CupertinoButton(
                padding: EdgeInsets.zero,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8.0),
                  decoration: BoxDecoration(
                    color: _isPaused
                        ? CupertinoColors.systemRed
                        : CupertinoTheme.of(context).primaryColor,
                    gradient: _isAlerting
                        ? LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              _isPaused
                                  ? CupertinoColors.systemRed
                                  : CupertinoTheme.of(context).primaryColor,
                              CupertinoTheme.of(context)
                                  .primaryColor
                                  .withValues(alpha: _sweepAnimation.value),
                              _isPaused
                                  ? CupertinoColors.systemRed
                                  : Colors.grey,
                            ],
                            stops: [
                              0.0,
                              _sweepAnimation.value,
                              1.0,
                            ],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Center(
                    child: Text(
                      _isPaused ? 'Resume Alerts' : 'Pause Alerts',
                      style: const TextStyle(color: CupertinoColors.white),
                    ),
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _isPaused = !_isPaused;
                    final isResumed = !_isPaused;
                    if (_isPaused) _stopAudio();
                    if (isResumed) resetBringToFrontFlags();
                  });
                },
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
