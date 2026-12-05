import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
import '../guide/guide_screen.dart';
import 'community_widgets.dart';
import 'emergency_directory_screen.dart';
import 'evacuation_centers_screen.dart';
import 'preparedness_tips_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _darkHeading = Color(0xFF0F172A);
  static const _redAlert = Color(0xFFDC2626);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<CommunityController>();
      if (controller.items.isEmpty && !controller.isLoadingItems) {
        controller.loadAll();
      }
    });
  }

  String _formatPublishedTime(BuildContext context, Map<String, dynamic> item) {
    final raw =
        item['published_at'] ?? item['created_at'] ?? item['updated_at'];
    final dt = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (dt == null) return 'Published';

    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 10 && !diff.isNegative) {
      return 'Just now';
    }

    final loc = MaterialLocalizations.of(context);
    final timeStr = loc.formatTimeOfDay(TimeOfDay.fromDateTime(dt));

    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(dt.year, dt.month, dt.day);
    final dayDiff = today.difference(itemDay).inDays;

    if (dayDiff == 0) return 'Today · $timeStr · Published';
    if (dayDiff == 1) return 'Yesterday · $timeStr · Published';
    return '${loc.formatMediumDate(dt)} · $timeStr';
  }

  void _showItemDetail(BuildContext context, Map<String, dynamic> item) {
    final type = item['type']?.toString() ?? 'announcement';
    final isAlert = type == 'emergency_alert';
    final isAdvisory = type == 'advisory';
    final badgeLabel = isAlert
        ? 'EMERGENCY ALERT'
        : isAdvisory
            ? 'ADVISORY'
            : 'ANNOUNCEMENT';
    final badgeBg = isAlert
        ? _redAlert
        : isAdvisory
            ? const Color(0xFFFFFBEB)
            : const Color(0xFFEFF6FF);
    final badgeFg = isAlert
        ? Colors.white
        : isAdvisory
            ? const Color(0xFFD97706)
            : _primaryBlue;

    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                item['title']?.toString() ?? 'Community Update',
                style: const TextStyle(
                  color: _darkHeading,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatPublishedTime(context, item),
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item['body']?.toString() ?? '',
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: isAlert ? _redAlert : _primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Close',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openCenters() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EvacuationCentersScreen()),
    );
  }

  void _openDirectory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EmergencyDirectoryScreen()),
    );
  }

  void _openTips() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PreparednessTipsScreen()),
    );
  }

  void _openGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GuideScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CommunityController>();
    final alerts = controller.emergencyAlerts;
    final announcements = controller.announcements;
    final advisories = controller.advisories;
    final hasAnyItems = controller.publishedItems.isNotEmpty;

    final centersCount = controller.evacuationCenters.length;
    final contactsCount = controller.emergencyContacts.length;
    final centersSubtitle = centersCount > 0
        ? '$centersCount designated sites · Open'
        : 'Safe sites in Santolan';
    final contactsSubtitle = contactsCount > 0
        ? '$contactsCount verified 24/7 hotlines'
        : 'Verified 24/7 hotlines';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const CommunityHeader(
              title: 'Community',
              subtitle: 'Stay informed. Stay prepared in Santolan.',
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.loadAll,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                  children: [
                    if (controller.isLoadingItems && !hasAnyItems) ...[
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
                      const CommunityListSkeleton(count: 3),
                    ] else if (controller.itemsError != null && !hasAnyItems)
                      CommunityErrorState(
                        message: controller.itemsError!,
                        onRetry: controller.loadAll,
                      )
                    else ...[
                      // 1. EMERGENCY ALERTS (newest first, red badge — Figma 470:106)
                      if (alerts.isNotEmpty) ...[
                        ...alerts.map(
                          (alert) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _buildEmergencyAlertCard(context, alert),
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],

                      // Quick Community Sections Strip (Figma 470:113)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            _buildStripItem('Alerts', selected: true),
                            _buildStripItem(
                              'Evacuation',
                              onTap: _openCenters,
                            ),
                            _buildStripItem(
                              'Directory',
                              onTap: _openDirectory,
                            ),
                            _buildStripItem(
                              'Tips',
                              onTap: _openTips,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 2x2 COMMUNITY SECTIONS GRID (Figma 470:122-151)
                      const Text(
                        'COMMUNITY SECTIONS',
                        style: TextStyle(
                          color: _primaryBlue,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSectionCard(
                              icon: Icons.location_on_outlined,
                              iconBg: const Color(0xFFEFF6FF),
                              iconColor: _primaryBlue,
                              title: 'Evacuation Centers',
                              subtitle: centersSubtitle,
                              onTap: _openCenters,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSectionCard(
                              icon: Icons.call_outlined,
                              iconBg: const Color(0xFFFEF2F2),
                              iconColor: _redAlert,
                              title: 'Emergency Directory',
                              subtitle: contactsSubtitle,
                              onTap: _openDirectory,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSectionCard(
                              icon: Icons.verified_user_outlined,
                              iconBg: const Color(0xFFFFFBEB),
                              iconColor: const Color(0xFFD97706),
                              title: 'Preparedness Tips',
                              subtitle: 'Before, during & after',
                              onTap: _openTips,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSectionCard(
                              icon: Icons.smart_toy_outlined,
                              iconBg: const Color(0xFFEFF6FF),
                              iconColor: _primaryBlue,
                              customIcon: const ChatbotMascotIcon(size: 36),
                              title: 'Disaster Guide',
                              subtitle: 'AI assistant & checklists',
                              onTap: _openGuide,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 2. ANNOUNCEMENTS & ADVISORIES (newest first — Figma 470:152)
                      if (!hasAnyItems)
                        const CommunityEmptyState(
                          icon: Icons.campaign_outlined,
                          title: 'No community updates yet',
                          subtitle:
                              'Announcements, advisories, and alerts from Barangay Santolan BDRRMC will appear here.',
                        )
                      else ...[
                        if (announcements.isNotEmpty) ...[
                          const Text(
                            'ANNOUNCEMENTS',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...announcements.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildFeedItemCard(
                                context,
                                item: item,
                                badge: 'ANNOUNCEMENT',
                                badgeBg: const Color(0xFFEFF6FF),
                                badgeFg: _primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        if (advisories.isNotEmpty) ...[
                          const Text(
                            'ADVISORIES',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...advisories.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildFeedItemCard(
                                context,
                                item: item,
                                badge: 'ADVISORY',
                                badgeBg: const Color(0xFFFFFBEB),
                                badgeFg: const Color(0xFFD97706),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ],

                      // Emergency Hotline 24/7 Banner (Figma 470:163)
                      const SizedBox(height: 4),
                      const EmergencyHotlineBanner(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyAlertCard(
    BuildContext context,
    Map<String, dynamic> alert,
  ) {
    final title = alert['title']?.toString() ?? 'Emergency Alert';
    final body = alert['body']?.toString() ?? '';

    return Material(
      color: const Color(0xFFFEF2F2),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showItemDetail(context, alert),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFCA5A5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _redAlert,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'EMERGENCY ALERT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _formatPublishedTime(context, alert),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _redAlert,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: const TextStyle(
                  color: _darkHeading,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              if (body.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStripItem(
    String label, {
    bool selected = false,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? _primaryBlue : AppColors.secondaryText,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    Widget? customIcon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (customIcon != null)
                customIcon
              else
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: _darkHeading,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedItemCard(
    BuildContext context, {
    required Map<String, dynamic> item,
    required String badge,
    required Color badgeBg,
    required Color badgeFg,
  }) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showItemDetail(context, item),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item['title']?.toString() ?? '',
                style: const TextStyle(
                  color: _darkHeading,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatPublishedTime(context, item),
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
