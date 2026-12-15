import 'package:flutter/material.dart';

/// Asks for a day and then a time, never later than now nor earlier than
/// [first]. Null when cancelled.
Future<DateTime?> pickMoment(
  BuildContext context, {
  DateTime? initial,
  DateTime? first,
}) async {
  final now = DateTime.now();
  final start = (initial ?? now).toLocal();
  final earliest = (first ?? DateTime(now.year - 10)).toLocal();
  final day = await showDatePicker(
    context: context,
    initialDate: start.isAfter(now) ? now : start,
    firstDate: DateTime(earliest.year, earliest.month, earliest.day),
    lastDate: now,
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(start),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  if (time == null) return null;
  final picked = DateTime(day.year, day.month, day.day, time.hour, time.minute);
  if (first != null && picked.isBefore(earliest)) return earliest;
  return picked.isAfter(DateTime.now()) ? DateTime.now() : picked;
}
