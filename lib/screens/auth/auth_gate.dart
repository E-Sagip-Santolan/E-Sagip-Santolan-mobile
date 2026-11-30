
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../../theme/app_colors.dart';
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
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  'assets/images/e-sagip_logo.png',
                  width: 68,
                  height: 68,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: const Color(0xFF003B36),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.volunteer_activism,
                      size: 34,
                      color: AppColors.accentOrange,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Loading E-Sagip...',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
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
