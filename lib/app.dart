import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
//import 'package:battery_monitor/battery_monitor.dart'; // Assumes battery_monitor.dart is in lib/
import 'settings_page.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:package_info_plus/package_info_plus.dart';

class BatteryMonitorApp extends StatefulWidget {
  const BatteryMonitorApp({super.key});

  @override
  State<BatteryMonitorApp> createState() => _BatteryMonitorAppState();
}

class _BatteryMonitorAppState extends State<BatteryMonitorApp>
    with TrayListener {
  final AudioPlayer _alertPlayer = AudioPlayer();
  final AudioPlayer _pingPlayer = AudioPlayer();

  // State variables
  int _batteryLevel = 0;
  bool _isCharging = false;
  bool _isConnected = false;
  int _highChargeLevel = 80;
  int _lowChargeLevel = 25;
  bool _highPingEnabled = true;
  bool _lowPingEnabled = true;
  bool _isPaused = false;
  String? _highChargePath;
  String? _lowChargePath;
  int? _prevBatteryLevel;
  //StreamSubscription<BatteryInfo>? _batterySubscription;
  final Battery _battery = Battery();
  BatteryState? _batteryState;
  StreamSubscription<BatteryState>? _batteryStateSubscription;

  @override
  void initState() {
    super.initState();
    TrayManager.instance.addListener(this);
    _loadSettings();
    _startBatteryMonitoring();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _highChargeLevel = prefs.getInt('high_charge') ?? 80;
      _lowChargeLevel = prefs.getInt('low_charge') ?? 30;
      _highPingEnabled = prefs.getBool('high_ping') ?? true;
      _lowPingEnabled = prefs.getBool('low_ping') ?? true;
      _highChargePath = prefs.getString('high_charge_path');
      _lowChargePath = prefs.getString('low_charge_path');
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('high_charge', _highChargeLevel);
    await prefs.setInt('low_charge', _lowChargeLevel);
    await prefs.setBool('high_ping', _highPingEnabled);
    await prefs.setBool('low_ping', _lowPingEnabled);
  }

  void _startBatteryMonitoring() {
    _battery.batteryState.then(_updateBatteryState);
    _batteryStateSubscription =
        _battery.onBatteryStateChanged.listen(_updateBatteryState);
  }

  void _updateBatteryState(BatteryState state) async {
//    if (_batteryState == state) return;
    _batteryState = state;
    _isConnected = {BatteryState.charging, BatteryState.connectedNotCharging}
        .contains(state);
    _isCharging = state == BatteryState.charging;
    _batteryLevel = await _battery.batteryLevel;
    setState(() {
      _handleBatteryChanges();
    });
  }

  void _handleBatteryChanges() {
    if (_isPaused) {
      _stopAudio();
      return;
    }

    int delta =
        _prevBatteryLevel != null ? _batteryLevel - _prevBatteryLevel! : 0;
    _prevBatteryLevel = _batteryLevel;

    if (_isConnected) {
      // High charge logic (when charger is connected)
      if (_batteryLevel >= _highChargeLevel) {
        _playHighChargeAudio();
      } else if (_highPingEnabled &&
          _batteryLevel >= _highChargeLevel - 5 &&
          _batteryLevel < _highChargeLevel &&
          delta > 0) {
        _playHighPing();
      } else {
        _stopAudio(); // Stops low charge audio when charger is plugged in
      }
    } else {
      // Low charge logic (when charger is disconnected)
      if (_batteryLevel <= _lowChargeLevel) {
        _playLowChargeAudio();
      } else if (_lowPingEnabled &&
          _batteryLevel <= _lowChargeLevel + 5 &&
          _batteryLevel > _lowChargeLevel &&
          delta < 0) {
        _playLowPing();
      } else {
        _stopAudio(); // Stops high charge audio when charger is unplugged
      }
    }
  }

  Future<void> _playHighChargeAudio({bool loop = true}) async {
    await _pingPlayer.stop();
    await _alertPlayer.setSource((_highChargePath ?? '') != ''
        ? DeviceFileSource(_highChargePath!)
        : AssetSource('audio/high_charge.m4a'));
    if (loop)
      await _alertPlayer.setReleaseMode(ReleaseMode.loop);
    else
      await _alertPlayer.setReleaseMode(ReleaseMode.stop);
    await _alertPlayer.resume();
  }

  Future<void> _playLowChargeAudio({bool loop = true}) async {
    await _pingPlayer.stop();
    await _alertPlayer.setSource((_lowChargePath ?? '') != ''
        ? DeviceFileSource(_lowChargePath!)
        : AssetSource('audio/low_charge.m4a'));
    if (loop)
      await _alertPlayer.setReleaseMode(ReleaseMode.loop);
    else
      await _alertPlayer.setReleaseMode(ReleaseMode.stop);
    await _alertPlayer.resume();
  }

  Future<void> _playHighPing() async {
    await _pingPlayer.setSource(AssetSource('audio/ping.m4a'));
    await _pingPlayer.resume();
  }

  Future<void> _playLowPing() async {
    await _pingPlayer.setSource(AssetSource('audio/low_ping.m4a'));
    await _pingPlayer.resume();
  }

  Future<void> _stopAudio() async {
    await _alertPlayer.stop();
    await _pingPlayer.stop();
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
  void dispose() {
    TrayManager.instance.removeListener(this);
    if (_batteryStateSubscription != null) {
      _batteryStateSubscription!.cancel();
    }
    _alertPlayer.dispose();
    _pingPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(
            CupertinoIcons.power,
            color: CupertinoColors.systemRed,
          ),
          onPressed: () {
            exit(0); //windowManager.close();
          },
        ),
        middle: const Text('Alarmist Battery Alert'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.settings),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => SettingsPage(
                onHighChargePathChanged: (path) =>
                    setState(() => _highChargePath = path),
                onLowChargePathChanged: (path) =>
                    setState(() => _lowChargePath = path),
                playDefaultHigh: () => _playHighChargeAudio(loop: false),
                playDefaultLow: () => _playLowChargeAudio(loop: false),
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
              // Battery status section
              _buildBatteryStatusSection(),

              const SizedBox(height: 40),

              // Charge threshold controls
              _buildChargeThresholdControls(),

              const Spacer(),

              // Action buttons
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

// Battery status display
  Widget _buildBatteryStatusSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      width: double.infinity,
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '$_batteryLevel%',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_isConnected ? "Connected" : "Disconnected"}, ${_isCharging ? "Charging" : "Discharging"}',
            style: const TextStyle(color: CupertinoColors.systemGrey),
          ),
        ],
      ),
    );
  }

// Charge threshold controls section
  Widget _buildChargeThresholdControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // High charge threshold
        _buildThresholdControl(
          pingText: 'ping 5% before',
          title: 'High Charge Threshold',
          value: _highChargeLevel,
          pingEnabled: _highPingEnabled,
          onChangedValue: (value) {
            if (value.round() > _lowChargeLevel) {
              setState(() {
                _highChargeLevel = value.round();
                _saveSettings();
              });
            }
          },
          onChangedSwitch: (value) {
            setState(() {
              _highPingEnabled = value;
              _saveSettings();
            });
          },
        ),

        const SizedBox(height: 30),

        // Low charge threshold
        _buildThresholdControl(
          pingText: 'boing 5% before',
          title: 'Low Charge Threshold',
          value: _lowChargeLevel,
          pingEnabled: _lowPingEnabled,
          onChangedValue: (value) {
            if (value.round() < _highChargeLevel) {
              setState(() {
                _lowChargeLevel = value.round();
                _saveSettings();
              });
            }
          },
          onChangedSwitch: (value) {
            setState(() {
              _lowPingEnabled = value;
              _saveSettings();
            });
          },
        ),
      ],
    );
  }

// Individual threshold control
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
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        CupertinoSlider(
          value: value.toDouble(),
          min: 0,
          max: 100,
          divisions: 100,
          onChanged: onChangedValue,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(pingText),
              CupertinoSwitch(
                value: pingEnabled,
                onChanged: onChangedSwitch,
              ),
            ],
          ),
        ),
      ],
    );
  }

// Action buttons section
  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: CupertinoButton.filled(
            child: Text(_isPaused ? 'Resume Alerts' : 'Pause Alerts'),
            onPressed: () {
              setState(() {
                _isPaused = !_isPaused;
                if (_isPaused) _stopAudio();
              });
            },
          ),
        ),
        const SizedBox(height: 16),
        /* SizedBox(
          width: double.infinity,
          child: CupertinoButton.filled(
            child: const Text('Start on Login'),
            onPressed: () async {
              PackageInfo packageInfo = await PackageInfo.fromPlatform();
              launchAtStartup.setup(
                appName: packageInfo.appName,
                appPath: Platform.resolvedExecutable,
              );
              await launchAtStartup.enable();
              setState(() {});
            },
          ),
        ),*/
        const SizedBox(height: 16),
      ],
    );
  }

  /*
  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Battery Monitor'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          child: const Icon(CupertinoIcons.settings),
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute(
                builder: (_) => SettingsPage(
                      onHighChargePathChanged: (path) =>
                          setState(() => _highChargePath = path),
                      onLowChargePathChanged: (path) =>
                          setState(() => _lowChargePath = path),
                    )),
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CupertinoButton(
                  child: Text('press me'),
                  onPressed: () {
                    _stopAudio();
                    //_playHighChargeAudio();
                  }),
              Text('Battery: $_batteryLevel% '
                  '(${_isConnected ? "Connected" : "Disconnected"}, '
                  '${_isCharging ? "Charging" : "Discharging"})'),
              const SizedBox(height: 20),
              // High Charge Slider
              Text('High Charge: $_highChargeLevel%'),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CupertinoSlider(
                    value: _highChargeLevel.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 100,
                    onChanged: (value) {
                      setState(() {
                        if (value.round() > _lowChargeLevel)
                          _highChargeLevel = value.round();
                        _saveSettings();
                      });
                    },
                  ),
                  Row(
                    children: [
                      const Text('Ping Before'),
                      //const Spacer(),
                      CupertinoSwitch(
                        value: _highPingEnabled,
                        onChanged: (value) {
                          setState(() {
                            _highPingEnabled = value;
                            _saveSettings();
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 20),
              // Low Charge Slider
              Text('Low Charge: $_lowChargeLevel%'),
              CupertinoSlider(
                value: _lowChargeLevel.toDouble(),
                min: 0,
                max: 100,
                divisions: 100,
                onChanged: (value) {
                  setState(() {
                    if (value.round() < _highChargeLevel)
                      _lowChargeLevel = value.round();
                    _saveSettings();
                  });
                },
              ),
              Row(
                children: [
                  const Text('Ping Before'),
                  const Spacer(),
                  CupertinoSwitch(
                    value: _lowPingEnabled,
                    onChanged: (value) {
                      setState(() {
                        _lowPingEnabled = value;
                        _saveSettings();
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 40),
              // Pause Button
              CupertinoButton.filled(
                child: Text(_isPaused ? 'Resume Alerts' : 'Pause Alerts'),
                onPressed: () {
                  setState(() {
                    _isPaused = !_isPaused;
                    if (_isPaused) _stopAudio();
                  });
                },
              ),
              CupertinoButton.filled(
                child: Text(_isPaused ? 'On Login' : 'not at login'),
                onPressed: () async {
                  PackageInfo packageInfo = await PackageInfo.fromPlatform();
                  launchAtStartup.setup(
                    appName: packageInfo.appName,
                    appPath: Platform.resolvedExecutable,
                  );
                  await launchAtStartup.enable();
                  setState(() {});
                },
              ),
            ],
          ),
        ),
      ),
    );
  } */
}
