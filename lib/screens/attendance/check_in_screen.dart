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

  const CheckInScreen({
    super.key,
    required this.operationId,
    this.operationTitle,
    this.location,
  });

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  static const _backdropColor = Color(0xFF151C28);
  static const _handleColor = Color(0xFFCBD5E1);
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static const _badgeBlue = Color(0xFFDBEAFE);
  static const _infoBg = Color(0xFFEFF6FF);
  static const _infoBorder = Color(0xFFBFDBFE);
  static const _darkHeading = Color(0xFF0F172A);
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
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(() => _errorMessage = 'Please enter the 6-digit attendance code.');
      return;
    }

    setState(() => _errorMessage = null);

    final controller = context.read<AttendanceController>();
    final success = await controller.checkIn(widget.operationId, code);

    if (!mounted) return;

    if (!success) {
      setState(() {
        _errorMessage = controller.error ?? 'Unable to check in. Please try again.';
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Checked in successfully. Waiting for admin confirmation.'),
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AttendanceController>();
    final isSubmitting = controller.isSubmitting;

    return Scaffold(
      backgroundColor: _backdropColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.24),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top drag handle pill
                          Center(
                            child: Container(
                              width: 42,
                              height: 4,
                              decoration: BoxDecoration(
                                color: _handleColor,
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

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
                          const Text(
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
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11.5,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 16),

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
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Coordinator-issued code',
                                        style: TextStyle(
                                          color: Color(0xFF334155),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Codes are unique to each operation and attendance period.',
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 10,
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
                            style: const TextStyle(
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
                                borderSide: const BorderSide(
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
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFFECACA),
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
                                      style: const TextStyle(
                                        color: Color(0xFF991B1B),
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

                    // Top-right close button
                    Positioned(
                      top: 12,
                      right: 12,
                      child: IconButton(
                        tooltip: 'Close',
                        onPressed:
                            isSubmitting ? null : () => Navigator.pop(context),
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
