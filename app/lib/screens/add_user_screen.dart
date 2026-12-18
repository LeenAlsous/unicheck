import 'package:flutter/material.dart';

import '../apis/admin_api.dart';
import '../services/api_service.dart';

/// The admin adds a student or an instructor ([role] is "student" or "instructor").
class AddUserScreen extends StatefulWidget {
  final String role;

  const AddUserScreen({super.key, required this.role});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final idController = TextEditingController();
  final nameController = TextEditingController();
  bool saving = false;
  String? error;

  @override
  void dispose() {
    idController.dispose();
    nameController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (idController.text.trim().isEmpty ||
        nameController.text.trim().isEmpty) {
      setState(() => error = 'Enter the university ID and the name.');
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await AdminApi.addUser(
        idController.text.trim(),
        nameController.text.trim(),
        widget.role,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${nameController.text.trim()} added. Their first password is their university ID.',
          ),
        ),
      );
    } on ApiException catch (e) {
      setState(() {
        saving = false;
        error = e.message; // e.g. "Someone already has this university ID."
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStudent = widget.role == 'student';

    return Scaffold(
      appBar: AppBar(
        title: Text(isStudent ? 'Add a student' : 'Add an instructor'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: idController,
            decoration: InputDecoration(
              labelText: 'University ID',
              hintText: isStudent ? 'e.g. S0013' : 'e.g. I1003',
              border: const OutlineInputBorder(),
            ),
            autocorrect: false,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Full name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Their first password is their university ID. They choose a new one when they first log in.',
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
