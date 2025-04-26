import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as material;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:universal_platform/universal_platform.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter/services.dart';
import 'method_channels.dart';
import 'settings_page.dart';
import 'package:battery_plus/battery_plus.dart';
import 'alert_bottomsheet.dart';

String getFormattedTime() {
  final now = DateTime.now();
  final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
  final minute = now.minute.toString().padLeft(2, '0');
  final period = now.hour >= 12 ? 'pm' : 'am';
  return '$hour:$minute$period';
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
  final AudioPlayer _swapPingPlayer = AudioPlayer();

  late AnimationController _sweepController;
  late Animation<double> _sweepAnimation;

  bool _animateIcons = false;

  // State variables
  int _batteryLevel = 0;
  bool _isCharging = false;
  bool _isConnected = false;
  bool _isPaused = false;
  bool _isSnoozed = false;
  bool _isAlerting = false;
  double _swapUsageMB = 0.0; // New variable for swap usage
  bool _isSwapAlerting = false; // New variable for swap alert state
  Timer? _swapCheckTimer; // Timer for swap polling
  Timer? _swapTestTimer;
  int _swapTestCounter = 0;
  DateTime? _swapPauseUntil; // For tracking pause duration

  // Settings
  int _settingHighChargeLevel = 80;
  int _settingLowChargeLevel = 25;
  int _percent = 2;
  String? _settingHighChargePath;
  String? _settingLowChargePath;
  bool _settingRemoveFromDock = false;
  bool _settingPingsEnabled = false;
  bool _settingHighPingEnabled = true;
  bool _settingLowPingEnabled = true;
  bool _settingBringToFrontOnAlert = true;

  int? _prevBatteryLevel;
  final Battery _battery = Battery();
  StreamSubscription<BatteryState>? _batteryStateSubscription;
  BatteryState? _prevBatteryState;

  bool _hasShownAlert = false;

  late Timer _timerForStatusBarIconAnimation;
  late Timer _timerForDockIconAnimation;
  Timer? _snoozeTimer;
  Timer? _countdownTimer;
  int _snoozeDurationSeconds = 600;
  int _remainingSnoozeSeconds = 0;

  static int _instanceCount = 0;

  static const platform = MethodChannel('com.example.app/Alarmist');

  @override
  void initState() {
    super.initState();
    _instanceCount++;
    assert(_instanceCount == 1);

    _loadSettings().then((_) {
      _doSettings();
      _initPauseButtonAnimators();
      _initTimerForStatusBarIconAnimation();
      _initTimerForDockIconAnimation();
      _startBatteryMonitoring();
      _startSwapMonitoring(); // Start swap monitoring
      _startSwapMonitoring_TEST();
    });
  }

  void _initPauseButtonAnimators() {
    _sweepController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _sweepAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _sweepController,
        curve: Curves.easeInOut,
      ),
    );
  }

  // Start animation when needed (e.g., when the pause button is visible)
  void startPauseButtonAnimation() {
    if (!_sweepController.isAnimating) {
      _sweepController.repeat();
    }
  }

// Stop animation when not needed (e.g., when the pause button is hidden)
  void stopPauseButtonAnimation() {
    if (_sweepController.isAnimating) {
      _sweepController.stop();
      _sweepController.reset(); // Optional: reset to initial state
    }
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

  void _startSwapMonitoring() {
    if (kReleaseMode) return;
    _swapCheckTimer = Timer.periodic(Duration(seconds: 1), (timer) async {
      await _checkSwapUsage();
    });
  }

  void _startSwapMonitoring_TEST() {
    if (kReleaseMode) return;
    _swapTestTimer = Timer.periodic(Duration(seconds: 1), (timer) async {
      //_swapTestCounter++;
      if (_swapTestCounter == 10) {
        _swapTestCounter = 0;
        showMacOSNotification("Test", "This is a test", true);
      }
    });
  }

  Future<void> _checkSwapUsage() async {
    if (_isPaused) {
      _stopSwapAudio();
      _isSwapAlerting = false;
      return;
    }
    try {
      final result = await platform.invokeMethod('getSwapUsage');
      if (result is Map) {
        final double swapMB = (result['amount'] as int) / (1024 * 1024);
        if (swapMB != _swapUsageMB) {
          setState(() {
            print('_checkSwapUsage');
            _swapUsageMB = swapMB;
          });
        }

        // Check if swap exceeds 500MB and handle alerting
        if (swapMB > 2000 &&
            (_swapPauseUntil == null ||
                DateTime.now().isAfter(_swapPauseUntil!))) {
          if (!_isSwapAlerting) {
            _playSwapHighPing();
            _isSwapAlerting = true;

            showMacOSNotification(
                "Alarmist Memory Alert",
                "Your Swap memory usage is more than 2GB. SSD at risk. ${getFormattedTime()}",
                false);
          }
        } else if (_isSwapAlerting && swapMB <= 2000) {
          _stopSwapAudio();
          _isSwapAlerting = false;
          showMacOSNotification("clear", "", false);
        }
      }
    } catch (e) {
      print('Error fetching swap usage: $e');
    }
  }

  Future<void> _playSwapHighPing() async {
    await _swapPingPlayer.setSource(AssetSource('audio/ping2.m4a'));
    await _swapPingPlayer.setReleaseMode(ReleaseMode.loop);
    await _swapPingPlayer.resume();
  }

  Future<void> _stopSwapAudio() async {
    await _swapPingPlayer.stop();
    _isSwapAlerting = false;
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
    _timerForDockIconAnimation.cancel();
    _timerForStatusBarIconAnimation.cancel();
    _snoozeTimer?.cancel();
    _countdownTimer?.cancel();
    _swapCheckTimer?.cancel(); // Clean up swap timer
    _swapTestTimer?.cancel();
    _batteryStateSubscription?.cancel();
    _alertPlayer.dispose();
    _pingPlayer.dispose();
    _swapPingPlayer.dispose();
    _sweepController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _settingHighChargeLevel = prefs.getInt('high_charge') ?? 80;
    _settingLowChargeLevel = prefs.getInt('low_charge') ?? 20;
    _settingHighPingEnabled = prefs.getBool('high_ping') ?? false;
    _settingLowPingEnabled = prefs.getBool('low_ping') ?? false;
    _settingHighChargePath = prefs.getString('high_charge_path');
    _settingLowChargePath = prefs.getString('low_charge_path');
    _settingPingsEnabled = prefs.getBool('warning_pings') ?? false;
    _settingRemoveFromDock = prefs.getBool('remove_from_dock') ?? false;
    _settingBringToFrontOnAlert = prefs.getBool('bring_to_front_alert') ?? true;
    p('MainView _loadSettings', '_settingPingsEnabled', _settingPingsEnabled);
  }

  _doSettings() async {
    if (_settingRemoveFromDock) {
      hideMacOSDockIcon();
    } else {
      showMacOSDockIcon();
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('high_charge', _settingHighChargeLevel);
    await prefs.setInt('low_charge', _settingLowChargeLevel);
    await prefs.setBool('high_ping', _settingHighPingEnabled);
    await prefs.setBool('low_ping', _settingLowPingEnabled);
    await prefs.setBool('warning_pings', _settingPingsEnabled);
    await prefs.setBool('remove_from_Dock', _settingRemoveFromDock);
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
      showMacOSNotification(
          "clear", "", false); //adjust notifier to not clear swap notification
      if (ModalRoute.of(context)?.isCurrent == false) {
        Navigator.pop(context);
      }
    }
    _prevBatteryState = state;
    if (mounted) setState(() => _handleBatteryChanges());
  }

  void resetBringToFrontFlags() {
    _hasShownAlert = false;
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
          showMacOSNotification(
              "Alarmist Battery Alert",
              "Your battery is over the limit at $_batteryLevel%. Battery life at risk. ${getFormattedTime()}",
              false);
          _hasShownAlert = true;
          showCupertinoSheet(
            context: context,
            pageBuilder: (context) => Container(
              height: 300,
              color: CupertinoTheme.of(context).scaffoldBackgroundColor,
              child: BatteryAlertBottomSheet(
                batteryLevel: _batteryLevel,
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
                    _snoozeDurationSeconds = 600;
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
        showMacOSNotification(
            "Alarmist Battery Alert",
            "Battery near the limit at $_batteryLevel%.  ${getFormattedTime()}",
            false);
      } else {
        _stopAudio();
      }
    } else {
      if (_batteryLevel <= _settingLowChargeLevel) {
        _playLowChargeAudio();
        _animateIcons = true;
        if (_settingBringToFrontOnAlert && !_hasShownAlert) {
          _bringToFront();
          showMacOSNotification(
              "Alarmist Battery Alert",
              "Your battery is under the limit at $_batteryLevel%. Battery life at risk. ${getFormattedTime()}",
              false);
          _hasShownAlert = true;
          showCupertinoSheet(
            context: context,
            pageBuilder: (context) => Container(
              height: 300,
              color: CupertinoTheme.of(context).scaffoldBackgroundColor,
              child: BatteryAlertBottomSheet(
                batteryLevel: _batteryLevel,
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
                    _snoozeDurationSeconds = 600;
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
        showMacOSNotification(
            "Alarmist Battery Alert",
            "Battery near the limit at $_batteryLevel%.  ${getFormattedTime()}",
            false);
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
    if (mounted && !test) setState(() => setAlerting(true));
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
    if (mounted && !test) setState(() => setAlerting(true));
  }

  Future<void> _bringToFront() async {
    if (UniversalPlatform.isMacOS) await showMacOSPopover();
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
    if (mounted) setState(() => setAlerting(false));
  }

  setAlerting(bool value) {
    _isAlerting = value;
    if (_isAlerting)
      startPauseButtonAnimation();
    else
      stopPauseButtonAnimation();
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
    print('mainview building');
    return Theme(
      data: material.Theme.of(context).brightness == material.Brightness.dark
          ? _darkTheme()
          : _lightTheme(),
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoTheme.of(context).scaffoldBackgroundColor,
        navigationBar: CupertinoNavigationBar(
          backgroundColor: CupertinoTheme.of(context).barBackgroundColor,
          leading: Row(
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: Tooltip(
                  message: 'Quit',
                  child: Icon(
                    CupertinoIcons.power,
                    color: CupertinoColors.systemRed,
                  ),
                ),
                onPressed: () => exit(0),
              ),
              CupertinoButton(
                  padding: EdgeInsets.zero,
                  child: Tooltip(
                    message: 'Minimize to statusbar',
                    child: Icon(
                      CupertinoIcons.minus,
                      color: CupertinoColors.systemGreen,
                    ),
                  ),
                  onPressed: () => windowManager.hide()),
            ],
          ),
          middle: GestureDetector(
            onDoubleTap: () {
              if (_isSwapAlerting) {
                setState(() {
                  _swapPauseUntil = DateTime.now().add(Duration(minutes: 10));
                  _stopSwapAudio();
                });
              }
            },
            child: Text(
              'Alarmist Battery Alert',
              style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
            ),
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

                    await _doSettings();
                  },
                ),
              ),
            ),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildBatteryStatusSection(),
                const SizedBox(height: 20),
                if (!kReleaseMode)
                  _buildSwapStatusSection(), // New swap status section
                if (!kReleaseMode) const SizedBox(height: 20),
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
      padding: const EdgeInsets.symmetric(vertical: 15),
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
            '${_isConnected ? "Connected" : "Disconnected"}${_isCharging ? ", Charging" : (_isConnected ? "" : ', Discharging')}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildSwapStatusSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      width: double.infinity,
      decoration: BoxDecoration(
        color: CupertinoTheme.of(context).barBackgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            'Swap Usage',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '${_swapUsageMB.toStringAsFixed(2)} MB',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (_isSwapAlerting && _swapPauseUntil != null)
            Text(
              'Paused until ${_swapPauseUntil!.hour}:${_swapPauseUntil!.minute}',
              style: TextStyle(color: CupertinoColors.systemRed),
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
          title: 'High Charge Alert',
          value: _settingHighChargeLevel,
          pingEnabled: _settingHighPingEnabled,
          onChangedValue: (value) async {
            if (value.round() > _settingLowChargeLevel) {
              setState(() => _settingHighChargeLevel = value.round());
              await _saveSettings();
              _handleBatteryChanges();
            }
          },
          onChangedSwitch: (value) async {
            setState(() => _settingHighPingEnabled = value);
            await _saveSettings();
          },
        ),
        const SizedBox(height: 30),
        _buildThresholdControl(
          pingText: 'low pings from 5% before',
          title: 'Low Charge Alert',
          value: _settingLowChargeLevel,
          pingEnabled: _settingLowPingEnabled,
          onChangedValue: (value) async {
            if (value.round() < _settingHighChargeLevel) {
              setState(() => _settingLowChargeLevel = value.round());
              await _saveSettings();
              _handleBatteryChanges();
            }
          },
          onChangedSwitch: (value) async {
            setState(() => _settingLowPingEnabled = value);
            await _saveSettings();
          },
        ),
        if (_isSnoozed) ...[
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Snoozed ',
                style: TextStyle(
                  color: CupertinoColors.systemRed,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              SizedBox(
                width: 70,
                child: Text(
                  '${(_remainingSnoozeSeconds ~/ 60).toString().padLeft(2, '0')}:${(_remainingSnoozeSeconds % 60).toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: CupertinoColors.systemRed,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ),
            ],
          ),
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
          child: Row(
            children: [
              Text(
                '$title: ',
                style: TextStyle(
                  color: CupertinoTheme.of(context).textTheme.textStyle.color,
                ),
              ),
              SizedBox(
                width: 70,
                child: Text(
                  '$value%',
                  style: TextStyle(
                    color: CupertinoTheme.of(context).textTheme.textStyle.color,
                  ),
                ),
              ),
            ],
          ),
        ),
        Center(
          child: CupertinoSlider(
            value: value.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            onChanged: onChangedValue,
            activeColor: CupertinoTheme.of(context).primaryColor,
          ),
        ),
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
                      _isPaused ? '▶️ Resume Alerts' : '⏸️ Pause Alerts',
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
