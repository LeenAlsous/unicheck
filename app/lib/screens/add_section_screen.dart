import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../widgets/schedule_fields.dart';

/// The admin adds a section of a course: its number, semester, instructor, days and time.
class AddSectionScreen extends StatefulWidget {
  const AddSectionScreen({super.key});

  @override
  State<AddSectionScreen> createState() => _AddSectionScreenState();
}

class _AddSectionScreenState extends State<AddSectionScreen> {
  List<Course> courses = [];
  List<Student> instructors = [];
  bool loading = true;

  int? courseId;
  int? instructorId;
  final numberController = TextEditingController(text: '1');
  final semesterController = TextEditingController(text: '2026-1');
  String days = 'sun_tue_thu';
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    loadChoices();
  }

  @override
  void dispose() {
    numberController.dispose();
    semesterController.dispose();
    super.dispose();
  }

  // The courses and instructors to choose from.
  Future<void> loadChoices() async {
    try {
      final loadedCourses = await Api.getCourses();
      final loadedInstructors = await Api.getUsers('instructor');
      if (!mounted) return;
      setState(() {
        courses = loadedCourses;
        instructors = loadedInstructors;
        loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.message;
        loading = false;
      });
    }
  }

  Future<void> save() async {
    if (courseId == null ||
        instructorId == null ||
        startTime == null ||
        endTime == null) {
      setState(
        () => error =
            'Choose the course, the instructor, and the start and end time.',
      );
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await Api.addSection(
        courseId: courseId!,
        number: numberController.text.trim(),
        semester: semesterController.text.trim(),
        instructorId: instructorId!,
        days: days,
        startTime: timeText(startTime!),
        endTime: timeText(endTime!),
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Section added.')));
    } on ApiException catch (e) {
      setState(() {
        saving = false;
        error = e.message; // e.g. "This course already has a section with this number in this semester."
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add a section')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : buildForm(),
    );
  }

  Widget buildForm() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<int>(
          initialValue: courseId,
          decoration: const InputDecoration(
            labelText: 'Course',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final course in courses)
              DropdownMenuItem(
                value: course.id,
                child: Text('${course.code} - ${course.name}'),
              ),
          ],
          onChanged: (value) => setState(() => courseId = value),
        ),
        if (courses.isEmpty) const Text('Add a course first.'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: numberController,
                decoration: const InputDecoration(
                  labelText: 'Section number',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: semesterController,
                decoration: const InputDecoration(
                  labelText: 'Semester',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: instructorId,
          decoration: const InputDecoration(
            labelText: 'Instructor',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final instructor in instructors)
              DropdownMenuItem(
                value: instructor.id,
                child: Text('${instructor.name} (${instructor.universityId})'),
              ),
          ],
          onChanged: (value) => setState(() => instructorId = value),
        ),
        if (instructors.isEmpty) const Text('Add an instructor first.'),
        const SizedBox(height: 24),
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
              : const Text('Add section'),
        ),
      ],
    );
  }
}
