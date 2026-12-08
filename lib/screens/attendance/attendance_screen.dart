import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../data/community_controller.dart';
import '../../data/operations_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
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
  static Color get _darkHeading => AppColors.darkHeading;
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
    if (attendance.pendingOfflineCount > 0) {
      await attendance.syncOfflineQueue();
    }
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

  Future<void> _openCheckIn({
    required int operationId,
    required String title,
    String? location,
  }) async {
    HapticFeedback.lightImpact();
    final checkedIn = await CheckInScreen.showModal(
      context,
      operationId: operationId,
      operationTitle: title,
      location: location,
    );
    if (checkedIn == true && mounted) {
      await _loadAll();
    }
  }

  Future<void> _handleCheckOut(int operationId, {String? title}) async {
    HapticFeedback.lightImpact();
    final controller = context.read<AttendanceController>();
    final ops = context.read<OperationsController>();
    final success = await controller.checkOut(
      operationId,
      operationTitle: title,
    );
    if (!mounted) return;

    if (success && !controller.lastActionQueuedOffline) {
      await ops.loadMyTasks();
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (controller.lastActionQueuedOffline
                  ? 'Check-out saved offline — it will sync automatically when you reconnect.'
                  : 'Checked out — waiting for BDRRMC confirmation. Pull down to refresh.')
              : controller.error ?? 'Unable to check out.',
        ),
      ),
    );
  }

  void _showCoordinatorContact() {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Contact Coordinator',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Reach out to Barangay Santolan BDRRMC if you have questions about your attendance record.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Builder(
                builder: (tileContext) {
                  Map<String, dynamic>? primary;
                  try {
                    primary = Provider.of<CommunityController>(
                      tileContext,
                      listen: false,
                    ).primaryEmergencyContact;
                  } on ProviderNotFoundException {
                    primary = null;
                  }
                  final contactName =
                      primary?['name']?.toString().trim().isNotEmpty == true
                          ? primary!['name'].toString().trim()
                          : 'Brgy. Command Center';
                  final contactPhone =
                      primary?['phone_number']?.toString().trim().isNotEmpty ==
                              true
                          ? primary!['phone_number'].toString().trim()
                          : '(02) 8551 5409';

                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: AppColors.border),
                    ),
                    leading:
                        const Icon(Icons.call_outlined, color: _primaryBlue),
                    title: Text(
                      contactName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(contactPhone),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: contactPhone));
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Coordinator number copied: $contactPhone',
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Combines started active tasks (`myTasks`) and attendance records (`records`)
  /// so all 4 Phase 4 Figma status card states render cleanly without duplicates.
  List<_AttendanceItem> _buildItems(
    List<Map<String, dynamic>> myTasks,
    AttendanceController attendance,
  ) {
    final items = <_AttendanceItem>[];
    final seenOpIds = <int>{};

    for (final op in myTasks) {
      final opId = op['id'] as int;
      final record = attendance.recordForOperation(opId);
      if (_hasStarted(op) || record != null) {
        seenOpIds.add(opId);
        items.add(_AttendanceItem(
          operationId: opId,
          title: op['title']?.toString() ?? 'Operation #$opId',
          location: op['location']?.toString(),
          startsAt: op['starts_at']?.toString(),
          displayStatus: op['display_status']?.toString() ?? 'ongoing',
          record: record,
          fromActiveTasks: true,
        ));
      }
    }

    for (final record in attendance.records) {
      final rawId = record['operation_id'];
      final opId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      if (opId == null || seenOpIds.contains(opId)) continue;
      seenOpIds.add(opId);
      items.add(_AttendanceItem(
        operationId: opId,
        title: record['operation_title']?.toString() ?? 'Operation #$opId',
        location: null,
        startsAt: record['operation_starts_at']?.toString(),
        displayStatus: 'completed',
        record: record,
        fromActiveTasks: false,
      ));
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final opsController = context.watch<OperationsController>();
    final attendanceController = context.watch<AttendanceController>();

    final items = _buildItems(opsController.myTasks, attendanceController);

    final isLoading =
        (opsController.isLoading && opsController.myTasks.isEmpty) ||
            (attendanceController.isLoading &&
                attendanceController.records.isEmpty &&
                items.isEmpty);
    final error = opsController.error ?? attendanceController.error;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: _loadAll,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Figma 464:95 Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (Navigator.canPop(context))
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => Navigator.pop(context),
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: 10,
                                      top: 4,
                                      bottom: 4,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.arrow_back,
                                          size: 16,
                                          color: AppColors.secondaryText,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Back',
                                          style: TextStyle(
                                            color: AppColors.secondaryText,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              const Spacer(),
                              TextButton.icon(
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
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                  Icons.history_rounded,
                                  size: 17,
                                ),
                                label: const Text(
                                  'History',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'ATTENDANCE TAB',
                            style: TextStyle(
                              color: _primaryBlue,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Attendance Status',
                            style: TextStyle(
                              color: _darkHeading,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Volunteer attendance status for active & past operations.',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (isLoading)
                    const SliverToBoxAdapter(
                      child: MyTasksSkeleton(),
                    )
                  else if (error != null && items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                size: 44,
                                color: _mutedIcon,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                error,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: _loadAll,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppColors.softBlueBg,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Icon(
                                  Icons.how_to_reg_outlined,
                                  size: 32,
                                  color: _primaryBlue,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'No active attendance right now',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _darkHeading,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Joined operations appear here once they start so you can check in and check out.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 12.5,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 92),
                      sliver: SliverList.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, index) => _buildStatusCard(
                          context,
                          items[index],
                          attendanceController.isSubmitting,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Positioned(
              right: 16,
              bottom: 16,
              child: ChatbotFab(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(
    BuildContext context,
    _AttendanceItem item,
    bool isSubmitting,
  ) {
    final record = item.record;
    final status = record?['status']?.toString();
    final checkinAt = record?['checkin_at']?.toString();
    final checkoutAt = record?['checkout_at']?.toString();
    final hours = (record?['hours'] as num?)?.toDouble() ?? 0.0;

    final String pillText;
    final Color pillBg;
    final Color pillFg;
    final String primaryMeta;
    final String helperText;
    Widget? highlightBanner;
    final Widget actionButton;

    if (record == null) {
      // State 1: NOT CHECKED IN (Figma 464:95 Card 1)
      pillText = 'NOT CHECKED IN';
      pillBg = AppColors.softBlueBg;
      pillFg = _primaryBlue;
      final locPrefix =
          (item.location != null && item.location!.isNotEmpty)
              ? '${item.location} · '
              : '';
      primaryMeta = '${locPrefix}Started ${_formatTime(context, item.startsAt)}';
      helperText =
          'Check-in is open · Ask your coordinator for the 6-digit duty code';
      actionButton = SizedBox(
        width: double.infinity,
        height: 46,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _primaryBlue,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: isSubmitting
              ? null
              : () => _openCheckIn(
                    operationId: item.operationId,
                    title: item.title,
                    location: item.location,
                  ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Enter 6-digit Check-In Code',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              SizedBox(width: 6),
              Icon(Icons.arrow_forward, size: 16),
            ],
          ),
        ),
      );
    } else if (status == 'pending') {
      // State 2: WAITING FOR CONFIRMATION (Figma 464:95 Card 2)
      pillText = 'WAITING FOR CONFIRMATION';
      pillBg = AppColors.softAmberBg;
      pillFg = const Color(0xFFB45309);
      final canCheckOut =
          checkinAt != null && checkoutAt == null && item.displayStatus != 'cancelled';
      primaryMeta = checkoutAt == null
          ? 'Checked in at ${_formatTime(context, checkinAt)} · Pending admin review'
          : '${_formatTime(context, checkinAt)} – ${_formatTime(context, checkoutAt)} · Pending admin review';
      helperText = canCheckOut
          ? 'Leaving early or shift done? Tap Check Out Now and watch for BDRRMC confirmation.'
          : '';
      if (!canCheckOut) {
        final isOfflinePending = record['pending_sync'] == true;
        highlightBanner = Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.softAmberBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.softAmberBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isOfflinePending
                    ? Icons.cloud_upload_outlined
                    : Icons.hourglass_top_rounded,
                size: 18,
                color: const Color(0xFFB45309),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOfflinePending
                          ? 'Check-out saved offline — waiting to sync'
                          : 'Checked out — waiting for BDRRMC confirmation',
                      style: TextStyle(
                        color: AppColors.softAmberText,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isOfflinePending
                          ? 'Your check-out will upload automatically once you reconnect.'
                          : 'Pull down to refresh and see when an admin clears your duty hours.',
                      style: TextStyle(
                        color: AppColors.softAmberText,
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
      actionButton = canCheckOut
          ? SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.softRedBg,
                  foregroundColor: const Color(0xFFDC2626),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: isSubmitting
                    ? null
                    : () => _handleCheckOut(
                          item.operationId,
                          title: item.title,
                        ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFDC2626),
                        ),
                      )
                    : const Text(
                        'Check Out Now',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            )
          : SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.elevatedSurface,
                  foregroundColor: AppColors.primaryText,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ParticipationHistoryScreen(),
                    ),
                  );
                },
                child: const Text(
                  'View in Participation History',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            );
    } else if (status == 'confirmed') {
      // State 3: CONFIRMED · X.XX HRS (Figma 464:95 Card 3)
      pillText = 'CONFIRMED · ${hours.toStringAsFixed(2)} HRS';
      pillBg = AppColors.softGreenBg;
      pillFg = const Color(0xFF15803D);
      final timeSpan = (checkinAt != null && checkoutAt != null)
          ? '${_formatTime(context, checkinAt)} – ${_formatTime(context, checkoutAt)} · '
          : '';
      primaryMeta = '${timeSpan}Confirmed by BDRRMC Admin';
      helperText = '';
      highlightBanner = Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.softGreenBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.softGreenBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.verified_rounded,
                size: 19,
                color: Color(0xFF15803D),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Cleared & Confirmed by BDRRMC — you're all set!",
                    style: TextStyle(
                      color: AppColors.softGreenText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${hours.toStringAsFixed(2)} volunteer hours added to your Participation History.',
                    style: TextStyle(
                      color: AppColors.softGreenText,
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
      actionButton = SizedBox(
        width: double.infinity,
        height: 46,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.elevatedSurface,
            foregroundColor: AppColors.primaryText,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ParticipationHistoryScreen(),
              ),
            );
          },
          child: const Text(
            'View in Participation History',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      );
    } else if (status == 'rejected') {
      // State 4: REJECTED · 0.00 HRS (Figma 464:95 Card 4)
      pillText = 'REJECTED · 0.00 HRS';
      pillBg = AppColors.softRedBg;
      pillFg = const Color(0xFFDC2626);
      final timeSpan = (checkinAt != null && checkoutAt != null)
          ? 'Checked in ${_formatTime(context, checkinAt)} – ${_formatTime(context, checkoutAt)} · '
          : '';
      primaryMeta = '${timeSpan}Rejected';
      helperText =
          'Rejected records do not add volunteer hours. Contact BDRRMC if needed.';
      actionButton = SizedBox(
        width: double.infinity,
        height: 46,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.elevatedSurface,
            foregroundColor: const Color(0xFF64748B),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: _showCoordinatorContact,
          child: const Text(
            'Contact Coordinator',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      );
    } else {
      // Absent fallback
      pillText = 'ABSENT · 0.00 HRS';
      pillBg = AppColors.elevatedSurface;
      pillFg = const Color(0xFF475569);
      primaryMeta = 'No check-in recorded';
      helperText = 'Marked absent when operation completed.';
      actionButton = SizedBox(
        width: double.infinity,
        height: 46,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.elevatedSurface,
            foregroundColor: const Color(0xFF64748B),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: _showCoordinatorContact,
          child: const Text(
            'Contact Coordinator',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: status == 'confirmed'
              ? AppColors.softGreenBorder
              : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: item.fromActiveTasks
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OperationDetailScreen(
                      operationId: item.operationId,
                    ),
                  ),
                );
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  pillText,
                  style: TextStyle(
                    color: pillFg,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                primaryMeta,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (highlightBanner != null) ...[
                const SizedBox(height: 10),
                highlightBanner,
              ] else if (helperText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  helperText,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              actionButton,
            ],
          ),
        ),
      ),
    );
  }
}

class _AttendanceItem {
  final int operationId;
  final String title;
  final String? location;
  final String? startsAt;
  final String displayStatus;
  final Map<String, dynamic>? record;
  final bool fromActiveTasks;

  const _AttendanceItem({
    required this.operationId,
    required this.title,
    required this.location,
    required this.startsAt,
    required this.displayStatus,
    required this.record,
    required this.fromActiveTasks,
  });
}
