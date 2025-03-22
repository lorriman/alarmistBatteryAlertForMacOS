import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class BatteryAlertBottomSheet extends StatefulWidget {
  final VoidCallback onPause;
  final VoidCallback onSnooze;

  const BatteryAlertBottomSheet({
    super.key,
    required this.onPause,
    required this.onSnooze,
  });

  @override
  _BatteryAlertBottomSheetState createState() =>
      _BatteryAlertBottomSheetState();
}

class _BatteryAlertBottomSheetState extends State<BatteryAlertBottomSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _colorController;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _colorController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    )..repeat(reverse: true);
    _colorAnimation = ColorTween(
      begin: Colors.red,
      end: Colors.white,
    ).animate(_colorController);
  }

  @override
  void dispose() {
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 100,
          height: 5,
          margin: EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[400],
            borderRadius: BorderRadius.circular(2.5),
          ),
        ),
        Container(
          //constraints: BoxConstraints(minHeight: double.minPositive),
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: BoxDecoration(
            color: CupertinoTheme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Drag bar

              // Picture placeholder
              Container(
                width: double.infinity,
                height: 100,
                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    'Picture Placeholder',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              ),

              // Snooze button
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: AnimatedBuilder(
                  animation: _colorAnimation,
                  builder: (context, child) {
                    return ElevatedButton(
                      onPressed: widget.onSnooze,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _colorAnimation.value,
                        minimumSize: Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Snooze',
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Spacer to push Pause button to bottom
              //Spacer(),

              // Pause Alerts button
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: TextButton(
                  onPressed: widget.onPause,
                  style: TextButton.styleFrom(
                    minimumSize: Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Pause Alerts',
                    style: TextStyle(
                      color: CupertinoTheme.of(context).primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
