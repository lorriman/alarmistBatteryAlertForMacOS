import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SettingsSwitchLine extends StatelessWidget {
  final String title;
  final String? tooltipMessage;
  final double? iconSize;
  final bool value;
  final Function(bool) onValueChanged;

  const SettingsSwitchLine({
    Key? key,
    required this.title,
    this.tooltipMessage,
    this.iconSize,
    required this.value,
    required this.onValueChanged,
  }) : super(key: key);

  Widget build(BuildContext context) {
    final cupertinoTheme = CupertinoTheme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: cupertinoTheme.textTheme.navTitleTextStyle,
          /*textStyle.copyWith(
            fontSize: 16, // Customize as needed to match titleMedium
            fontWeight: FontWeight.w500,
          ),*/
        ),
        if (tooltipMessage != null && iconSize != null)
          Padding(
            padding: const EdgeInsets.all(2.0),
            child: HelpIconWithTooltip(
              message: tooltipMessage!,
              size: iconSize!,
            ),
          ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              CupertinoSwitch(
                value: value,
                onChanged: (value) async {
                  await onValueChanged(value);
                },
                activeTrackColor: CupertinoTheme.of(context).primaryColor,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HelpIconWithTooltip extends StatelessWidget {
  const HelpIconWithTooltip({super.key, required this.message, this.size = 30});

  final String message;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      child: Icon(
        Icons.help_outline,
        color: Colors.blue[300], // Lighter blue color
        size: size,
      ),
    );
  }
}
