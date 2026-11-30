import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../data/operations_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/skeleton_loader.dart';
import '../operations/operation_detail_screen.dart';
import 'check_in_screen.dart';
import 'participation_history_screen.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static const _checkOutGreen = Color(0xFF22C55E);
  static const _darkHeading = Color(0xFF0F172A);
  static const _mutedIcon = Color(0xFF94A3B8);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadAll();
    });
  }

  Future<void> _loadAll() async {
    final ops = context.read<OperationsController>();
    final attendance = context.read<AttendanceController>();
    await Future.wait([
      ops.loadMyTasks(),
      attendance.loadHistory(),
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

  Future<void> _openCheckIn(Map<String, dynamic> operation) async {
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
      await _loadAll();
    }
  }

  Future<void> _handleCheckOut(Map<String, dynamic> operation) async {
    final controller = context.read<AttendanceController>();
    final ops = context.read<OperationsController>();
    final success = await controller.checkOut(operation['id'] as int);
    if (!mounted) return;

    if (success) {
      await ops.loadMyTasks();
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Checked out successfully. Waiting for admin confirmation.'
              : controller.error ?? 'Unable to check out.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final opsController = context.watch<OperationsController>();
    final attendanceController = context.watch<AttendanceController>();

    final startedOperations = opsController.myTasks.where((op) {
      final id = op['id'] as int;
      return _hasStarted(op) ||
          attendanceController.recordForOperation(id) != null;
    }).toList();

    final isLoading =
        (opsController.isLoading && opsController.myTasks.isEmpty) ||
            (attendanceController.isLoading &&
                attendanceController.records.isEmpty &&
                startedOperations.isEmpty);
    final error = opsController.error ?? attendanceController.error;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Attendance',
          style: TextStyle(
            color: _darkHeading,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ParticipationHistoryScreen(),
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: _primaryBlue),
            icon: const Icon(Icons.history_rounded, size: 18),
            label: const Text(
              'History',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 6),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadAll,
        child: isLoading
            ? const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: MyTasksSkeleton(),
              )
            : (error != null && startedOperations.isEmpty)
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 80),
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 44,
                        color: _mutedIcon,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: FilledButton(
                          onPressed: _loadAll,
                          child: const Text('Retry'),
                        ),
                      ),
                    ],
                  )
                : startedOperations.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(28),
                        children: [
                          const SizedBox(height: 80),
                          Center(
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.how_to_reg_outlined,
                                size: 32,
                                color: _primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'No active attendance right now',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _darkHeading,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Joined operations appear here once they start so you can check in and check out.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const ParticipationHistoryScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.history_rounded, size: 18),
                              label: const Text('View Participation History'),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                        itemCount: startedOperations.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final op = startedOperations[index];
                          final record = attendanceController
                              .recordForOperation(op['id'] as int);
                          return _buildAttendanceCard(
                            context,
                            op,
                            record,
                            attendanceController.isSubmitting,
                          );
                        },
                      ),
      ),
    );
  }

  Widget _buildAttendanceCard(
    BuildContext context,
    Map<String, dynamic> operation,
    Map<String, dynamic>? record,
    bool isSubmitting,
  ) {
    final status = record?['status']?.toString();
    final checkinAt = record?['checkin_at']?.toString();
    final checkoutAt = record?['checkout_at']?.toString();
    final hours = (record?['hours'] as num?)?.toDouble() ?? 0.0;
    final statusLabel = AttendanceController.statusLabel(record);

    final (badgeBg, badgeFg) = switch (status) {
      'confirmed' => (const Color(0xFFDCFCE7), const Color(0xFF15803D)),
      'pending' => (const Color(0xFFFEF3C7), const Color(0xFFB45309)),
      'rejected' => (const Color(0xFFFEE2E2), const Color(0xFFDC2626)),
      'absent' => (const Color(0xFFF1F5F9), const Color(0xFF475569)),
      _ => (const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
    };

    final canCheckIn = record == null &&
        operation['display_status']?.toString() != 'cancelled' &&
        operation['display_status']?.toString() != 'completed';
    final canCheckOut = checkinAt != null &&
        checkoutAt == null &&
        operation['display_status']?.toString() != 'cancelled';

    return Container(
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
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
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
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: badgeFg,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (status == 'confirmed')
                    Text(
                      '${hours.toStringAsFixed(1)}h',
                      style: const TextStyle(
                        color: _primaryBlue,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                operation['title']?.toString() ?? '',
                style: const TextStyle(
                  color: _darkHeading,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: _mutedIcon,
                  ),
                  const SizedBox(width: 6),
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
              if (checkinAt != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          checkoutAt == null
                              ? 'Checked in at ${_formatTime(context, checkinAt)}'
                              : 'In: ${_formatTime(context, checkinAt)}  ·  Out: ${_formatTime(context, checkoutAt)}',
                          style: const TextStyle(
                            color: _darkHeading,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (canCheckIn || canCheckOut) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: canCheckIn
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _buttonBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed:
                              isSubmitting ? null : () => _openCheckIn(operation),
                          icon: const Icon(Icons.vpn_key_outlined, size: 18),
                          label: const Text(
                            'Check in',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _checkOutGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: isSubmitting
                              ? null
                              : () => _handleCheckOut(operation),
                          icon: isSubmitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.access_time_rounded, size: 18),
                          label: const Text(
                            'Check out',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
