import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
import '../guide/guide_screen.dart';
import 'community_map_screen.dart';
import 'community_widgets.dart';
import 'emergency_directory_screen.dart';
import 'evacuation_centers_screen.dart';
import 'field_reports_screen.dart';
import 'preparedness_tips_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static Color get _darkHeading => AppColors.darkHeading;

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
    final isAdvisory = type == 'advisory';
    final badgeLabel = isAdvisory ? 'ADVISORY' : 'ANNOUNCEMENT';
    final badgeBg =
        isAdvisory ? AppColors.softAmberBg : AppColors.softBlueBg;
    final badgeFg = isAdvisory ? const Color(0xFFB45309) : _primaryBlue;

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
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatPublishedTime(context, item),
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item['body']?.toString() ?? '',
                style: TextStyle(
                  color: AppColors.primaryText,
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
                    backgroundColor: _primaryBlue,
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

  void _openMap() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CommunityMapScreen()),
    );
  }

  void _openFieldReports() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FieldReportsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final controller = context.watch<CommunityController>();
    final announcements = controller.announcements;
    final advisories = controller.advisories;
    final hasAnyItems = announcements.isNotEmpty || advisories.isNotEmpty;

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
                    if (controller.isLoadingItems && !hasAnyItems)
                      const CommunityHubSkeleton()
                    else if (controller.itemsError != null && !hasAnyItems)
                      CommunityErrorState(
                        message: controller.itemsError!,
                        onRetry: controller.loadAll,
                      )
                    else ...[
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
                              iconBg: AppColors.softBlueBg,
                              iconColor: AppColors.softBlueFg,
                              title: 'Evacuation Centers',
                              subtitle: centersSubtitle,
                              onTap: _openCenters,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSectionCard(
                              icon: Icons.call_outlined,
                              iconBg: AppColors.softRedBg,
                              iconColor: AppColors.softRedText,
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
                              iconBg: AppColors.softAmberBg,
                              iconColor: AppColors.softAmberText,
                              title: 'Preparedness Tips',
                              subtitle: 'Before, during & after',
                              onTap: _openTips,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSectionCard(
                              icon: Icons.smart_toy_outlined,
                              iconBg: AppColors.softBlueBg,
                              iconColor: AppColors.softBlueFg,
                              customIcon: const ChatbotMascotIcon(size: 36),
                              title: 'Disaster Guide',
                              subtitle: 'AI assistant & checklists',
                              onTap: _openGuide,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSectionCard(
                              icon: Icons.map_outlined,
                              iconBg: AppColors.softGreenBg,
                              iconColor: AppColors.softGreenText,
                              title: 'Live Santolan Map',
                              subtitle: 'Ops, hazards & evac pins',
                              onTap: _openMap,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSectionCard(
                              icon: Icons.report_problem_outlined,
                              iconBg: AppColors.softOrangeBg,
                              iconColor: AppColors.softOrangeText,
                              title: 'Rehab Reporter',
                              subtitle: 'Lingering hazards & upvotes',
                              onTap: _openFieldReports,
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
                              'Announcements and advisories from Barangay Santolan BDRRMC will appear here.',
                        )
                      else ...[
                        if (announcements.isNotEmpty) ...[
                          Text(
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
                                badgeBg: AppColors.softBlueBg,
                                badgeFg: AppColors.softBlueFg,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        if (advisories.isNotEmpty) ...[
                          Text(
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
                                badgeBg: AppColors.softAmberBg,
                                badgeFg: AppColors.softAmberText,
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
                style: TextStyle(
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
                style: TextStyle(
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
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatPublishedTime(context, item),
                style: TextStyle(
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
