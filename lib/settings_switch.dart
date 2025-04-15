import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SettingsSwitchLine extends StatefulWidget {
  final String title;
  final String? tooltipMessage;
  final double? iconSize;
  final bool initialValue;
  final Function(bool) onValueChanged;
  final Future<void> Function() saveSettings;

  const SettingsSwitchLine({
    Key? key,
    required this.title,
    this.tooltipMessage,
    this.iconSize,
    required this.initialValue,
    required this.onValueChanged,
    required this.saveSettings,
  }) : super(key: key);

  @override
  _SettingsSwitchLineState createState() => _SettingsSwitchLineState();
}

class _SettingsSwitchLineState extends State<SettingsSwitchLine> {
  late bool _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    final cupertinoTheme = CupertinoTheme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          widget.title,
          style: cupertinoTheme.textTheme.navTitleTextStyle,
          /*textStyle.copyWith(
            fontSize: 16, // Customize as needed to match titleMedium
            fontWeight: FontWeight.w500,
          ),*/
        ),
        if (widget.tooltipMessage != null && widget.iconSize != null)
          Padding(
            padding: const EdgeInsets.all(2.0),
            child: HelpIconWithTooltip(
              message: widget.tooltipMessage!,
              size: widget.iconSize!,
            ),
          ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              CupertinoSwitch(
                value: _value,
                onChanged: (value) async {
                  setState(() {
                    _value = value;
                    widget.onValueChanged(value);
                  });
                  await widget.saveSettings();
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
