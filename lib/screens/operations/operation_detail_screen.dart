import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../data/operations_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/skeleton_loader.dart';
import '../attendance/check_in_screen.dart';
import 'operation_team_chat_screen.dart';
import 'safety_reminder_dialog.dart';

class OperationDetailScreen extends StatefulWidget {
  final int operationId;

  const OperationDetailScreen({
    super.key,
    required this.operationId,
  });

  @override
  State<OperationDetailScreen> createState() => _OperationDetailScreenState();
}

class _OperationDetailScreenState extends State<OperationDetailScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static const _checkOutGreen = Color(0xFF22C55E);
  static Color get _darkHeading => AppColors.darkHeading;

  bool _isSubmitting = false;

  AttendanceController? _maybeAttendance(
    BuildContext context, {
    bool listen = true,
  }) {
    try {
      return Provider.of<AttendanceController>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OperationsController>().loadDetail(widget.operationId);
      final attendance = _maybeAttendance(context, listen: false);
      if (attendance != null && attendance.records.isEmpty) {
        attendance.loadHistory();
      }
    });
  }

  bool _hasStarted(Map<String, dynamic> operation) {
    final status = operation['display_status']?.toString() ?? '';
    if (status == 'ongoing' || status == 'completed') return true;
    final startsAt = DateTime.tryParse(operation['starts_at']?.toString() ?? '');
    if (startsAt == null) return false;
    return !startsAt.toLocal().isAfter(DateTime.now());
  }

  Future<void> _openCheckIn(Map<String, dynamic> operation) async {
    HapticFeedback.lightImpact();
    await CheckInScreen.showModal(
      context,
      operationId: widget.operationId,
      operationTitle: operation['title']?.toString(),
      location: operation['location']?.toString(),
    );
  }

  Future<void> _checkOut(AttendanceController attendance) async {
    HapticFeedback.lightImpact();
    setState(() => _isSubmitting = true);
    final success = await attendance.checkOut(widget.operationId);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      await context.read<OperationsController>().loadMyTasks();
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Checked out successfully. Waiting for admin confirmation.'
              : attendance.error ?? 'Unable to check out.',
        ),
      ),
    );
  }

  Future<void> _joinOperation(
    OperationsController controller,
    Map<String, dynamic> operation,
  ) async {
    HapticFeedback.lightImpact();
    final acknowledged = await showDialog<bool>(
      context: context,
      builder: (_) => SafetyReminderDialog(
        reminder: operation['safety_reminder']?.toString() ??
            'Please follow all safety instructions during this operation.',
        version: operation['safety_reminder_version']?.toString(),
        operationTitle: operation['title']?.toString(),
        location: operation['location']?.toString(),
      ),
    );

    if (acknowledged != true || !mounted) return;

    setState(() => _isSubmitting = true);

    final success = await controller.signup(
      widget.operationId,
      safetyAcknowledged: true,
      reminderVersion: operation['safety_reminder_version']?.toString(),
    );

    if (!mounted) return;

    final errorMessage = controller.error;
    final statusCode = controller.lastStatusCode;

    // Refresh details automatically if the operation became full, updated reminder, or changed state
    if (!success && (statusCode == 409 || statusCode == 422)) {
      await controller.loadDetail(widget.operationId);
      if (!mounted) return;
    }

    setState(() => _isSubmitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'You have joined this operation!'
              : errorMessage ?? 'Unable to join operation.',
        ),
      ),
    );
  }

  Future<void> _cancelOperation(
    OperationsController controller,
  ) async {
    HapticFeedback.lightImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.softRedBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.event_busy_outlined,
                  color: Color(0xFFDC2626),
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Cancel Signup',
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to cancel your signup for this operation? Your slot will be freed for another volunteer.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text(
                    'Cancel Signup',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.elevatedSurface,
                    foregroundColor: const Color(0xFF475569),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text(
                    'Keep Signup',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);

    final success = await controller.cancel(widget.operationId);

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Your signup has been cancelled.'
              : controller.error ?? 'Unable to cancel signup.',
        ),
      ),
    );
  }

  String _formatDateTime(String? value) {
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return 'Not specified';

    final localDate = date.toLocal();

    return '${MaterialLocalizations.of(context).formatMediumDate(localDate)} '
        'at ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(localDate))}';
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Operations › Operation Details',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Operation Details',
              style: TextStyle(
                color: _darkHeading,
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: Consumer<OperationsController>(
        builder: (context, controller, child) {
          final operation = controller.selectedOperation;

          if (controller.isLoading &&
              (operation == null || operation['id'] != widget.operationId)) {
            return const OperationDetailSkeleton();
          }

          if (controller.error != null && operation == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(controller.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          controller.loadDetail(widget.operationId),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (operation == null || operation['id'] != widget.operationId) {
            return const Center(child: Text('Operation not found.'));
          }

          final skills = operation['skills'] as List<dynamic>? ?? [];
          final isSignedUp = operation['is_signed_up'] == true;
          final isFull = operation['is_full'] == true;
          final status = operation['display_status']?.toString() ?? 'scheduled';
          final totalSlots =
              (operation['volunteer_slots'] as num?)?.toInt() ?? 0;
          final signedUpCount =
              (operation['signed_up_count'] as num?)?.toInt() ?? 0;
          final remainingSlots =
              (operation['remaining_slots'] as num?)?.toInt() ?? 0;
          final progress = totalSlots > 0
              ? (signedUpCount / totalSlots).clamp(0.0, 1.0)
              : 0.0;
          final safetyReminder =
              operation['safety_reminder']?.toString().trim() ?? '';

          final isUnavailable =
              status == 'cancelled' || status == 'completed';
          final attendance = _maybeAttendance(context);
          final attendanceRecord =
              attendance?.recordForOperation(widget.operationId);
          final checkinAt = attendanceRecord?['checkin_at']?.toString();
          final checkoutAt = attendanceRecord?['checkout_at']?.toString();
          final canCheckIn = isSignedUp &&
              attendance != null &&
              attendanceRecord == null &&
              _hasStarted(operation) &&
              !isUnavailable;
          final canCheckOut = attendance != null &&
              checkinAt != null &&
              checkoutAt == null &&
              status != 'cancelled';

          final (badgeLabel, badgeBg, badgeFg) = switch (status) {
            'cancelled' => (
                'Cancelled',
                AppColors.softRedBg,
                const Color(0xFFDC2626),
              ),
            'completed' => (
                'Completed',
                AppColors.elevatedSurface,
                const Color(0xFF475569),
              ),
            'ongoing' => (
                'Ongoing',
                AppColors.softOrangeBg,
                const Color(0xFFC2410C),
              ),
            _ => isSignedUp
                ? (
                    'Signed Up',
                    AppColors.softBlueBg,
                    const Color(0xFF1D4ED8),
                  )
                : isFull
                    ? (
                        'Full',
                        AppColors.softRedBg,
                        const Color(0xFFDC2626),
                      )
                    : (
                        'Open for Sign-Up',
                        AppColors.softGreenBg,
                        const Color(0xFF15803D),
                      ),
          };

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
            children: [
              // Hero Overview Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          color: badgeFg,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      operation['title']?.toString() ?? '',
                      style: TextStyle(
                        color: _darkHeading,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      operation['description']?.toString() ?? '',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Schedule & Location Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SCHEDULE & VENUE',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _detailRow(
                      Icons.location_on_outlined,
                      'Location',
                      operation['location']?.toString() ?? 'Not specified',
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    _detailRow(
                      Icons.calendar_today_outlined,
                      'Starts',
                      _formatDateTime(operation['starts_at']?.toString()),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    _detailRow(
                      Icons.access_time_rounded,
                      'Ends',
                      _formatDateTime(operation['ends_at']?.toString()),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.softBlueBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.people_outline_rounded,
                            size: 19,
                            color: _primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Volunteer Slots',
                                    style: TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '$signedUpCount / $totalSlots ($remainingSlots left)',
                                    style: TextStyle(
                                      color: isFull
                                          ? AppColors.error
                                          : _darkHeading,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 6,
                                  backgroundColor: const Color(0xFFE2E8F0),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isFull ? AppColors.error : _buttonBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Recommended Skills Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RECOMMENDED SKILLS',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (skills.isEmpty)
                      Text(
                        'No specific skills recommended.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 13,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: skills.map((skill) {
                          final name = skill is Map
                              ? skill['name']?.toString() ?? ''
                              : skill.toString();
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.softBlueBg,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: AppColors.softBlueBorder,
                              ),
                            ),
                            child: Text(
                              name,
                              style: const TextStyle(
                                color: _primaryBlue,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),

              if (safetyReminder.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.softAmberBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.softAmberBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: Color(0xFFD97706),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Safety Reminder',
                              style: TextStyle(
                                color: AppColors.softAmberText,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              safetyReminder,
                              style: TextStyle(
                                color: AppColors.softAmberText,
                                fontSize: 12,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Attendance Status Card (when signed up and checked in / recorded)
              if (attendanceRecord != null) ...[
                const SizedBox(height: 14),
                Builder(
                  builder: (_) {
                    final attStatus =
                        attendanceRecord['status']?.toString() ?? 'pending';
                    final isConfirmed = attStatus == 'confirmed';
                    final isPendingCheckout =
                        attStatus == 'pending' && checkoutAt != null;
                    final rawHours = attendanceRecord['hours'];
                    final hours = rawHours is num
                        ? rawHours.toDouble()
                        : double.tryParse(rawHours?.toString() ?? '') ?? 0.0;

                    final cardBg = isConfirmed
                        ? AppColors.softGreenBg
                        : isPendingCheckout
                            ? AppColors.softAmberBg
                            : AppColors.softBlueBg;
                    final cardBorder = isConfirmed
                        ? AppColors.softGreenBorder
                        : isPendingCheckout
                            ? AppColors.softAmberBorder
                            : AppColors.softBlueBorder;
                    final labelColor = isConfirmed
                        ? const Color(0xFF15803D)
                        : isPendingCheckout
                            ? const Color(0xFFB45309)
                            : _primaryBlue;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'ATTENDANCE STATUS',
                                style: TextStyle(
                                  color: labelColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                AttendanceController.statusLabel(
                                  attendanceRecord,
                                ),
                                style: TextStyle(
                                  color: isConfirmed
                                      ? AppColors.softGreenText
                                      : _darkHeading,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if (isConfirmed) ...[
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 19,
                                  color: Color(0xFF15803D),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Cleared & Confirmed by BDRRMC — you're all set!",
                                        style: TextStyle(
                                          color: AppColors.softGreenText,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (hours > 0) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          '${hours.toStringAsFixed(2)} duty hours approved by Barangay Santolan BDRRMC.',
                                          style: TextStyle(
                                            color: AppColors.softGreenText,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ] else if (isPendingCheckout) ...[
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.hourglass_top_rounded,
                                  size: 18,
                                  color: Color(0xFFB45309),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Checked out — waiting for BDRRMC confirmation',
                                    style: TextStyle(
                                      color: AppColors.softAmberText,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (checkinAt != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Checked in: ${_formatDateTime(checkinAt)}',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          if (checkoutAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Checked out: ${_formatDateTime(checkoutAt)}',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 22),

              // Action Area
              if (status == 'cancelled')
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.softRedBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.softRedBorder),
                  ),
                  child: const Text(
                    'This operation has been cancelled.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else if (canCheckOut)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _checkOutGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isSubmitting || attendance.isSubmitting
                        ? null
                        : () => _checkOut(attendance),
                    icon: (_isSubmitting || attendance.isSubmitting)
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.access_time_rounded, size: 19),
                    label: const Text(
                      'Check Out',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else if (status == 'completed')
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'This operation has been completed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else if (isSignedUp)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (canCheckIn) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _buttonBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isSubmitting
                              ? null
                              : () => _openCheckIn(operation),
                          icon: const Icon(Icons.vpn_key_outlined, size: 19),
                          label: const Text(
                            'Check In',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (attendanceRecord == null)
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: BorderSide(color: AppColors.softRedBorder),
                            backgroundColor: AppColors.softRedBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isSubmitting
                              ? null
                              : () => _cancelOperation(controller),
                          child: _isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Cancel Signup',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OperationTeamChatScreen(
                                operationId: widget.operationId,
                                operationTitle:
                                    operation['title']?.toString() ??
                                        'Operation',
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.softBlueBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.softBlueBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.forum_outlined,
                                  size: 19,
                                  color: AppColors.softBlueFg,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Updates & Team Chat',
                                      style: TextStyle(
                                        color: _darkHeading,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Coordinator updates & scoped team chat',
                                      style: TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.secondaryText,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              else if (status == 'ongoing')
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.disabledBg,
                      foregroundColor: AppColors.disabledFg,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'You cannot join an ongoing operation.',
                            ),
                          ),
                        );
                    },
                    icon: const Icon(Icons.timelapse_rounded, size: 18),
                    label: const Text(
                      'Ongoing',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: !(_isSubmitting || isFull || isUnavailable)
                        ? [
                            BoxShadow(
                              color: _buttonBlue.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ]
                        : null,
                  ),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _buttonBlue,
                      disabledBackgroundColor: const Color(0xFFCBD5E1),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isSubmitting || isFull || isUnavailable
                        ? null
                        : () => _joinOperation(controller, operation),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isFull ? 'Operation Full' : 'Join Operation',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.softBlueBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: _primaryBlue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
