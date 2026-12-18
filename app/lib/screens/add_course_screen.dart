import 'package:flutter/material.dart';

import '../apis/admin_api.dart';
import '../services/api_service.dart';

/// The admin adds a course, e.g. CS330 Database Systems.
class AddCourseScreen extends StatefulWidget {
  const AddCourseScreen({super.key});

  @override
  State<AddCourseScreen> createState() => _AddCourseScreenState();
}

class _AddCourseScreenState extends State<AddCourseScreen> {
  final codeController = TextEditingController();
  final nameController = TextEditingController();
  final absencesController = TextEditingController(text: '6');
  bool saving = false;
  String? error;

  @override
  void dispose() {
    codeController.dispose();
    nameController.dispose();
    absencesController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final maxAbsences = int.tryParse(absencesController.text.trim());
    if (codeController.text.trim().isEmpty ||
        nameController.text.trim().isEmpty ||
        maxAbsences == null) {
      setState(
        () => error =
            'Enter the code, the name and the number of absences allowed.',
      );
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await AdminApi.addCourse(
        codeController.text.trim(),
        nameController.text.trim(),
        maxAbsences,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Course added.')));
    } on ApiException catch (e) {
      setState(() {
        saving = false;
        error = e.message; // e.g. "A course with this code already exists."
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add a course')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: codeController,
            decoration: const InputDecoration(
              labelText: 'Course code',
              hintText: 'e.g. CS330',
              border: OutlineInputBorder(),
            ),
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Course name',
              hintText: 'e.g. Database Systems',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: absencesController,
            decoration: const InputDecoration(
              labelText: 'Absences allowed',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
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
                : const Text('Add'),
          ),
        ],
      ),
    );
  }
}
