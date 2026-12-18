import 'package:flutter/material.dart';

import '../models/models.dart';

/// Picks a section's days (Sun/Tue/Thu or Mon/Wed) and its start and end time.
class ScheduleFields extends StatelessWidget {
  final String days; // "sun_tue_thu" or "mon_wed"
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;
  final ValueChanged<String> onDaysChanged;
  final ValueChanged<TimeOfDay> onStartChanged;
  final ValueChanged<TimeOfDay> onEndChanged;

  const ScheduleFields({
    super.key,
    required this.days,
    required this.startTime,
    required this.endTime,
    required this.onDaysChanged,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Days'),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(
              value: 'sun_tue_thu',
              label: Text(daysLabel('sun_tue_thu')),
            ),
            ButtonSegment(value: 'mon_wed', label: Text(daysLabel('mon_wed'))),
          ],
          selected: {days},
          onSelectionChanged: (selected) => onDaysChanged(selected.first),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => pickTime(context, startTime, onStartChanged),
                icon: const Icon(Icons.schedule),
                label: Text(
                  'Starts ${startTime == null ? '--:--' : timeText(startTime!)}',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => pickTime(context, endTime, onEndChanged),
                icon: const Icon(Icons.schedule),
                label: Text(
                  'Ends ${endTime == null ? '--:--' : timeText(endTime!)}',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> pickTime(
    BuildContext context,
    TimeOfDay? current,
    ValueChanged<TimeOfDay> onPicked,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: current ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) onPicked(picked);
  }
}

/// TimeOfDay -> "HH:MM", the format the server uses.
String timeText(TimeOfDay time) {
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

/// "HH:MM" -> TimeOfDay, or null.
TimeOfDay? parseTime(String? text) {
  if (text == null || !text.contains(':')) return null;
  final parts = text.split(':');
  return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
}
