import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
import '../../widgets/server_wakeup_banner.dart';
import '../../widgets/skeleton_loader.dart';

class ParticipationHistoryScreen extends StatefulWidget {
  const ParticipationHistoryScreen({super.key});

  @override
  State<ParticipationHistoryScreen> createState() =>
      _ParticipationHistoryScreenState();
}

class _ParticipationHistoryScreenState
    extends State<ParticipationHistoryScreen> {
  static const _primaryBlue = Color(0xFF1D4ED8);
  static const _cardBlue = Color(0xFF1E4FD8);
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
      body: SafeArea(
        child: Stack(
          children: [
            Consumer<AttendanceController>(
              builder: (context, controller, child) {
                final confirmedCount = controller.records
                    .where((r) => r['status'] == 'confirmed')
                    .length;

                return RefreshIndicator(
                  onRefresh: controller.loadHistory,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 92),
                    children: [
                      // Figma 464:132 Header
                      if (Navigator.canPop(context))
                        Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => Navigator.pop(context),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.arrow_back,
                                    size: 16,
                                    color: AppColors.secondaryText,
                                  ),
                                  SizedBox(width: 5),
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
                        ),
                      const SizedBox(height: 8),
                      const Text(
                        'Participation History',
                        style: TextStyle(
                          color: _darkHeading,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Confirmed volunteer duty hours and attendance records.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Royal Blue Total Confirmed Hours card (Figma 464:132)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: _cardBlue,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: _cardBlue.withValues(alpha: 0.28),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL CONFIRMED HOURS',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${controller.totalHours.toStringAsFixed(2)} hrs',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$confirmedCount confirmed ${confirmedCount == 1 ? 'operation' : 'operations'} · Only confirmed records with check-out count',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 11.5,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (controller.isLoading &&
                          controller.records.isEmpty) ...[
                        if (controller.isWakingServer)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ServerWakeUpBanner(
                              onContinueOffline: () {
                                ServerWakeUpBanner.maybeEnterOfflineMode(
                                  context,
                                );
                                controller.useCachedDataOffline();
                              },
                            ),
                          ),
                        ...List.generate(
                          4,
                          (_) => const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: SkeletonBox(
                              width: double.infinity,
                              height: 76,
                              borderRadius: 18,
                            ),
                          ),
                        ),
                      ] else if (controller.error != null &&
                          controller.records.isEmpty) ...[
                        const SizedBox(height: 36),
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
                        const SizedBox(height: 44),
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
                        ...controller.records
                            .map((record) => _buildHistoryCard(context, record)),
                      ],
                    ],
                  ),
                );
              },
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

  Widget _buildHistoryCard(
    BuildContext context,
    Map<String, dynamic> record,
  ) {
    final status = record['status']?.toString() ?? 'pending';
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

    final (pillText, pillBg, pillFg, hoursDisplay) = switch (status) {
      'confirmed' => (
          'Confirmed',
          const Color(0xFFDCFCE7),
          const Color(0xFF15803D),
          '${hours.toStringAsFixed(2)} hrs',
        ),
      'pending' => (
          'Pending',
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309),
          '—',
        ),
      'rejected' => (
          'Rejected',
          const Color(0xFFFEE2E2),
          const Color(0xFFDC2626),
          '0.00 hrs',
        ),
      _ => (
          'Absent',
          const Color(0xFFF1F5F9),
          const Color(0xFF475569),
          '—',
        ),
    };

    final subtitle = status == 'absent' || checkinStr == null
        ? '$dateStr · No check-in recorded'
        : (checkoutStr != null
            ? '$dateStr · $checkinStr – $checkoutStr'
            : '$dateStr · Checked in $checkinStr');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _darkHeading,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  hoursDisplay,
                  style: const TextStyle(
                    color: _primaryBlue,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3.5,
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
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
