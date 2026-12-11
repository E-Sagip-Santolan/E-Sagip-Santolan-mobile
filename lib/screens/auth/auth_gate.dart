
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/app_version.dart';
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
        body: SafeArea(
          child: Stack(
            children: [
              Center(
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
              const SizedBox(height: 18),
              const SizedBox(
                width: 140,
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(99)),
                  child: LinearProgressIndicator(
                    minHeight: 3.5,
                    backgroundColor: Color(0xFFE2E8F0),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primaryBlue,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Loading E-Sagip...',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (authController.canContinueOffline) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                    onPressed: authController.continueOffline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryBlue,
                      side: BorderSide(color: AppColors.softBlueBorder),
                      backgroundColor: AppColors.softBlueBg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.cloud_off_rounded, size: 17),
                    label: const Text(
                      'Continue Offline',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Access saved tasks & emergency info without waiting',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
            ],
          ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 20,
                child: Text(
                  kAppVersionLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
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
          reasons: authController.rejectionReasons,
        );
      case 'approved':
        return const HomeShell();
      default:
        return const LoginScreen();
    }
  }
}
