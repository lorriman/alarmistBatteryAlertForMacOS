import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class BatteryAlertBottomSheet extends StatefulWidget {
  final VoidCallback onPause;
  final VoidCallback onSnooze;
  final int batteryLevel;

  const BatteryAlertBottomSheet({
    super.key,
    required this.batteryLevel,
    required this.onPause,
    required this.onSnooze,
  });

  @override
  _BatteryAlertBottomSheetState createState() =>
      _BatteryAlertBottomSheetState();
}

class _BatteryAlertBottomSheetState extends State<BatteryAlertBottomSheet>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late AnimationController _colorController;
  late Animation<Color?> _backgroundAnimation;
  late Animation<Color?> _iconAnimation;

  @override
  void initState() {
    super.initState();
    // Scale animation for entry
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..forward();
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    // Color animation for battery icon
    _colorController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    )..repeat(reverse: true);
    _backgroundAnimation = ColorTween(
      begin: const Color(0xFFFF6B6B),
      end: Colors.white,
    ).animate(CurvedAnimation(
      parent: _colorController,
      curve: Curves.easeInOut,
    ));
    _iconAnimation = ColorTween(
      begin: Colors.white,
      end: const Color(0xFFFF6B6B),
    ).animate(CurvedAnimation(
      parent: _colorController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Detect system theme (light or dark)
    final Brightness platformBrightness =
        MediaQuery.of(context).platformBrightness;
    final bool isDarkMode = platformBrightness == Brightness.dark;

    // Define colors based on theme
    final Color backgroundStartColor = isDarkMode
        ? CupertinoColors.darkBackgroundGray
        : const Color(0xFFF8F9FA);
    final Color backgroundEndColor =
        isDarkMode ? CupertinoColors.black : const Color(0xFFE9ECEF);
    final Color textColor = isDarkMode ? CupertinoColors.white : Colors.black87;
    final Color subTextColor =
        isDarkMode ? CupertinoColors.systemGrey : Colors.grey[600]!;
    final Color snoozeButtonColor =
        isDarkMode ? CupertinoColors.activeBlue : const Color(0xFF4dabf7);
    final Color pauseButtonTextColor =
        isDarkMode ? CupertinoColors.systemGrey2 : Colors.grey[800]!;
    final Color pauseButtonBorderColor =
        isDarkMode ? CupertinoColors.systemGrey4 : Colors.grey[400]!;
    final Color dragHandleColor =
        isDarkMode ? CupertinoColors.systemGrey4 : Colors.grey[400]!;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.45,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              backgroundStartColor,
              backgroundEndColor,
            ],
          ),
        ),
        child: Column(
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 16),
              decoration: BoxDecoration(
                color: dragHandleColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Animated Icon and Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _colorController,
                    builder: (context, child) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _backgroundAnimation.value,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.battery_alert,
                          size: 40,
                          color: _iconAnimation.value,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Battery Alert',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'battery emergency ${widget.batteryLevel}%!', //todo: this needs ot update
                    style: TextStyle(
                      fontSize: 16,
                      color: subTextColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Snooze Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ElevatedButton(
                onPressed: widget.onSnooze,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: snoozeButtonColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  shadowColor: Colors.black26,
                ),
                child: const Text(
                  'Snooze for 10 min',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Pause Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextButton(
                onPressed: widget.onPause,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: pauseButtonBorderColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Pause Alerts',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: pauseButtonTextColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
