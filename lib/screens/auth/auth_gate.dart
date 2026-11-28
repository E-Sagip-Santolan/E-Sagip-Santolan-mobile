
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../home_shell.dart';
import 'login_screen.dart';
import 'pending_screen.dart';
import 'rejected_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    if (!authController.initialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final user = authController.user;

    if (user == null) return const LoginScreen();

    switch (authController.accountStatus) {
      case 'pending':
        return const PendingScreen();
      case 'rejected':
        return RejectedScreen(
          reason: user['rejection_reason']?.toString(),
        );
      case 'approved':
        return const HomeShell();
      default:
        return const LoginScreen();
    }
  }
}
