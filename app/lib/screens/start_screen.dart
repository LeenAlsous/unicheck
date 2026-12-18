import 'package:flutter/material.dart';

import '../apis/auth_api.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import 'admin_home_screen.dart';
import 'change_password_screen.dart';
import 'instructor_home_screen.dart';
import 'login_screen.dart';
import 'student_home_screen.dart';

/// Opens the right home screen for the user's role.
/// New accounts must choose their own password first.
void openHomeScreen(BuildContext context, User user) {
  Widget home;
  if (user.mustChangePassword) {
    home = ChangePasswordScreen(user: user, mustChange: true);
  } else if (user.role == 'admin') {
    home = AdminHomeScreen(user: user);
  } else if (user.isStudent) {
    home = StudentHomeScreen(user: user);
  } else {
    home = InstructorHomeScreen(user: user);
  }

  Navigator.pushReplacement(
    context,
    MaterialPageRoute(builder: (context) => home),
  );
}

/// The first screen: checks if the user is already logged in.
class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  String? error;

  @override
  void initState() {
    super.initState();
    checkLogin();
  }

  Future<void> checkLogin() async {
    setState(() => error = null);

    try {
      final user = await AuthApi.loadSavedLogin();
      if (!mounted) return;

      if (user != null) {
        openHomeScreen(context, user);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    } on ApiException catch (e) {
      setState(() => error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (error == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 16),
              Text(error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: checkLogin,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
