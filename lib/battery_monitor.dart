import 'dart:async';
import 'package:flutter/services.dart';
//import 'package:battery_plus/battery_plus.dart';

class BatteryMonitor {
  static const MethodChannel _channel = MethodChannel('battery_monitor');
  static const EventChannel _eventChannel =
      EventChannel('battery_monitor/events');

  static StreamSubscription? _batterySubscription;
  static final StreamController<BatteryInfo> _batteryController =
      StreamController<BatteryInfo>.broadcast();

  /// Stream of battery updates
  static Stream<BatteryInfo> get batteryStream => _batteryController.stream;

  /// Get current battery info once
  static Future<BatteryInfo> getBatteryInfo() async {
    final Map<dynamic, dynamic>? result =
        await _channel.invokeMethod('getBatteryInfo');
    return BatteryInfo.fromMap(result?.cast<String, dynamic>() ?? {});
  }

  /// Start monitoring battery changes
  static void startMonitoring() {
    _batterySubscription?.cancel();
    _batterySubscription =
        _eventChannel.receiveBroadcastStream().listen((event) {
      if (event is Map) {
        _batteryController
            .add(BatteryInfo.fromMap(event.cast<String, dynamic>()));
      }
    });
  }

  /// Stop monitoring battery changes
  static void stopMonitoring() {
    _batterySubscription?.cancel();
    _batterySubscription = null;
  }
}

class BatteryInfo {
  final int level; // Percentage (0-100)
  final bool isCharging;
  final bool isConnected; // Power adapter connected

  BatteryInfo({
    required this.level,
    required this.isCharging,
    required this.isConnected,
  });

  factory BatteryInfo.fromMap(Map<String, dynamic> map) {
    return BatteryInfo(
      level: map['level'] ?? 0,
      isCharging: map['isCharging'] ?? false,
      isConnected: map['isConnected'] ?? false,
    );
  }

  @override
  String toString() =>
      'BatteryInfo(level: $level%, charging: $isCharging, connected: $isConnected)';
}
