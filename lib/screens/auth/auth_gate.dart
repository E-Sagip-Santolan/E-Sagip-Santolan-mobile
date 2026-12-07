
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/server_wakeup_banner.dart';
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
              if (authController.isWakingServer)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: ServerWakeUpBanner(
                      onContinueOffline: authController.canContinueOffline
                          ? authController.continueOffline
                          : null,
                      offlineSubtitle: authController.canContinueOffline
                          ? 'Access saved tasks & emergency info without waiting'
                          : null,
                    ),
                  ),
                )
              else ...[
                const Text(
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
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      backgroundColor: const Color(0xFFEFF6FF),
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
                  const Text(
                    'Access saved tasks & emergency info without waiting',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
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
