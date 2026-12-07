import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../data/operations_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/server_wakeup_banner.dart';
import '../../widgets/skeleton_loader.dart';
import '../attendance/attendance_screen.dart';
import '../attendance/check_in_screen.dart';
import '../attendance/participation_history_screen.dart';
import 'operation_detail_screen.dart';

class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key});

  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static const _checkOutGreen = Color(0xFF22C55E);
  static const _darkHeading = Color(0xFF0F172A);
  static const _mutedIcon = Color(0xFF94A3B8);

  static const _shortMonths = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  bool _isCancelling = false;
  bool _recentlyCancelled = false;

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
      _refreshAll();
    });
  }

  Future<void> _refreshAll() async {
    final ops = context.read<OperationsController>();
    final attendance = _maybeAttendance(context, listen: false);
    if (attendance != null && attendance.pendingOfflineCount > 0) {
      await attendance.syncOfflineQueue();
    }
    await Future.wait([
      ops.loadMyTasks(),
      if (attendance != null) attendance.loadHistory(),
    ]);
  }

  bool _hasStarted(Map<String, dynamic> operation) {
    final status = operation['display_status']?.toString() ?? '';
    if (status == 'ongoing' || status == 'completed') return true;
    final startsAt = DateTime.tryParse(operation['starts_at']?.toString() ?? '');
    if (startsAt == null) return false;
    return !startsAt.toLocal().isAfter(DateTime.now());
  }

  String _formatTime(BuildContext context, String? iso) {
    final dt = DateTime.tryParse(iso ?? '');
    if (dt == null) return '--';
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(dt.toLocal()));
  }

  Map<String, dynamic>? _resolveAttendanceRecord(
    AttendanceController? attendance,
    Map<String, dynamic> operation,
  ) {
    final opId = operation['id'];
    if (opId is int && attendance != null) {
      final fromHistory = attendance.recordForOperation(opId);
      if (fromHistory != null) return fromHistory;
    }
    final embedded = operation['my_attendance'];
    if (embedded is Map) {
      return Map<String, dynamic>.from(embedded);
    }
    return null;
  }

  Map<String, dynamic>? _latestTodayConfirmedRecord(
    AttendanceController? attendance,
  ) {
    if (attendance == null || attendance.records.isEmpty) return null;
    final now = DateTime.now();
    for (final rec in attendance.records) {
      if (rec['status']?.toString() != 'confirmed') continue;
      final rawTs = rec['confirmed_at'] ??
          rec['checkout_at'] ??
          rec['checkin_at'] ??
          rec['operation_starts_at'];
      final dt = DateTime.tryParse(rawTs?.toString() ?? '')?.toLocal();
      if (dt != null &&
          dt.year == now.year &&
          dt.month == now.month &&
          dt.day == now.day) {
        return rec;
      }
    }
    return null;
  }

  double _recordHours(Map<String, dynamic> record) {
    final raw = record['hours'];
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? 0.0;
  }

  Widget _buildAttendanceStatusBanner(
    BuildContext context, {
    required Map<String, dynamic> record,
    required bool isCheckedIn,
    required bool isCheckedOut,
    required bool isPendingSync,
    required String? checkinAt,
    required String? checkoutAt,
  }) {
    final status = record['status']?.toString() ?? 'pending';
    final hours = _recordHours(record);

    late final Color bg;
    late final Color border;
    late final Color iconColor;
    late final Color titleColor;
    late final IconData icon;
    late final String title;
    late final String subtitle;
    String? actionLabel;

    if (status == 'confirmed') {
      bg = const Color(0xFFECFDF5);
      border = const Color(0xFF86EFAC);
      iconColor = const Color(0xFF15803D);
      titleColor = const Color(0xFF166534);
      icon = Icons.verified_rounded;
      title = "Cleared & Confirmed by BDRRMC — you're all set!";
      subtitle = hours > 0
          ? 'Your ${hours.toStringAsFixed(2)} duty hours have been approved by Barangay Santolan BDRRMC.'
          : 'Your duty hours have been approved by Barangay Santolan BDRRMC.';
    } else if (status == 'rejected') {
      bg = const Color(0xFFFEF2F2);
      border = const Color(0xFFFECACA);
      iconColor = const Color(0xFFDC2626);
      titleColor = const Color(0xFF991B1B);
      icon = Icons.error_outline_rounded;
      title = 'Attendance not confirmed';
      subtitle =
          'Please contact your BDRRMC coordinator regarding your duty record.';
    } else if (isPendingSync) {
      bg = const Color(0xFFFFFBEB);
      border = const Color(0xFFFDE68A);
      iconColor = const Color(0xFFB45309);
      titleColor = const Color(0xFF92400E);
      icon = Icons.cloud_upload_outlined;
      title = isCheckedOut
          ? 'Check-out saved offline — waiting to sync'
          : 'Check-in saved offline — waiting to sync';
      subtitle =
          'Your timestamp is saved on this device and will upload once you reconnect.';
      actionLabel = 'Sync now';
    } else if (isCheckedOut) {
      bg = const Color(0xFFFFFBEB);
      border = const Color(0xFFFDE68A);
      iconColor = const Color(0xFFB45309);
      titleColor = const Color(0xFF92400E);
      icon = Icons.hourglass_top_rounded;
      title = 'Checked out — waiting for BDRRMC confirmation';
      subtitle =
          'Checked out at ${_formatTime(context, checkoutAt)}. Pull down or tap Refresh to check if an admin has cleared your hours.';
      actionLabel = 'Refresh status';
    } else if (isCheckedIn) {
      bg = const Color(0xFFEFF6FF);
      border = const Color(0xFFBFDBFE);
      iconColor = _primaryBlue;
      titleColor = const Color(0xFF1E3A8A);
      icon = Icons.verified_user_outlined;
      title = 'On duty — checked in at ${_formatTime(context, checkinAt)}';
      subtitle =
          'Leaving early or finished your shift? Tap Check out below and wait for BDRRMC confirmation.';
    } else {
      bg = const Color(0xFFF8FAFC);
      border = AppColors.border;
      iconColor = AppColors.secondaryText;
      titleColor = _darkHeading;
      icon = Icons.info_outline_rounded;
      title = AttendanceController.statusLabel(record);
      subtitle = 'Pull down to refresh your latest attendance status.';
    }

    return Container(
      width: double.infinity,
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
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: titleColor.withValues(alpha: 0.85),
                    fontSize: 11,
                    height: 1.38,
                  ),
                ),
                if (actionLabel != null) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _refreshAll,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.refresh_rounded,
                            size: 14,
                            color: iconColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            actionLabel,
                            style: TextStyle(
                              color: iconColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClearedTodayBanner(
    BuildContext context,
    Map<String, dynamic> record,
  ) {
    final opTitle = record['operation_title']?.toString() ?? 'Recent duty';
    final hours = _recordHours(record);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF86EFAC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.verified_rounded,
              size: 20,
              color: Color(0xFF15803D),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Cleared & Confirmed by BDRRMC — you're all set!",
                  style: TextStyle(
                    color: Color(0xFF166534),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$opTitle · ${hours.toStringAsFixed(2)} duty hours approved by Barangay Santolan BDRRMC.',
                  style: const TextStyle(
                    color: Color(0xFF166534),
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCheckIn(Map<String, dynamic> operation) async {
    HapticFeedback.lightImpact();
    final checkedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CheckInScreen(
          operationId: operation['id'] as int,
          operationTitle: operation['title']?.toString(),
          location: operation['location']?.toString(),
        ),
      ),
    );
    if (checkedIn == true && mounted) {
      await _refreshAll();
    }
  }

  Future<void> _handleCheckOut(
    AttendanceController attendance,
    Map<String, dynamic> operation,
  ) async {
    HapticFeedback.lightImpact();
    final success = await attendance.checkOut(
      operation['id'] as int,
      operationTitle: operation['title']?.toString(),
    );
    if (!mounted) return;

    if (success && !attendance.lastActionQueuedOffline) {
      await context.read<OperationsController>().loadMyTasks();
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (attendance.lastActionQueuedOffline
                  ? 'Check-out saved offline — it will sync automatically when you reconnect.'
                  : 'Checked out — waiting for BDRRMC confirmation. Pull down to refresh your status.')
              : attendance.error ?? 'Unable to check out.',
        ),
      ),
    );
  }

  /// Exact Figma Cancel Confirm modal (`1:3348`)
  Future<void> _confirmCancel(
    OperationsController controller,
    Map<String, dynamic> operation,
  ) async {
    HapticFeedback.lightImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFDC2626),
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'CANCEL PARTICIPATION',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cancel your sign-up?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'The coordinator will be notified and your volunteer slot will be reopened for the community.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEFCE8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: Color(0xFF92400E),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Please cancel as early as possible so another volunteer can take your place.',
                        style: TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text(
                    'Yes, cancel sign-up',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondaryText,
                ),
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  'Keep my sign-up',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCancelling = true);
    final success = await controller.cancel(operation['id'] as int);
    if (!mounted) return;
    setState(() {
      _isCancelling = false;
      if (success) _recentlyCancelled = true;
    });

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

  String _timeRange(BuildContext context, Map<String, dynamic> operation) {
    final startsAt = DateTime.tryParse(operation['starts_at']?.toString() ?? '');
    final endsAt = DateTime.tryParse(operation['ends_at']?.toString() ?? '');
    if (startsAt == null) return 'Time TBA';

    final loc = MaterialLocalizations.of(context);
    final startStr = loc.formatTimeOfDay(
      TimeOfDay.fromDateTime(startsAt.toLocal()),
    );
    if (endsAt != null) {
      final endStr = loc.formatTimeOfDay(
        TimeOfDay.fromDateTime(endsAt.toLocal()),
      );
      return '$startStr – $endStr';
    }
    return startStr;
  }

  @override
  Widget build(BuildContext context) {
    final todayLabel = MaterialLocalizations.of(context).formatFullDate(
      DateTime.now(),
    );
    final attendance = _maybeAttendance(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer<OperationsController>(
          builder: (context, controller, child) {
            return RefreshIndicator(
              onRefresh: _refreshAll,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Header
                  SliverToBoxAdapter(
                    child: Container(
                      color: AppColors.surface,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'My Tasks',
                                  style: TextStyle(
                                    color: _darkHeading,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  todayLabel,
                                  style: const TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (attendance != null) ...[
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AttendanceScreen(),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _primaryBlue,
                                side: const BorderSide(
                                  color: Color(0xFFBFDBFE),
                                ),
                                backgroundColor: const Color(0xFFEFF6FF),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.how_to_reg_outlined,
                                size: 16,
                              ),
                              label: const Text(
                                'Attendance',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  if (controller.isLoading && controller.myTasks.isEmpty)
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          if (controller.isWakingServer ||
                              (attendance?.isWakingServer ?? false))
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 14, 20, 0),
                              child: ServerWakeUpBanner(
                                onContinueOffline: () {
                                  ServerWakeUpBanner.maybeEnterOfflineMode(
                                    context,
                                  );
                                  controller.useCachedDataOffline();
                                  attendance?.useCachedDataOffline();
                                },
                              ),
                            ),
                          const MyTasksSkeleton(),
                        ],
                      ),
                    )
                  else if (controller.error != null &&
                      controller.myTasks.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                controller.error!,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _refreshAll,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (controller.myTasks.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 92),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          children: [
                            if (_latestTodayConfirmedRecord(attendance) !=
                                null) ...[
                              _buildClearedTodayBanner(
                                context,
                                _latestTodayConfirmedRecord(attendance)!,
                              ),
                              const SizedBox(height: 14),
                            ],
                            // Figma 1:4072 Dashed "No active duty" card
                            _buildNoActiveDutyCard(attendance),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 92),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // Featured first duty card (Figma 1:3056 / 1:4323)
                          _buildFeaturedDutyCard(
                            context,
                            controller,
                            attendance,
                            controller.myTasks.first,
                          ),

                          const SizedBox(height: 24),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Upcoming duties',
                                  style: TextStyle(
                                    color: _darkHeading,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (attendance != null)
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const ParticipationHistoryScreen(),
                                      ),
                                    );
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: _primaryBlue,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'View history',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          if (controller.myTasks.length > 1)
                            ...controller.myTasks
                                .skip(1)
                                .map((op) => _buildUpcomingCard(context, op))
                          else
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Text(
                                'No additional upcoming duties scheduled.',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildNoActiveDutyCard(AttendanceController? attendance) {
    return CustomPaint(
      painter: const _DashedCardPainter(
        color: Color(0xFFCBD5E1),
        radius: 20,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.calendar_today_outlined,
                size: 24,
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No active duty',
              style: TextStyle(
                color: _darkHeading,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _recentlyCancelled
                  ? 'Your canceled sign-up has been removed. Browse operations to find another way to help.'
                  : 'Operations you join will appear here. Browse operations to find a way to help.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
                height: 1.45,
              ),
            ),
            if (attendance != null) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ParticipationHistoryScreen(),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryBlue,
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.history_rounded, size: 17),
                label: const Text(
                  'View Participation History',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedDutyCard(
    BuildContext context,
    OperationsController controller,
    AttendanceController? attendance,
    Map<String, dynamic> operation,
  ) {
    final opId = operation['id'] as int;
    final status = operation['display_status']?.toString() ?? 'scheduled';
    final startsAt = DateTime.tryParse(operation['starts_at']?.toString() ?? '');
    final isToday = startsAt != null &&
        startsAt.toLocal().year == DateTime.now().year &&
        startsAt.toLocal().month == DateTime.now().month &&
        startsAt.toLocal().day == DateTime.now().day;

    final started = _hasStarted(operation);
    final record = _resolveAttendanceRecord(attendance, operation);
    final checkinAt = record?['checkin_at']?.toString();
    final checkoutAt = record?['checkout_at']?.toString();
    final attendanceStatus = record?['status']?.toString();
    final isPendingSync = record?['pending_sync'] == true ||
        (attendance?.hasPendingOfflineForOperation(opId) ?? false);
    final isCheckedIn = checkinAt != null && checkoutAt == null;
    final isCheckedOut = checkinAt != null && checkoutAt != null;

    final badgeText = status == 'ongoing' || isToday
        ? "TODAY'S DUTY"
        : status == 'completed'
            ? 'PENDING CHECK-OUT'
            : 'UPCOMING DUTY';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4.5, color: _buttonBlue),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFDC2626),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  badgeText,
                                  style: const TextStyle(
                                    color: Color(0xFF991B1B),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (record != null) ...[
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: attendanceStatus == 'confirmed'
                                    ? const Color(0xFFDCFCE7)
                                    : attendanceStatus == 'rejected'
                                        ? const Color(0xFFFEE2E2)
                                        : const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                AttendanceController.statusLabel(record),
                                style: TextStyle(
                                  color: attendanceStatus == 'confirmed'
                                      ? const Color(0xFF15803D)
                                      : attendanceStatus == 'rejected'
                                          ? const Color(0xFFDC2626)
                                          : const Color(0xFFB45309),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),

                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  OperationDetailScreen(operationId: opId),
                            ),
                          );
                        },
                        child: Text(
                          operation['title']?.toString() ?? '',
                          style: const TextStyle(
                            color: _darkHeading,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 16,
                            color: _mutedIcon,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              startsAt != null
                                  ? '${MaterialLocalizations.of(context).formatMediumDate(startsAt.toLocal())} · ${_timeRange(context, operation)}'
                                  : _timeRange(context, operation),
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: _mutedIcon,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              operation['location']?.toString() ?? '',
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      if (record != null) ...[
                        _buildAttendanceStatusBanner(
                          context,
                          record: record,
                          isCheckedIn: isCheckedIn,
                          isCheckedOut: isCheckedOut,
                          isPendingSync: isPendingSync,
                          checkinAt: checkinAt,
                          checkoutAt: checkoutAt,
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Inner action bar (matches Figma 1:3056 & 1:4323)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isCheckedIn
                                        ? 'YOU ARE CHECKED IN'
                                        : isCheckedOut
                                            ? AttendanceController.statusLabel(
                                                record,
                                              ).toUpperCase()
                                            : started
                                                ? 'CHECK-IN IS OPEN'
                                                : 'SIGN-UP CONFIRMED',
                                    style: const TextStyle(
                                      color: _primaryBlue,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isCheckedIn
                                        ? 'Checked in at ${_formatTime(context, checkinAt)}'
                                        : isCheckedOut
                                            ? 'Out at ${_formatTime(context, checkoutAt)}'
                                            : started
                                                ? 'Enter the code from your coordinator'
                                                : 'View details or cancel',
                                    style: const TextStyle(
                                      color: _darkHeading,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (!isCheckedIn && !isCheckedOut) ...[
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFDC2626),
                                  side: const BorderSide(
                                    color: Color(0xFFFECACA),
                                  ),
                                  backgroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: _isCancelling
                                    ? null
                                    : () =>
                                        _confirmCancel(controller, operation),
                                child: _isCancelling
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFFDC2626),
                                        ),
                                      )
                                    : const Text(
                                        'Cancel',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            if (isCheckedIn && attendance != null)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _checkOutGreen,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: attendance.isSubmitting
                                    ? null
                                    : () =>
                                        _handleCheckOut(attendance, operation),
                                icon: attendance.isSubmitting
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.access_time_rounded,
                                        size: 15,
                                      ),
                                label: const Text(
                                  'Check out',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            else if (started &&
                                !isCheckedOut &&
                                attendance != null)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _buttonBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => _openCheckIn(operation),
                                icon: const Icon(
                                  Icons.vpn_key_outlined,
                                  size: 15,
                                ),
                                label: const Text(
                                  'Check in',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            else
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _buttonBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => OperationDetailScreen(
                                        operationId: opId,
                                      ),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'Details',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingCard(
    BuildContext context,
    Map<String, dynamic> operation,
  ) {
    final startsAt = DateTime.tryParse(operation['starts_at']?.toString() ?? '')
        ?.toLocal();
    final monthStr =
        startsAt != null ? _shortMonths[startsAt.month - 1] : 'TBA';
    final dayStr = startsAt != null ? '${startsAt.day}' : '--';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => OperationDetailScreen(
                  operationId: operation['id'] as int,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Calendar date badge
                Container(
                  width: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        decoration: const BoxDecoration(
                          color: Color(0xFFEF4444),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(11),
                            topRight: Radius.circular(11),
                          ),
                        ),
                        child: Text(
                          monthStr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          dayStr,
                          style: const TextStyle(
                            color: _darkHeading,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        operation['title']?.toString() ?? '',
                        style: const TextStyle(
                          color: _darkHeading,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        operation['location']?.toString() ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: _primaryBlue,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _timeRange(context, operation),
                            style: const TextStyle(
                              color: _primaryBlue,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _mutedIcon,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCardPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedCardPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.6, 0.6, size.width - 1.2, size.height - 1.2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCardPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
