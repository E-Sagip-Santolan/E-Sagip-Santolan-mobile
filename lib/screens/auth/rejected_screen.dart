import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../../theme/app_colors.dart';
import 'register_screen.dart';

class RejectedScreen extends StatelessWidget {
  final String? reason;
  final List<String> reasons;

  const RejectedScreen({
    super.key,
    this.reason,
    this.reasons = const [],
  });

  static Color get _redBadgeBg => AppColors.softRedBg;
  static Color get _redBorder => AppColors.softRedBorder;
  static Color get _redCardBg => AppColors.softRedBg;
  static const _redIcon = Color(0xFFDC2626);
  static Color get _redTitle => AppColors.softRedText;
  static Color get _redBody => AppColors.primaryText;

  Future<void> _logout(BuildContext context) async {
    HapticFeedback.lightImpact();
    await context.read<AuthController>().logout();
  }

  void _openEditAndResubmit(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegisterScreen(isResubmit: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final trimmedReason = reason?.trim() ?? '';
    final effectiveReasons =
        reasons.isNotEmpty ? reasons : authController.rejectionReasons;
    final hasBullets = effectiveReasons.isNotEmpty;
    final hasNote = trimmedReason.isNotEmpty &&
        (!hasBullets ||
            (effectiveReasons.length == 1 &&
                effectiveReasons.first != trimmedReason) ||
            effectiveReasons.length > 1 &&
                !effectiveReasons.every((r) => trimmedReason.contains(r)));
    final hasAnyFeedback = hasBullets || trimmedReason.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Clean uniform translucent gray modal overlay
          Positioned.fill(
            child: Container(
              color: const Color(0xFF0F172A).withValues(alpha: 0.14),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Status icon badge
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: _redBadgeBg,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: _redBorder),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.cancel_outlined,
                                size: 29,
                                color: _redIcon,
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
                          Text(
                            'Registration not approved',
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
                          Text(
                            hasAnyFeedback
                                ? "Your registration didn't meet our verification requirements.\nPlease review what to fix below and resubmit."
                                : "Your registration didn't meet our verification requirements.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              height: 1.45,
                            ),
                          ),

                          if (hasAnyFeedback) ...[
                            const SizedBox(height: 17),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: _redCardBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: _redBorder),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: _redBadgeBg,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.error_outline_rounded,
                                        size: 18,
                                        color: _redIcon,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          hasBullets &&
                                                  effectiveReasons.length > 1
                                              ? 'Reasons to fix'
                                              : 'Reason to fix',
                                          style: TextStyle(
                                            color: _redTitle,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            height: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        if (hasBullets)
                                          ...effectiveReasons.map(
                                            (bullet) => Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 4,
                                              ),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      top: 5,
                                                      right: 7,
                                                    ),
                                                    child: Container(
                                                      width: 5,
                                                      height: 5,
                                                      decoration:
                                                          const BoxDecoration(
                                                        color: _redIcon,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Text(
                                                      bullet,
                                                      style: TextStyle(
                                                        color: _redBody,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        height: 1.4,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        if (!hasBullets &&
                                            trimmedReason.isNotEmpty)
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 5,
                                                  right: 7,
                                                ),
                                                child: Container(
                                                  width: 5,
                                                  height: 5,
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: _redIcon,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  trimmedReason,
                                                  style: TextStyle(
                                                    color: _redBody,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w500,
                                                    height: 1.4,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                        else if (hasNote) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            trimmedReason,
                                            style: TextStyle(
                                              color: AppColors.secondaryText,
                                              fontSize: 10.5,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 26),

                          // Edit & Resubmit button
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
                                  : () => _openEditAndResubmit(context),
                              child: const Text(
                                'Edit & Resubmit',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Sign Out button
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: const Color(0xFFF8FAFC),
                                foregroundColor: AppColors.primaryText,
                                side: BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: authController.loading
                                  ? null
                                  : () => _logout(context),
                              child: authController.loading
                                  ? SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primaryText,
                                      ),
                                    )
                                  : const Text(
                                      'Sign Out',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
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
                        tooltip: 'Sign Out',
                        onPressed: authController.loading
                            ? null
                            : () => _logout(context),
                        icon: Icon(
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
        ],
      ),
    );
  }
}
