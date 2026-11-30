import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/skeleton_loader.dart';

class ParticipationHistoryScreen extends StatefulWidget {
  const ParticipationHistoryScreen({super.key});

  @override
  State<ParticipationHistoryScreen> createState() =>
      _ParticipationHistoryScreenState();
}

class _ParticipationHistoryScreenState
    extends State<ParticipationHistoryScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _navyCard = Color(0xFF172C59);
  static const _darkHeading = Color(0xFF0F172A);
  static const _mutedIcon = Color(0xFF94A3B8);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AttendanceController>().loadHistory();
    });
  }

  String _formatDate(BuildContext context, String? iso) {
    final dt = DateTime.tryParse(iso ?? '');
    if (dt == null) return 'Date TBA';
    return MaterialLocalizations.of(context).formatMediumDate(dt.toLocal());
  }

  String _formatTime(BuildContext context, String? iso) {
    final dt = DateTime.tryParse(iso ?? '');
    if (dt == null) return '--';
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(dt.toLocal()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Participation history',
          style: TextStyle(
            color: _darkHeading,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: Consumer<AttendanceController>(
        builder: (context, controller, child) {
          final confirmedCount = controller.records
              .where((r) => r['status'] == 'confirmed')
              .length;

          return RefreshIndicator(
            onRefresh: controller.loadHistory,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                // Total confirmed hours summary card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _navyCard,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _navyCard.withValues(alpha: 0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.history_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TOTAL CONFIRMED HOURS',
                              style: TextStyle(
                                color: Color(0xFF93C5FD),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${controller.totalHours.toStringAsFixed(1)} hours',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$confirmedCount confirmed ${confirmedCount == 1 ? 'operation' : 'operations'}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (controller.isLoading && controller.records.isEmpty) ...[
                  if (controller.isWakingServer)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Waking the server, this can take up to a minute.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ...List.generate(
                    4,
                    (_) => const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: SkeletonBox(
                        width: double.infinity,
                        height: 76,
                        borderRadius: 16,
                      ),
                    ),
                  ),
                ] else if (controller.error != null &&
                    controller.records.isEmpty) ...[
                  const SizedBox(height: 40),
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 42,
                    color: _mutedIcon,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    controller.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: FilledButton(
                      onPressed: controller.loadHistory,
                      child: const Text('Retry'),
                    ),
                  ),
                ] else if (controller.records.isEmpty) ...[
                  const SizedBox(height: 48),
                  Center(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.history_rounded,
                        size: 30,
                        color: _primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'No participation history yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _darkHeading,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Your completed operations and recorded volunteer hours will appear here once you check in.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                ] else ...[
                  const Text(
                    'Your volunteer operations and recorded hours.',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...controller.records
                      .map((record) => _buildHistoryTile(context, record)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistoryTile(
    BuildContext context,
    Map<String, dynamic> record,
  ) {
    final status = record['status']?.toString() ?? 'pending';
    final statusText = AttendanceController.statusLabel(record);
    final title = record['operation_title']?.toString() ??
        'Operation #${record['operation_id'] ?? ''}';
    final hours = (record['hours'] as num?)?.toDouble() ?? 0.0;
    final dateStr = _formatDate(
      context,
      record['operation_starts_at']?.toString() ??
          record['checkin_at']?.toString(),
    );
    final checkinStr = record['checkin_at'] != null
        ? _formatTime(context, record['checkin_at']?.toString())
        : null;
    final checkoutStr = record['checkout_at'] != null
        ? _formatTime(context, record['checkout_at']?.toString())
        : null;

    final (icon, iconBg, iconFg, pillBg, pillFg) = switch (status) {
      'confirmed' => (
          Icons.check_rounded,
          const Color(0xFFDCFCE7),
          const Color(0xFF16A34A),
          const Color(0xFFDCFCE7),
          const Color(0xFF15803D),
        ),
      'pending' => (
          Icons.access_time_rounded,
          const Color(0xFFFEF3C7),
          const Color(0xFFD97706),
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309),
        ),
      'rejected' => (
          Icons.close_rounded,
          const Color(0xFFFEE2E2),
          const Color(0xFFDC2626),
          const Color(0xFFFEE2E2),
          const Color(0xFFDC2626),
        ),
      _ => (
          Icons.remove_circle_outline_rounded,
          const Color(0xFFF1F5F9),
          const Color(0xFF64748B),
          const Color(0xFFF1F5F9),
          const Color(0xFF475569),
        ),
    };

    final timeSubtitle = checkinStr != null
        ? (checkoutStr != null
            ? '$dateStr · $checkinStr – $checkoutStr'
            : '$dateStr · Checked in at $checkinStr')
        : dateStr;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 19, color: iconFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _darkHeading,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    timeSubtitle,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: pillFg,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${hours.toStringAsFixed(1)}h',
              style: TextStyle(
                color: status == 'confirmed' ? _primaryBlue : _mutedIcon,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
