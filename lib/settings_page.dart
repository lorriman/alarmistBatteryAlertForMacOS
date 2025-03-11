import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:io';
import 'package:path/path.dart' as path;

typedef Future<void> PlayAudio();

class SettingsPage extends StatefulWidget {
  final Function(String) onHighChargePathChanged;
  final Function(String) onLowChargePathChanged;
  final PlayAudio playDefaultHigh;
  final PlayAudio playDefaultLow;

  const SettingsPage({
    super.key,
    required this.onHighChargePathChanged,
    required this.onLowChargePathChanged,
    required this.playDefaultHigh,
    required this.playDefaultLow,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String? highChargePath;
  String? lowChargePath;
  final AudioPlayer highChargePlayer = AudioPlayer();
  final AudioPlayer lowChargePlayer = AudioPlayer();
  bool isHighChargePlaying = false;
  bool isLowChargePlaying = false;

  @override
  void initState() {
    super.initState();
    _loadSavedPaths();
    _setupAudioPlayerListeners();
  }

  @override
  void dispose() {
    highChargePlayer.dispose();
    lowChargePlayer.dispose();
    super.dispose();
  }

  void _setupAudioPlayerListeners() {
    highChargePlayer.onPlayerComplete.listen((_) {
      setState(() {
        isHighChargePlaying = false;
      });
    });

    lowChargePlayer.onPlayerComplete.listen((_) {
      setState(() {
        isLowChargePlaying = false;
      });
    });
  }

  Future<void> _loadSavedPaths() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      highChargePath = prefs.getString('high_charge_path');
      lowChargePath = prefs.getString('low_charge_path');
    });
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
      setState(() {
        if (key == 'high_charge_path') {
          highChargePath = file.path;
        } else {
          lowChargePath = file.path;
        }
      });
    }
  }

  Future<void> _resetAudioFile(
      String key, Function(String) onPathChanged) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
    onPathChanged('');
    setState(() {
      if (key == 'high_charge_path') {
        highChargePath = null;
        if (isHighChargePlaying) {
          highChargePlayer.stop();
          isHighChargePlaying = false;
        }
      } else {
        lowChargePath = null;
        if (isLowChargePlaying) {
          lowChargePlayer.stop();
          isLowChargePlaying = false;
        }
      }
    });
  }

  Future<void> _playAudio(
      String? filePath, AudioPlayer player, bool isHighCharge) async {
    if (isHighCharge ? isHighChargePlaying : isLowChargePlaying) {
      await player.stop();
      setState(() {
        if (isHighCharge) {
          isHighChargePlaying = false;
        } else {
          isLowChargePlaying = false;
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
      setState(() {
        if (filePath != null) {
          if (isHighCharge) {
            isHighChargePlaying = true;
          } else {
            isLowChargePlaying = true;
          }
        }
      });
    }
  }

  String _getFileName(String? filePath) {
    if (filePath == null) return 'default - no file selected';
    return path.basename(filePath);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Settings'),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildHeader("Settings"),
              const SizedBox(height: 24),
              _buildAudioSelector(
                title: "High Charge Sound",
                filePath: highChargePath,
                isPlaying: isHighChargePlaying,
                onSelect: () => _selectAudioFile(
                  'high_charge_path',
                  widget.onHighChargePathChanged,
                ),
                onPlayPause: () => _playAudio(
                  highChargePath,
                  highChargePlayer,
                  true,
                ),
                onReset: () => _resetAudioFile(
                  'high_charge_path',
                  widget.onHighChargePathChanged,
                ),
              ),
              const SizedBox(height: 16),
              _buildAudioSelector(
                title: "Low Charge Sound",
                filePath: lowChargePath,
                isPlaying: isLowChargePlaying,
                onSelect: () => _selectAudioFile(
                  'low_charge_path',
                  widget.onLowChargePathChanged,
                ),
                onPlayPause: () => _playAudio(
                  lowChargePath,
                  lowChargePlayer,
                  false,
                ),
                onReset: () => _resetAudioFile(
                  'low_charge_path',
                  widget.onLowChargePathChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: CupertinoColors.activeBlue,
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
        color: CupertinoColors.systemGrey6,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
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
                    color: CupertinoColors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: CupertinoColors.systemGrey4,
                    ),
                  ),
                  child: Text(
                    _getFileName(filePath),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: CupertinoColors.systemGrey,
                    ),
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
                    color: CupertinoColors.activeBlue,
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
                onPressed: onPlayPause, //filePath == null ? null : onPlayPause,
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
                  color: CupertinoColors.activeBlue.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                  child: const Text("Select Audio File"),
                  onPressed: onSelect,
                ),
              ),
              const SizedBox(width: 8),
              CupertinoButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: CupertinoColors.systemBlue.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
                child: const Text(
                  "Reset",
                  style: TextStyle(color: CupertinoColors.label),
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

/* import 'package:flutter/cupertino.dart';
import 'package:file_selector/file_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

class SettingsPage extends StatelessWidget {
  final Function(String) onHighChargePathChanged;
  final Function(String) onLowChargePathChanged;

  const SettingsPage({
    super.key,
    required this.onHighChargePathChanged,
    required this.onLowChargePathChanged,
  });

  Future<void> _selectAudioFile(
      String key, Function(String) onPathChanged) async {
    final typeGroup = XTypeGroup(label: 'Audio', extensions: ['mp3', 'aac']);
    final file = await openFile(acceptedTypeGroups: [typeGroup]);
    if (file != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, file.path);
      onPathChanged(file.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Settings'),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              CupertinoButton(
                child: const Text('Select High Charge Audio'),
                onPressed: () => _selectAudioFile(
                    'high_charge_path', onHighChargePathChanged),
              ),
              CupertinoButton(
                child: const Text('Select Low Charge Audio'),
                onPressed: () =>
                    _selectAudioFile('low_charge_path', onLowChargePathChanged),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
*/
