import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

/// Lets the user turn the iPhone-style wheels to a time. Returns null when the
/// sheet is closed without "Done".
Future<TimeOfDay?> pickTime(BuildContext context, {required TimeOfDay initialTime}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: context.colors.card,
    isScrollControlled: true, // a phone on its side needs the full height
    // Otherwise a drag that starts just off a wheel would close the sheet.
    enableDrag: false,
    builder: (_) => _TimeSheet(initialTime: initialTime),
  );
}

class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late TimeOfDay _time = widget.initialTime;

  @override
  Widget build(BuildContext context) {
    final initial = widget.initialTime;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(foregroundColor: context.colors.textSecondary),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, _time),
                  style: TextButton.styleFrom(foregroundColor: context.colors.primary),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 216,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: Theme.of(context).brightness,
                primaryColor: context.colors.primary,
                textTheme: CupertinoTextThemeData(
                  dateTimePickerTextStyle: TextStyle(
                    fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                    fontSize: 22,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                // 24 hours or AM/PM, whatever the phone is set to.
                use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
                // Only the time counts. A fixed day has no daylight saving gap.
                initialDateTime: DateTime(2026, 1, 1, initial.hour, initial.minute),
                onDateTimeChanged: (d) => _time = TimeOfDay.fromDateTime(d),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
