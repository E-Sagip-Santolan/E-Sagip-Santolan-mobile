import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
import '../../widgets/server_wakeup_banner.dart';
import 'community_widgets.dart';

class PreparednessTipsScreen extends StatefulWidget {
  final String initialFilter;

  const PreparednessTipsScreen({
    super.key,
    this.initialFilter = 'All',
  });

  @override
  State<PreparednessTipsScreen> createState() => _PreparednessTipsScreenState();
}

class _PreparednessTipsScreenState extends State<PreparednessTipsScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _darkHeading = Color(0xFF0F172A);

  late String _selectedFilter;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<CommunityController>();
      if (controller.tips.isEmpty && !controller.isLoadingTips) {
        controller.loadTips();
      }
    });
  }

  String _badgeLabel(Map<String, dynamic> tip) {
    final badge = tip['badge']?.toString().trim() ?? '';
    if (badge.isNotEmpty) return badge.toUpperCase();
    final source = tip['source']?.toString().trim() ?? '';
    if (source.isNotEmpty) return source.toUpperCase();
    return 'PREPAREDNESS TIP';
  }

  (Color bg, Color fg) _badgeColors(Map<String, dynamic> tip) {
    final badge = _badgeLabel(tip).toLowerCase();
    if (badge.contains('earthquake') || badge.contains('alert')) {
      return (const Color(0xFFFEF2F2), const Color(0xFFDC2626));
    }
    if (badge.contains('during') || badge.contains('flood')) {
      return (const Color(0xFFFFFBEB), const Color(0xFFD97706));
    }
    if (badge.contains('after') || badge.contains('recovery')) {
      return (const Color(0xFFF0FDF4), const Color(0xFF16A34A));
    }
    return (const Color(0xFFEFF6FF), _primaryBlue);
  }

  bool _matchesFilter(Map<String, dynamic> tip, String filter) {
    if (filter == 'All') return true;
    final needle = filter.toLowerCase();
    final haystack = [
      tip['badge'],
      tip['phase'],
      tip['hazard'],
      tip['title'],
      tip['body'],
      tip['source'],
    ].map((e) => e?.toString().toLowerCase() ?? '').join(' ');
    return haystack.contains(needle);
  }

  List<String> _checklistOf(Map<String, dynamic> tip) {
    final raw = tip['checklist'];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CommunityController>();
    final allTips = controller.tips;
    final filtered =
        allTips.where((tip) => _matchesFilter(tip, _selectedFilter)).toList();

    final filters = [
      ('All', const Color(0xFFEFF6FF), _primaryBlue),
      ('Before', const Color(0xFFEFF6FF), _primaryBlue),
      ('During', const Color(0xFFFFFBEB), const Color(0xFFD97706)),
      ('After', const Color(0xFFF0FDF4), const Color(0xFF16A34A)),
      ('Flood', const Color(0xFFF1F5F9), AppColors.secondaryText),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                const CommunityHeader(
                  title: 'Preparedness Tips',
                  subtitle: 'Actionable safety checklists from Santolan BDRRMC.',
                  showBack: true,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: controller.loadTips,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                      children: [
                        if (controller.isLoadingTips && allTips.isEmpty)
                          Column(
                            children: [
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
                              const CommunityListSkeleton(count: 4),
                            ],
                          )
                        else if (controller.tipsError != null &&
                            allTips.isEmpty)
                          CommunityErrorState(
                            message: controller.tipsError!,
                            onRetry: controller.loadTips,
                          )
                        else if (allTips.isEmpty)
                          const CommunityEmptyState(
                            icon: Icons.verified_user_outlined,
                            title: 'No preparedness tips yet',
                            subtitle:
                                'Pull down to refresh for Barangay Santolan disaster safety checklists.',
                          )
                        else ...[
                          // Filter pills matching Figma 470:418
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: filters.map((entry) {
                                final (label, bg, fg) = entry;
                                final selected = _selectedFilter == label;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _selectedFilter = label),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected ? _primaryBlue : bg,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        label,
                                        style: TextStyle(
                                          color: selected ? Colors.white : fg,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 12),

                          if (filtered.isEmpty)
                            const CommunityEmptyState(
                              icon: Icons.filter_list_off_rounded,
                              title: 'No tips in this category',
                              subtitle: 'Select All to view every preparedness tip.',
                            )
                          else
                            ...filtered.map(
                              (tip) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildTipCard(tip),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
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

  Widget _buildTipCard(Map<String, dynamic> tip) {
    final badge = _badgeLabel(tip);
    final (badgeBg, badgeFg) = _badgeColors(tip);
    final title = tip['title']?.toString() ?? 'Preparedness Tip';
    final body = tip['body']?.toString() ?? '';
    final source = tip['source']?.toString().trim() ?? '';
    final checklist = _checklistOf(tip);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(15),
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
            title,
            style: const TextStyle(
              color: _darkHeading,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              body,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
          if (checklist.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...checklist.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          color: _darkHeading,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (source.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Source: $source',
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
