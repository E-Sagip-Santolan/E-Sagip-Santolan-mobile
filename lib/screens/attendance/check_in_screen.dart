import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../data/repositories.dart';
import '../../theme/app_colors.dart';

class CheckInScreen extends StatefulWidget {
  final int operationId;
  final String? operationTitle;
  final String? location;
  final bool asDialog;

  const CheckInScreen({
    super.key,
    required this.operationId,
    this.operationTitle,
    this.location,
    this.asDialog = false,
  });

  /// Presents the Attendance Check-In modal with the same frosted-blur overlay
  /// as Personal Information (`EditProfileScreen.showModal`).
  static Future<bool?> showModal(
    BuildContext context, {
    required int operationId,
    String? operationTitle,
    String? location,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close attendance check-in',
      barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.36),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return CheckInScreen(
          operationId: operationId,
          operationTitle: operationTitle,
          location: location,
          asDialog: true,
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 6 * animation.value,
            sigmaY: 6 * animation.value,
          ),
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static Color get _badgeBlue => AppColors.softBlueBg;
  static Color get _infoBg => AppColors.softBlueBg;
  static Color get _infoBorder => AppColors.softBlueBorder;
  static Color get _darkHeading => AppColors.darkHeading;
  static const _mutedIcon = Color(0xFF94A3B8);

  final _codeController = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  bool get _canSubmit => _codeController.text.trim().length == 6;

  Future<void> _submit() async {
    HapticFeedback.lightImpact();
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(() => _errorMessage = 'Please enter the 6-digit attendance code.');
      return;
    }

    setState(() => _errorMessage = null);

    final controller = context.read<AttendanceController>();
    final success = await controller.checkIn(
      widget.operationId,
      code,
      operationTitle: widget.operationTitle,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _errorMessage = controller.error ?? 'Unable to check in. Please try again.';
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          controller.lastActionQueuedOffline
              ? 'Check-in saved offline — it will sync automatically when you reconnect.'
              : 'Checked in! Tap Check out when you leave early or finish, then watch your task banner for BDRRMC confirmation.',
        ),
      ),
    );
    Navigator.pop(context, true);
  }

  Widget _buildExistingStatusBanner(Map<String, dynamic> record) {
    final status = record['status']?.toString() ?? 'pending';
    final hasCheckout = record['checkout_at'] != null;
    final isPendingSync = record['pending_sync'] == true;
    final rawHours = record['hours'];
    final hours = rawHours is num
        ? rawHours.toDouble()
        : double.tryParse(rawHours?.toString() ?? '') ?? 0.0;

    late final Color bg;
    late final Color border;
    late final Color fg;
    late final IconData icon;
    late final String title;
    late final String body;

    if (status == 'confirmed') {
      bg = AppColors.softGreenBg;
      border = AppColors.softGreenBorder;
      fg = AppColors.softGreenText;
      icon = Icons.verified_rounded;
      title = "Cleared & Confirmed by BDRRMC — you're all set!";
      body = hours > 0
          ? 'Your ${hours.toStringAsFixed(2)} duty hours have been approved by Barangay Santolan BDRRMC.'
          : 'Your duty hours have been approved by Barangay Santolan BDRRMC.';
    } else if (status == 'rejected') {
      bg = AppColors.softRedBg;
      border = AppColors.softRedBorder;
      fg = AppColors.softRedText;
      icon = Icons.error_outline_rounded;
      title = 'Attendance not confirmed';
      body = 'Please check with your BDRRMC coordinator about your duty record.';
    } else if (isPendingSync) {
      bg = AppColors.softAmberBg;
      border = AppColors.softAmberBorder;
      fg = AppColors.softAmberText;
      icon = Icons.cloud_upload_outlined;
      title = hasCheckout
          ? 'Check-out saved offline — waiting to sync'
          : 'Check-in saved offline — waiting to sync';
      body = 'Your attendance timestamp is saved on this device and will upload once online.';
    } else if (hasCheckout) {
      bg = AppColors.softAmberBg;
      border = AppColors.softAmberBorder;
      fg = AppColors.softAmberText;
      icon = Icons.hourglass_top_rounded;
      title = 'Checked out — waiting for BDRRMC confirmation';
      body =
          'Your check-out has been logged. Check your active task banner after refreshing to see when an admin clears your hours.';
    } else {
      bg = _infoBg;
      border = _infoBorder;
      fg = AppColors.softBlueFg;
      icon = Icons.verified_user_outlined;
      title = 'You are already checked in';
      body =
          'Return to My Tasks and tap Check out when you leave early or complete your shift.';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.85),
                    fontSize: 11,
                    height: 1.38,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AttendanceController>();
    final isSubmitting = controller.isSubmitting;
    final existingRecord = controller.recordForOperation(widget.operationId);
    final maxModalHeight = MediaQuery.of(context).size.height * 0.85;

    final modalCard = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 440,
        maxHeight: maxModalHeight,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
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
                color: const Color(0xFF0F172A).withValues(alpha: 0.16),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Key icon badge
                          Center(
                            child: Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: _badgeBlue,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.vpn_key_outlined,
                                size: 28,
                                color: _primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Eyebrow
                          const Text(
                            'ATTENDANCE VERIFICATION',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _primaryBlue,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Heading
                          Text(
                            'Check in for duty',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _darkHeading,
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),

                          Text(
                            widget.operationTitle != null &&
                                    widget.operationTitle!.isNotEmpty
                                ? 'Ask your coordinator at ${widget.operationTitle} for today\'s 6-digit code.'
                                : 'Ask your operation coordinator for today\'s attendance code.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11.5,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 16),

                          if (existingRecord != null) ...[
                            _buildExistingStatusBanner(existingRecord),
                            const SizedBox(height: 14),
                          ],

                          // Coordinator-issued code info card
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: _infoBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _infoBorder),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _badgeBlue,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.vpn_key_outlined,
                                    size: 18,
                                    color: _primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Coordinator-issued code',
                                        style: TextStyle(
                                          color: AppColors.primaryText,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Need to leave early? Tap Check out on My Tasks and watch the status banner for BDRRMC confirmation.',
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 10.5,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Code label
                          const Text(
                            'ATTENDANCE CODE',
                            style: TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // 6-digit code input
                          TextField(
                            controller: _codeController,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            style: TextStyle(
                              color: _darkHeading,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 6,
                            ),
                            onChanged: (_) {
                              setState(() {
                                if (_errorMessage != null) _errorMessage = null;
                              });
                            },
                            onSubmitted: (_) {
                              if (_canSubmit && !isSubmitting) _submit();
                            },
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: 'ENTER 6-DIGIT CODE',
                              hintStyle: const TextStyle(
                                color: _mutedIcon,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.6,
                              ),
                              filled: true,
                              fillColor: AppColors.surface,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: _errorMessage != null
                                      ? AppColors.error
                                      : AppColors.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: _errorMessage != null
                                      ? AppColors.error
                                      : _primaryBlue,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          Text(
                            useMockAttendance
                                ? 'Demo code: 123456'
                                : 'Enter the 6-digit code given by your coordinator.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _mutedIcon,
                              fontSize: 11,
                            ),
                          ),

                          if (_errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softRedBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.softRedBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 18,
                                    color: Color(0xFFDC2626),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: TextStyle(
                                        color: AppColors.softRedText,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 18),

                          // Confirm check-in button
                          Container(
                            height: 46,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: (_canSubmit && !isSubmitting)
                                  ? [
                                      BoxShadow(
                                        color:
                                            _buttonBlue.withValues(alpha: 0.4),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: _buttonBlue,
                                disabledBackgroundColor:
                                    const Color(0xFFCBD5E1),
                                foregroundColor: Colors.white,
                                disabledForegroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: (_canSubmit && !isSubmitting)
                                  ? _submit
                                  : null,
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Confirm check-in',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Top-right close button (44x44 minimum touch target)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.elevatedSurface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              tooltip: 'Close',
                              onPressed: isSubmitting
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

    if (widget.asDialog) {
      return AnimatedPadding(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: MediaQuery.viewInsetsOf(context),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: modalCard,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: const Color(0xFF0F172A).withValues(alpha: 0.18),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: modalCard,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
