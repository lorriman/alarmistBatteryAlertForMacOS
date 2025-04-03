import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

class ErrorLogWidget extends StatelessWidget {
  final String errorLogText;

  const ErrorLogWidget({
    super.key,
    required this.errorLogText,
  });

  @override
  Widget build(BuildContext context) {
    final TextEditingController controller =
        TextEditingController(text: errorLogText);
    final isDark = CupertinoTheme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color:
            isDark ? CupertinoColors.darkBackgroundGray : CupertinoColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Swipe-down indicator
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: isDark
                      ? CupertinoColors.systemGrey4
                      : CupertinoColors.systemGrey2,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Error Log',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color:
                        isDark ? CupertinoColors.white : CupertinoColors.black,
                    letterSpacing: -0.5,
                  ),
                ),
                CupertinoButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  color: isDark
                      ? CupertinoColors.systemGrey5
                      : CupertinoColors.systemGrey6,
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.doc_on_clipboard,
                        size: 16,
                        color: isDark
                            ? CupertinoColors.systemGrey6
                            : CupertinoColors.activeBlue,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Copy',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark
                              ? CupertinoColors.systemGrey6
                              : CupertinoColors.activeBlue,
                        ),
                      ),
                    ],
                  ),
                  onPressed: () {
                    controller.selection = TextSelection(
                      baseOffset: 0,
                      extentOffset: controller.text.length,
                    );
                    Clipboard.setData(ClipboardData(text: controller.text));
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? CupertinoColors.systemFill
                      : CupertinoColors.systemGrey5,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark
                        ? CupertinoColors.systemGrey5
                        : CupertinoColors.systemGrey4,
                    width: 1,
                  ),
                ),
                child: CupertinoTextField(
                  controller: controller,
                  maxLines: null,
                  readOnly: true,
                  style: TextStyle(
                    fontSize: 14,
                    color:
                        isDark ? CupertinoColors.white : CupertinoColors.black,
                    fontFamily: 'Courier',
                  ),
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(),
                  textAlign: TextAlign.left,
                  enableInteractiveSelection: true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
