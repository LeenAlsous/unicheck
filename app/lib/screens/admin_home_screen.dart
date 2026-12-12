import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import 'add_course_screen.dart';
import 'add_section_screen.dart';
import 'add_user_screen.dart';
import 'change_password_screen.dart';
import 'instructor_home_screen.dart';
import 'login_screen.dart';

/// The system admin's home: add students, instructors, courses and sections,
/// and see every section.
class AdminHomeScreen extends StatelessWidget {
  final User user;

  const AdminHomeScreen({super.key, required this.user});

  void open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  Future<void> logout(BuildContext context) async {
    await Api.logout();
    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        actions: [
          IconButton(
            onPressed: () => open(context, ChangePasswordScreen(user: user)),
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Change password',
          ),
          IconButton(
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Hi, ${user.name}'),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_add_alt),
              title: const Text('Add a student'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, const AddUserScreen(role: 'student')),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.school_outlined),
              title: const Text('Add an instructor'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  open(context, const AddUserScreen(role: 'instructor')),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('Add a course'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, const AddCourseScreen()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.event_note_outlined),
              title: const Text('Add a section'),
              subtitle: const Text('Course, instructor, days and time'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, const AddSectionScreen()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.list_alt),
              title: const Text('All sections'),
              subtitle: const Text(
                'Students, excuses, location and time of each section',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, InstructorHomeScreen(user: user)),
            ),
          ),
        ],
      ),
    );
  }
}
