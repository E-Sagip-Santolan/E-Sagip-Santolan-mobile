import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../../theme/app_colors.dart';

class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key});

  static const _backdropColor = Color(0xFF151C28);
  static const _handleColor = Color(0xFFCBD5E1);
  static const _amberBg = Color(0xFFFEF3C7);
  static const _amberBorder = Color(0xFFFDE68A);
  static const _amberIcon = Color(0xFFD97706);
  static const _infoBg = Color(0xFFEFF6FF);
  static const _infoBorder = Color(0xFFBFDBFE);
  static const _infoIconBg = Color(0xFFDBEAFE);
  static const _infoIconColor = Color(0xFF2563EB);
  static const _infoTitleColor = Color(0xFF475569);

  Future<void> _refreshStatus(BuildContext context) async {
    final controller = context.read<AuthController>();
    await controller.loadUser();

    if (!context.mounted) return;

    if (controller.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.error!)),
      );
      return;
    }

    if (controller.accountStatus == 'pending') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your application is still pending approval.'),
        ),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    await context.read<AuthController>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    return Scaffold(
      backgroundColor: _backdropColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Top drag handle pill
                          Container(
                            width: 42,
                            height: 4,
                            decoration: BoxDecoration(
                              color: _handleColor,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Status icon badge
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: _amberBg,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _amberBorder),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.access_time_rounded,
                                size: 29,
                                color: _amberIcon,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Eyebrow
                          const Text(
                            'ACCOUNT STATUS',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              height: 1.55,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Title
                          const Text(
                            'Pending approval',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 21,
                              fontWeight: FontWeight.w400,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 7),

                          // Subtitle
                          const Text(
                            'An administrator is reviewing your registration.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 17),

                          // Info card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: _infoBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _infoBorder),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _infoIconBg,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.verified_user_outlined,
                                      size: 18,
                                      color: _infoIconColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'What happens next',
                                        style: TextStyle(
                                          color: _infoTitleColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          height: 1.4,
                                        ),
                                      ),
                                      SizedBox(height: 3),
                                      Text(
                                        "You'll be notified once you're approved.",
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w400,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Refresh Status button
                          Container(
                            width: double.infinity,
                            height: 45,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryBlue
                                      .withValues(alpha: 0.45),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryBlue,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: authController.loading
                                  ? null
                                  : () => _refreshStatus(context),
                              child: authController.loading
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Refresh Status',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),

                          if (authController.isWakingServer)
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: Text(
                                'Waking the server, this can take up to a minute.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 11,
                                ),
                              ),
                            ),

                          const SizedBox(height: 8),

                          // Back to Login action
                          TextButton(
                            onPressed: authController.loading
                                ? null
                                : () => _logout(context),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.secondaryText,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Back to Login',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Top-right close icon (logs out to Login)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: IconButton(
                        tooltip: 'Back to Login',
                        onPressed: authController.loading
                            ? null
                            : () => _logout(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 22,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
