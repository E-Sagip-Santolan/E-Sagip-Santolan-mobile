import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../data/auth_controller.dart';
import '../../data/community_controller.dart';
import '../../data/guide_controller.dart';
import '../../data/operations_controller.dart';
import '../../theme/app_colors.dart';

class LogoutAllDevicesScreen extends StatefulWidget {
  const LogoutAllDevicesScreen({super.key});

  @override
  State<LogoutAllDevicesScreen> createState() => _LogoutAllDevicesScreenState();
}

class _LogoutAllDevicesScreenState extends State<LogoutAllDevicesScreen> {
  static const _darkHeading = Color(0xFF0F172A);
  static const _dangerRed = Color(0xFFDC2626);

  bool _submitting = false;
  String? _errorMessage;

  void _resetIfPresent<T>(BuildContext context, void Function(T) reset) {
    try {
      reset(Provider.of<T>(context, listen: false));
    } on ProviderNotFoundException {
      // Optional in isolated widget tests.
    }
  }

  Future<void> _logoutAll() async {
    HapticFeedback.lightImpact();
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final auth = context.read<AuthController>();
    final response = await auth.logoutAllDevices();
    if (!mounted) return;

    setState(() => _submitting = false);

    if (response == null && auth.error != null) {
      setState(() => _errorMessage = auth.error);
      return;
    }

    _resetIfPresent<OperationsController>(context, (c) => c.reset());
    _resetIfPresent<AttendanceController>(context, (c) => c.reset());
    _resetIfPresent<CommunityController>(context, (c) => c.reset());
    _resetIfPresent<GuideController>(context, (c) => c.reset());

    final msg = response?['message']?.toString().trim();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          (msg != null && msg.isNotEmpty)
              ? msg
              : 'Logged out from all devices.',
        ),
      ),
    );
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Log out all devices',
          style: TextStyle(
            color: _darkHeading,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: const Icon(
                          Icons.devices_other_rounded,
                          size: 28,
                          color: _dangerRed,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'SESSION SECURITY',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _dangerRed,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Sign out everywhere?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _darkHeading,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'This immediately revokes all active E-Sagip sessions on every phone or device where your volunteer account is logged in — including this device.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: Color(0xFFB45309),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Use this if you lost a phone, used a shared device, or want to make sure only you can access your volunteer account.',
                              style: TextStyle(
                                color: Color(0xFF92400E),
                                fontSize: 11.5,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFF991B1B),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _dangerRed,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _submitting ? null : _logoutAll,
                        icon: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.logout_rounded, size: 18),
                        label: const Text(
                          'Log out all devices',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.secondaryText,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed:
                            _submitting ? null : () => Navigator.pop(context),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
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
