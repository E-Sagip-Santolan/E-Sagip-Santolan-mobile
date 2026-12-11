import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/attendance_controller.dart';
import '../data/auth_controller.dart';
import '../data/notifications_controller.dart';
import '../data/operations_controller.dart';
import '../data/volunteer_services_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/operation_card.dart';
import '../widgets/skeleton_loader.dart';
import 'attendance/attendance_screen.dart';
import 'attendance/participation_history_screen.dart';
import 'notifications/notifications_screen.dart';
import 'operations/operation_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateToTab;

  const HomeScreen({
    super.key,
    this.onNavigateToTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _logoAsset = 'assets/images/e-sagip_logo.png';
  static const _primaryBlue = Color(0xFF2563EB);
  static Color get _darkHeading => AppColors.darkHeading;
  static const _navyCard = Color(0xFF172C59);

  final VolunteerServicesRepository _volunteerServices =
      VolunteerServicesRepository();
  Map<String, dynamic>? _readinessSummary;

  Future<void> _loadReadinessSummary() async {
    try {
      final summary = await _volunteerServices.fetchReadinessSummary();
      if (!mounted || summary.isEmpty) return;
      setState(() => _readinessSummary = summary);
    } catch (_) {
      // Non-fatal: keep home usable even if offline or weather API unavailable
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final opsController = context.read<OperationsController>();
      final attendanceController = context.read<AttendanceController>();
      if (opsController.operations.isEmpty) {
        opsController.loadOperations();
      }
      if (opsController.myTasks.isEmpty) {
        opsController.loadMyTasks();
      }
      if (attendanceController.records.isEmpty) {
        attendanceController.loadHistory();
      }
      _readNotificationsController()?.loadNotifications(silent: true);
      _loadReadinessSummary();
    });
  }

  NotificationsController? _readNotificationsController() {
    try {
      return context.read<NotificationsController>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  NotificationsController? _watchNotificationsController() {
    try {
      return context.watch<NotificationsController>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  String _firstName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Volunteer';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String _initials(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'V';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _formatAvailability(String? value) {
    return switch (value) {
      'available' => 'Available',
      'on_operation' => 'On Operation',
      'unavailable' => 'Unavailable',
      _ => 'Active',
    };
  }

  Future<void> _refresh() async {
    final controller = context.read<OperationsController>();
    final attendance = context.read<AttendanceController>();
    final notifications = _readNotificationsController();
    await Future.wait([
      controller.loadOperations(),
      controller.loadMyTasks(),
      attendance.loadHistory(),
      if (notifications != null) notifications.loadNotifications(silent: true),
      _loadReadinessSummary(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final authController = context.watch<AuthController>();
    final opsController = context.watch<OperationsController>();
    final attendanceController = context.watch<AttendanceController>();
    final notificationsController = _watchNotificationsController();
    final unreadNotifications = notificationsController?.unreadCount ?? 0;
    final confirmedCount = attendanceController.records
        .where((r) => r['status'] == 'confirmed')
        .length;
    final user = authController.user ?? {};
    final fullName = user['name']?.toString() ?? 'Volunteer';
    final firstName = _firstName(fullName);
    final initials = _initials(fullName);
    final availability = _formatAvailability(user['availability']?.toString());

    final featuredOperation =
        opsController.operations.isNotEmpty ? opsController.operations.first : null;
    final recentTasks = opsController.myTasks.take(2).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _buildHeader(firstName, initials, unreadNotifications),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 92),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_readinessSummary != null) ...[
                    _buildWeatherReadinessCard(_readinessSummary!),
                    const SizedBox(height: 18),
                  ],

                  // CURRENT RESPONSE / Active operations
                  Text(
                    'CURRENT RESPONSE',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Active operations',
                          style: TextStyle(
                            color: _darkHeading,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onNavigateToTab?.call(1),
                        style: TextButton.styleFrom(
                          foregroundColor: _primaryBlue,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(44, 44),
                        ),
                        child: const Text(
                          'See all',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (opsController.isLoading && featuredOperation == null)
                    const OperationCardSkeleton()
                  else if (featuredOperation != null)
                    OperationCard(operation: featuredOperation)
                  else
                    _buildEmptyOperationCard(),

                  const SizedBox(height: 24),

                  // Quick actions
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Quick actions',
                          style: TextStyle(
                            color: _darkHeading,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildQuickAction(
                          icon: Icons.search_rounded,
                          title: 'Find operations',
                          subtitle: 'Browse open drives',
                          onTap: () => widget.onNavigateToTab?.call(1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildQuickAction(
                          icon: Icons.vpn_key_outlined,
                          title: 'Enter duty code',
                          subtitle: 'Check in on site',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AttendanceScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildQuickAction(
                          icon: Icons.campaign_outlined,
                          title: 'Community',
                          subtitle: 'Announcements & advisories',
                          onTap: () => widget.onNavigateToTab?.call(3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildQuickAction(
                          icon: Icons.history_rounded,
                          title: 'Volunteer history',
                          subtitle: 'Hours & records',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const ParticipationHistoryScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Impact / Summary card
                  _buildImpactCard(
                    totalHours: attendanceController.totalHours,
                    confirmedOperations: confirmedCount,
                    availability: availability,
                  ),
                  const SizedBox(height: 24),

                  // Recent activity / Signed up tasks
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recent activity',
                          style: TextStyle(
                            color: _darkHeading,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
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
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(44, 44),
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
                  const SizedBox(height: 10),

                  if (opsController.isLoading && recentTasks.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          SkeletonBox(
                            width: 40,
                            height: 40,
                            shape: BoxShape.circle,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBox(
                                  width: 160,
                                  height: 14,
                                  borderRadius: 6,
                                ),
                                SizedBox(height: 6),
                                SkeletonBox(
                                  width: 120,
                                  height: 11,
                                  borderRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (recentTasks.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.softBlueBg,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.volunteer_activism_outlined,
                              size: 20,
                              color: _primaryBlue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ready to volunteer',
                                  style: TextStyle(
                                    color: _darkHeading,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Operations you sign up for will appear here.',
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...recentTasks.map((task) => _buildActivityTile(context, task)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherReadinessCard(Map<String, dynamic> summary) {
    final weather = summary['seasonal_weather'] is Map
        ? Map<String, dynamic>.from(summary['seasonal_weather'] as Map)
        : const <String, dynamic>{};
    final current = weather['current'] is Map
        ? Map<String, dynamic>.from(weather['current'] as Map)
        : const <String, dynamic>{};
    final tempC = (current['temperature_c'] as num?)?.toDouble();
    final precipMm = (current['precipitation_mm'] as num?)?.toDouble();
    final condition = current['condition']?.toString().trim() ?? 'Partly cloudy';
    final readinessLevel =
        weather['readiness_level']?.toString().toLowerCase() ?? 'normal';
    final location =
        weather['location']?.toString() ?? 'Barangay Santolan, Pasig City';
    final planningNote = summary['planning_note']?.toString() ??
        'Weather data is for Barangay Santolan volunteer readiness planning only.';

    final (levelLabel, levelBg, levelFg, weatherIcon) = switch (readinessLevel) {
      'high' || 'elevated' => (
          'Elevated Readiness',
          AppColors.softRedBg,
          AppColors.softRedText,
          Icons.thunderstorm_outlined,
        ),
      'moderate' => (
          'Moderate Readiness',
          AppColors.softAmberBg,
          AppColors.softAmberText,
          Icons.umbrella_outlined,
        ),
      _ => (
          'Normal Readiness',
          AppColors.softGreenBg,
          AppColors.softGreenText,
          Icons.wb_sunny_outlined,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  weatherIcon,
                  size: 22,
                  color: AppColors.softBlueFg,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tempC != null
                          ? '${tempC.toStringAsFixed(1)}°C · $condition'
                          : condition,
                      style: TextStyle(
                        color: _darkHeading,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: levelBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  levelLabel,
                  style: TextStyle(
                    color: levelFg,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (precipMm != null) ...[
            const SizedBox(height: 8),
            Text(
              'Precipitation: ${precipMm.toStringAsFixed(1)} mm · Source: Open-Meteo',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            planningNote,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    String firstName,
    String initials,
    int unreadNotifications,
  ) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2563EB), Color(0xFF3B82F6), Color(0xFF60A5FA)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -20,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 24,
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          _logoAsset,
                          width: 34,
                          height: 34,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xFF003B36),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.volunteer_activism,
                              size: 18,
                              color: AppColors.accentOrange,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'E-Sagip',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Tooltip(
                        message: unreadNotifications > 0
                            ? '$unreadNotifications unread notifications'
                            : 'Notifications',
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const NotificationsScreen(),
                                ),
                              );
                            },
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  const Icon(
                                    Icons.notifications_outlined,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                  if (unreadNotifications > 0)
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444),
                                          borderRadius:
                                              BorderRadius.circular(99),
                                          border: Border.all(
                                            color: const Color(0xFF2563EB),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Text(
                                          unreadNotifications > 99
                                              ? '99+'
                                              : '$unreadNotifications',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            height: 1.1,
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
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'Mabuhay, $firstName!',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => widget.onNavigateToTab?.call(4),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.softAmberBg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.65),
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              initials,
                              style: TextStyle(
                                color: AppColors.softAmberText,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyOperationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 36,
            color: AppColors.secondaryText,
          ),
          SizedBox(height: 8),
          Text(
            'No active operations right now',
            style: TextStyle(
              color: _darkHeading,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Pull down to refresh or check back soon.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            splashColor: _primaryBlue.withValues(alpha: 0.10),
            highlightColor: _primaryBlue.withValues(alpha: 0.05),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.softBlueBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, size: 20, color: AppColors.softBlueFg),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: Color(0xFF94A3B8),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _darkHeading,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImpactCard({
    required double totalHours,
    required int confirmedOperations,
    required String availability,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _navyCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _navyCard.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR IMPACT',
                  style: TextStyle(
                    color: Color(0xFF93C5FD),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${totalHours.toStringAsFixed(2)} hours',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$confirmedOperations ${confirmedOperations == 1 ? 'operation' : 'operations'} completed',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                const Text(
                  'STATUS',
                  style: TextStyle(
                    color: Color(0xFF93C5FD),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  availability,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTile(
    BuildContext context,
    Map<String, dynamic> task,
  ) {
    final startsAt = DateTime.tryParse(task['starts_at']?.toString() ?? '');
    final dateText = startsAt != null
        ? MaterialLocalizations.of(context).formatMediumDate(startsAt.toLocal())
        : 'Upcoming';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OperationDetailScreen(
                operationId: task['id'] as int,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.softGreenBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task['title']?.toString() ?? '',
                      style: TextStyle(
                        color: _darkHeading,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task['location']?.toString() ?? '',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$dateText · Signed up',
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
