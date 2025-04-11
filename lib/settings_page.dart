import 'dart:io';

import 'package:alarmist_battery_alert/method_channels.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as material;
import 'package:file_selector/file_selector.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path/path.dart' as path;

import 'app.dart';
import 'log_view.dart';

p(String label, String variable, dynamic value) {
  if (!kReleaseMode) print('$label - $variable: value:$value');
}

typedef Future<void> PlayAudio();

class SettingsPage extends StatefulWidget {
  final Function(String) onHighChargePathChanged;
  final Function(String) onLowChargePathChanged;
  final PlayAudio playDefaultHigh;
  final PlayAudio playDefaultLow;
  final Function() onSavedNewSettings;

  const SettingsPage({
    super.key,
    required this.onHighChargePathChanged,
    required this.onLowChargePathChanged,
    required this.playDefaultHigh,
    required this.playDefaultLow,
    required this.onSavedNewSettings,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const platform = MethodChannel('com.example.app/statusbar');

  static const _boxGap = 8.0;
  static const _padding = 12.0;

  String? _highChargePath;
  String? _lowChargePath;
  final AudioPlayer _highChargePlayer = AudioPlayer();
  final AudioPlayer _lowChargePlayer = AudioPlayer();
  bool _isHighChargePlaying = false;
  bool _isLowChargePlaying = false;
  bool _bringToFrontOnAlert = true;
  bool _bringToFrontOnWarning = true;
  bool _removeFromDock = true;
  bool _warningPings = false;

  PackageInfo? versionInfo = null;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _setupAudioPlayerListeners();
    platform.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onPopoverHidden':
          print('Popover hidden callback received from Swift');
          Navigator.popUntil(context, (route) => route.isFirst);
          print('Navigated back to main view from settings');
          break;
        default:
          print('Unknown method: ${call.method}');
      }
    });
    PackageInfo.fromPlatform().then((result) {
      versionInfo = result;
    });
  }

  @override
  void dispose() {
    _highChargePlayer.dispose();
    _lowChargePlayer.dispose();
    super.dispose();
    print('disposed settings_page');
  }

  void _setupAudioPlayerListeners() {
    _highChargePlayer.onPlayerComplete.listen((_) {
      setState(() {
        _isHighChargePlaying = false;
      });
    });

    _lowChargePlayer.onPlayerComplete.listen((_) {
      setState(() {
        _isLowChargePlaying = false;
      });
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted)
      setState(() {
        _highChargePath = prefs.getString('high_charge_path');
        _lowChargePath = prefs.getString('low_charge_path');
        _bringToFrontOnAlert = prefs.getBool('bring_to_front_alert') ?? true;
        _bringToFrontOnWarning =
            prefs.getBool('bring_to_front_warning') ?? true;
        _removeFromDock = prefs.getBool('remove_from_dock') ?? false;
        p('Settings _loadSettings', '_removeFromDock', _removeFromDock);
        _warningPings = prefs.getBool('warning_pings') ?? false;
      });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('bring_to_front_alert', _bringToFrontOnAlert);
    await prefs.setBool('bring_to_front_warning', _bringToFrontOnWarning);
    await prefs.setBool('remove_from_dock', _removeFromDock);
    p('Settings _saveSettings', '_removeFromDock', _removeFromDock);
    await prefs.setBool('warning_pings', _warningPings);
    widget.onSavedNewSettings();
  }

  Future<void> _selectAudioFile(
      String key, Function(String) onPathChanged) async {
    final typeGroup =
        XTypeGroup(label: 'Audio', extensions: ['mp3', 'aac', 'm4a']);
    final file = await openFile(acceptedTypeGroups: [typeGroup]);
    if (file != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, file.path);
      onPathChanged(file.path);
      if (mounted)
        setState(() {
          if (key == 'high_charge_path') {
            _highChargePath = file.path;
          } else {
            _lowChargePath = file.path;
          }
        });
    }
  }

  Future<void> _resetAudioFile(
      String key, Function(String) onPathChanged) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
    onPathChanged('');
    if (mounted)
      setState(() {
        if (key == 'high_charge_path') {
          _highChargePath = null;
          if (_isHighChargePlaying) {
            _highChargePlayer.stop();
            _isHighChargePlaying = false;
          }
        } else {
          _lowChargePath = null;
          if (_isLowChargePlaying) {
            _lowChargePlayer.stop();
            _isLowChargePlaying = false;
          }
        }
      });
  }

  Future<void> _playAudio(
      String? filePath, AudioPlayer player, bool isHighCharge) async {
    if (isHighCharge ? _isHighChargePlaying : _isLowChargePlaying) {
      await player.stop();
      if (mounted)
        setState(() {
          if (isHighCharge) {
            _isHighChargePlaying = false;
          } else {
            _isLowChargePlaying = false;
          }
        });
    } else {
      if (filePath == null) {
        if (isHighCharge)
          widget.playDefaultHigh();
        else
          widget.playDefaultLow();
      } else
        await player.play(DeviceFileSource(filePath));
      if (mounted)
        setState(() {
          if (filePath != null) {
            if (isHighCharge) {
              _isHighChargePlaying = true;
            } else {
              _isLowChargePlaying = true;
            }
          }
        });
    }
  }

  String _getFileName(String? filePath) {
    if (filePath == null) return 'default - no file selected';
    return path.basename(filePath);
  }

  void _showAboutDialog() async {
    final info = await PackageInfo.fromPlatform();
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text('Alarmist Battery Alert'),
        content: Text(
            'version ${info.version.toString()} +${info.buildNumber}\n© 2025 George Lorenz X: @GlorenzW\n99% made with Grok 3.0 beta'),
        actions: [
          CupertinoDialogAction(
            child: Text('OK'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  void _showLicensesDialog() async {
    final info = await PackageInfo.fromPlatform();
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (context) => LicensePage(
          applicationName: 'Alarmist Battery Alert',
          applicationVersion: '${info.version.toString()} +${info.buildNumber}',
          applicationLegalese: '© 2025 George Lorenz',
        ),
      ),
    );
    return;
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text('Licenses'),
        content: Text('Your license information here'),
        actions: [
          CupertinoDialogAction(
            child: Text('OK'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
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
          middle: Text(
            'Settings',
            style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(_padding),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        /*
                        _buildAudioSelector(
                          title: "High Charge Sound",
                          filePath: _highChargePath,
                          isPlaying: _isHighChargePlaying,
                          onSelect: () => _selectAudioFile(
                            'high_charge_path',
                            widget.onHighChargePathChanged,
                          ),
                          onPlayPause: () => _playAudio(
                              _highChargePath, _highChargePlayer, true),
                          onReset: () => _resetAudioFile(
                            'high_charge_path',
                            widget.onHighChargePathChanged,
                          ),
                        ),
                        const SizedBox(height: _boxGap),
                        _buildAudioSelector(
                          title: "Low Charge Sound",
                          filePath: _lowChargePath,
                          isPlaying: _isLowChargePlaying,
                          onSelect: () => _selectAudioFile(
                            'low_charge_path',
                            widget.onLowChargePathChanged,
                          ),
                          onPlayPause: () => _playAudio(
                              _lowChargePath, _lowChargePlayer, false),
                          onReset: () => _resetAudioFile(
                            'low_charge_path',
                            widget.onLowChargePathChanged,
                          ),
                        ),
                        const SizedBox(height: _boxGap),
                        */
                        Container(
                          decoration: BoxDecoration(
                            color:
                                CupertinoTheme.of(context).barBackgroundColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.all(_padding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Bring to front',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  CupertinoSwitch(
                                    value: _bringToFrontOnAlert,
                                    onChanged: (value) async {
                                      setState(() {
                                        _bringToFrontOnAlert = value;
                                        if (!_bringToFrontOnAlert) {
                                          p(
                                              'CupSwitch _brinttoFrontOnAlert',
                                              '_removeFromDock',
                                              _removeFromDock);
                                          _removeFromDock = false;
                                        }
                                      });
                                      await _saveSettings();
                                      p('CupSwitch _brinttoFrontOnAlert',
                                          '_removeFromDock', _removeFromDock);
                                    },
                                    activeTrackColor:
                                        CupertinoTheme.of(context).primaryColor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: _boxGap),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Warning pings',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  CupertinoSwitch(
                                    value: _warningPings,
                                    onChanged: (val) async {
                                      setState(() {
                                        _warningPings = val;
                                      });
                                      await _saveSettings();
                                    },
                                    activeTrackColor:
                                        CupertinoTheme.of(context).primaryColor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: _boxGap),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Remove from Dock',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  CupertinoSwitch(
                                    value: _removeFromDock,
                                    onChanged: (value) async {
                                      var p = print;
                                      final str = 'CupertinoSwitch - setting';
                                      p('$str _removeFromDock: value:$value');
                                      setState(() {
                                        _removeFromDock = value;
                                        if (_removeFromDock) {
                                          _bringToFrontOnAlert = true;
                                          p('$str _removeFromDock: _bringToFrontOnAlert:$_bringToFrontOnAlert');
                                        }
                                        p('$str _removeFromDock: _removeFromDock:$_removeFromDock');
                                      });
                                      await _saveSettings();
                                    },
                                    activeTrackColor:
                                        CupertinoTheme.of(context).primaryColor,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: _boxGap),
                      ],
                    ),
                  ),
                ),
                Column(
                  children: [
                    GestureDetector(
                      onDoubleTap: () async {
                        String contents = '';
                        try {
                          final String filePath = await getLogFilePath() ?? '';
                          if (filePath == '') {
                            contents = 'could not get log file path';
                          } else {
                            final file = File(filePath);
                            contents = await file.readAsString();
                          }
                        } catch (e) {
                          print('Error reading file: $e');
                        }

                        showCupertinoSheet(
                          context: context,
                          pageBuilder: (context) =>
                              ErrorLogWidget(errorLogText: contents),
                        );
                      },
                      child: Text(
                        'Version ${versionInfo?.version.toString() ?? ''} +${versionInfo?.buildNumber ?? ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: CupertinoTheme.of(context).brightness ==
                                  Brightness.dark
                              ? CupertinoColors.systemGrey2
                              : CupertinoColors.systemGrey,
                          fontWeight: FontWeight.w400,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: _showAboutDialog,
                          child: Text(
                            'About',
                            style: TextStyle(
                              fontSize: 14,
                              color: CupertinoTheme.of(context).primaryColor,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                              decorationColor:
                                  CupertinoTheme.of(context).primaryColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        GestureDetector(
                          onTap: _showLicensesDialog,
                          child: Text(
                            'Licenses',
                            style: TextStyle(
                              fontSize: 14,
                              color: CupertinoTheme.of(context).primaryColor,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                              decorationColor:
                                  CupertinoTheme.of(context).primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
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
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: CupertinoColors.black,
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w500,
          color: CupertinoColors.black,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: CupertinoColors.systemGrey,
        ),
      ),
    );
  }

  material.ThemeData _darkTheme() {
    return material.ThemeData(
      brightness: material.Brightness.dark,
      primaryColor: CupertinoColors.activeBlue,
      scaffoldBackgroundColor: CupertinoColors.darkBackgroundGray,
      textTheme: const material.TextTheme(
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: CupertinoColors.white,
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w500,
          color: CupertinoColors.white,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: CupertinoColors.systemGrey2,
        ),
      ),
    );
  }

  Widget _buildAudioSelector({
    required String title,
    required String? filePath,
    required bool isPlaying,
    required VoidCallback onSelect,
    required VoidCallback onPlayPause,
    required VoidCallback onReset,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoTheme.of(context).barBackgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(_padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color:
                        CupertinoTheme.of(context).brightness == Brightness.dark
                            ? CupertinoColors.systemGrey5
                            : CupertinoColors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: CupertinoTheme.of(context).brightness ==
                              Brightness.dark
                          ? CupertinoColors.systemGrey4
                          : CupertinoColors.systemGrey4,
                    ),
                  ),
                  child: Text(
                    _getFileName(filePath),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CupertinoButton(
                padding: EdgeInsets.zero,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: CupertinoTheme.of(context).primaryColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    isPlaying
                        ? CupertinoIcons.stop_fill
                        : CupertinoIcons.play_fill,
                    color: CupertinoColors.white,
                    size: 20,
                  ),
                ),
                onPressed: onPlayPause,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CupertinoButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: CupertinoTheme.of(context)
                      .primaryColor
                      .withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                  child: Text(
                    "Select Audio File",
                    style: TextStyle(
                      color: CupertinoColors.white,
                    ),
                  ),
                  onPressed: onSelect,
                ),
              ),
              const SizedBox(width: 8),
              CupertinoButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: CupertinoTheme.of(context)
                    .primaryColor
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
                child: Text(
                  "Reset",
                  style: TextStyle(
                    color: filePath == null
                        ? CupertinoColors.systemGrey
                        : CupertinoTheme.of(context).textTheme.textStyle.color,
                  ),
                ),
                onPressed: filePath == null ? null : onReset,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
