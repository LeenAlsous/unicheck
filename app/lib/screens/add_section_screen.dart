import 'package:flutter/material.dart';

import '../apis/admin_api.dart';
import '../services/api_service.dart';
import '../services/location.dart';
import '../models/models.dart';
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
  final buildingController = TextEditingController();
  final roomController = TextEditingController();
  final latitudeController = TextEditingController();
  final longitudeController = TextEditingController();
  bool locating = false;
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
    buildingController.dispose();
    roomController.dispose();
    latitudeController.dispose();
    longitudeController.dispose();
    super.dispose();
  }

  // The courses and instructors to choose from.
  Future<void> loadChoices() async {
    try {
      final loadedCourses = await AdminApi.getCourses();
      final loadedInstructors = await AdminApi.getUsers('instructor');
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

  // Fills in the GPS point with where the admin is standing now.
  Future<void> useMyLocation() async {
    setState(() {
      locating = true;
      error = null;
    });

    final problem = await LocationHelper.askPermission();
    final position = problem == null
        ? await LocationHelper.getPreciseLocation()
        : null;
    if (!mounted) return;

    setState(() {
      locating = false;
      if (position == null) {
        error = problem ?? "Couldn't get your location. Type the GPS point instead, or leave it empty.";
      } else {
        latitudeController.text = position.latitude.toStringAsFixed(6);
        longitudeController.text = position.longitude.toStringAsFixed(6);
      }
    });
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
    if (buildingController.text.trim().isEmpty ||
        roomController.text.trim().isEmpty) {
      setState(() => error = 'Enter the building and the room number.');
      return;
    }

    // The GPS point is optional, but if one number is filled in, both must be.
    final latitude = double.tryParse(latitudeController.text.trim());
    final longitude = double.tryParse(longitudeController.text.trim());
    final typedSomething =
        latitudeController.text.trim().isNotEmpty ||
        longitudeController.text.trim().isNotEmpty;
    if (typedSomething && (latitude == null || longitude == null)) {
      setState(
        () => error =
            'Enter both the latitude and the longitude, or leave both empty.',
      );
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await AdminApi.addSection(
        courseId: courseId!,
        number: numberController.text.trim(),
        semester: semesterController.text.trim(),
        instructorId: instructorId!,
        days: days,
        startTime: timeText(startTime!),
        endTime: timeText(endTime!),
        building: buildingController.text.trim(),
        roomNumber: roomController.text.trim(),
        latitude: latitude,
        longitude: longitude,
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
        // Type to search, e.g. "cs330" or "database".
        DropdownMenu<int>(
          label: const Text('Course'),
          hintText: 'Type a code or name',
          expandedInsets: EdgeInsets.zero, // full width
          enableFilter: true,
          requestFocusOnTap: true,
          menuHeight: 300,
          leadingIcon: const Icon(Icons.search),
          dropdownMenuEntries: [
            for (final course in courses)
              DropdownMenuEntry(
                value: course.id,
                label: '${course.code} - ${course.name}',
              ),
          ],
          onSelected: (value) => setState(() => courseId = value),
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
        // Type to search, e.g. "sara" or "I1001".
        DropdownMenu<int>(
          label: const Text('Instructor'),
          hintText: 'Type a name or university ID',
          expandedInsets: EdgeInsets.zero,
          enableFilter: true,
          requestFocusOnTap: true,
          menuHeight: 300,
          leadingIcon: const Icon(Icons.search),
          dropdownMenuEntries: [
            for (final instructor in instructors)
              DropdownMenuEntry(
                value: instructor.id,
                label: '${instructor.name} (${instructor.universityId})',
              ),
          ],
          onSelected: (value) => setState(() => instructorId = value),
        ),
        if (instructors.isEmpty) const Text('Add an instructor first.'),
        const SizedBox(height: 24),
        Text('Where it meets', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: buildingController,
                decoration: const InputDecoration(
                  labelText: 'Building',
                  hintText: 'e.g. IT Building',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: roomController,
                decoration: const InputDecoration(
                  labelText: 'Room',
                  hintText: 'e.g. 204',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: latitudeController,
                decoration: const InputDecoration(
                  labelText: 'Latitude',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: longitudeController,
                decoration: const InputDecoration(
                  labelText: 'Longitude',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: locating ? null : useMyLocation,
          icon: const Icon(Icons.my_location),
          label: Text(
            locating ? 'Finding your location...' : 'Use my current location',
          ),
        ),
        const Text(
          'The GPS point is optional (you can copy it from Google Maps). The instructor can '
          'set it from inside the room later: Options, then Section location.',
        ),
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
