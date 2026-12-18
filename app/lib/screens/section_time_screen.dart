import 'package:flutter/material.dart';

import '../apis/sections_api.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../widgets/schedule_fields.dart';

/// The instructor sets when their section meets: its days and its start and end time.
class SectionTimeScreen extends StatefulWidget {
  final Section section;

  const SectionTimeScreen({super.key, required this.section});

  @override
  State<SectionTimeScreen> createState() => _SectionTimeScreenState();
}

class _SectionTimeScreenState extends State<SectionTimeScreen> {
  late String days = widget.section.days ?? 'sun_tue_thu';
  late TimeOfDay? startTime = parseTime(widget.section.startTime);
  late TimeOfDay? endTime = parseTime(widget.section.endTime);
  bool saving = false;
  String? error;

  Future<void> save() async {
    if (startTime == null || endTime == null) {
      setState(() => error = 'Choose the start and end time.');
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await SectionsApi.setSectionSchedule(
        widget.section.id,
        days,
        timeText(startTime!),
        timeText(endTime!),
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Section time saved.')));
    } on ApiException catch (e) {
      setState(() {
        saving = false;
        error = e.message; // e.g. "The end time field must be a date after start time."
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.section.courseCode} time')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ScheduleFields(
            days: days,
            startTime: startTime,
            endTime: endTime,
            onDaysChanged: (value) => setState(() => days = value),
            onStartChanged: (value) => setState(() => startTime = value),
            onEndChanged: (value) => setState(() => endTime = value),
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: saving ? null : save,
            child: saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
