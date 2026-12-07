import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
import '../../widgets/server_wakeup_banner.dart';
import 'community_widgets.dart';

class EvacuationCentersScreen extends StatefulWidget {
  const EvacuationCentersScreen({super.key});

  @override
  State<EvacuationCentersScreen> createState() =>
      _EvacuationCentersScreenState();
}

class _EvacuationCentersScreenState extends State<EvacuationCentersScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _darkHeading = Color(0xFF0F172A);

  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<CommunityController>();
      if (controller.evacuationCenters.isEmpty && !controller.isLoadingCenters) {
        controller.loadEvacuationCenters();
      }
    });
  }

  String _statusOf(Map<String, dynamic> center) {
    final explicit = center['status']?.toString().trim().toLowerCase() ?? '';
    if (explicit == 'open' || explicit == 'standby' || explicit == 'full') {
      return explicit;
    }
    final notes = center['notes']?.toString().toLowerCase() ?? '';
    if (notes.contains('standby') || notes.contains('priority')) {
      return 'standby';
    }
    return 'open';
  }

  void _showCenterDetails(Map<String, dynamic> center) {
    final name = center['name']?.toString() ?? 'Evacuation Center';
    final address = center['address']?.toString() ?? '';
    final notes = center['notes']?.toString() ?? '';
    final capacity = center['capacity_summary']?.toString() ?? '';
    final phone = center['phone_number']?.toString() ?? '';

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
              const Text(
                'EVACUATION CENTER DETAILS',
                style: TextStyle(
                  color: _primaryBlue,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                style: const TextStyle(
                  color: _darkHeading,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: _primaryBlue,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      address.isEmpty ? 'Barangay Santolan, Pasig City' : address,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              if (capacity.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  capacity,
                  style: const TextStyle(
                    color: _primaryBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  notes,
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primaryBlue,
                        side: const BorderSide(color: Color(0xFFBFDBFE)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: '$name, $address'),
                        );
                        Navigator.pop(context);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text('Address copied: $address')),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text(
                        'Copy Address',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          launchPhoneCall(this.context, phone);
                        },
                        icon: const Icon(Icons.call_rounded, size: 15),
                        label: const Text(
                          'Call Site',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CommunityController>();
    final allCenters = controller.evacuationCenters;
    final openCount = allCenters.where((c) => _statusOf(c) == 'open').length;
    final standbyCount =
        allCenters.where((c) => _statusOf(c) == 'standby').length;

    final filtered = switch (_selectedFilter) {
      'open' => allCenters.where((c) => _statusOf(c) == 'open').toList(),
      'standby' => allCenters.where((c) => _statusOf(c) == 'standby').toList(),
      _ => allCenters,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                const CommunityHeader(
                  title: 'Evacuation Centers',
                  subtitle: 'Designated safe sites in Barangay Santolan.',
                  showBack: true,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: controller.loadEvacuationCenters,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                      children: [
                        if (controller.isLoadingCenters && allCenters.isEmpty)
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
                              const CommunityListSkeleton(count: 3),
                            ],
                          )
                        else if (controller.centersError != null &&
                            allCenters.isEmpty)
                          CommunityErrorState(
                            message: controller.centersError!,
                            onRetry: controller.loadEvacuationCenters,
                          )
                        else if (allCenters.isEmpty)
                          const CommunityEmptyState(
                            icon: Icons.location_off_outlined,
                            title: 'No evacuation centers listed',
                            subtitle:
                                'Pull down to refresh for updated Barangay Santolan evacuation sites.',
                          )
                        else ...[
                          // Filter pills matching Figma 470:206
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildFilterPill(
                                  id: 'all',
                                  label: 'All Sites (${allCenters.length})',
                                  bg: const Color(0xFFEFF6FF),
                                  fg: _primaryBlue,
                                ),
                                const SizedBox(width: 8),
                                _buildFilterPill(
                                  id: 'open',
                                  label: 'Open ($openCount)',
                                  bg: const Color(0xFFF0FDF4),
                                  fg: const Color(0xFF16A34A),
                                ),
                                const SizedBox(width: 8),
                                _buildFilterPill(
                                  id: 'standby',
                                  label: 'Standby ($standbyCount)',
                                  bg: const Color(0xFFFFFBEB),
                                  fg: const Color(0xFFD97706),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          if (filtered.isEmpty)
                            const CommunityEmptyState(
                              icon: Icons.filter_list_off_rounded,
                              title: 'No sites match this status',
                              subtitle: 'Try selecting All Sites above.',
                            )
                          else
                            ...filtered.map(
                              (center) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildCenterCard(center),
                              ),
                            ),

                          const SizedBox(height: 4),
                          const EmergencyHotlineBanner(),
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

  Widget _buildFilterPill({
    required String id,
    required String label,
    required Color bg,
    required Color fg,
  }) {
    final selected = _selectedFilter == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? _primaryBlue : bg,
          borderRadius: BorderRadius.circular(999),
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
    );
  }

  Widget _buildCenterCard(Map<String, dynamic> center) {
    final name = center['name']?.toString() ?? 'Evacuation Center';
    final address = center['address']?.toString() ?? '';
    final notes = center['notes']?.toString() ?? '';
    final capacity = center['capacity_summary']?.toString() ?? '';
    final phone = center['phone_number']?.toString() ?? '';
    final status = _statusOf(center);
    final isStandby = status == 'standby';

    final badgeBg =
        isStandby ? const Color(0xFFFFFBEB) : const Color(0xFFF0FDF4);
    final badgeFg =
        isStandby ? const Color(0xFFD97706) : const Color(0xFF16A34A);
    final badgeLabel = isStandby ? 'STANDBY' : 'OPEN';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: _primaryBlue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: _darkHeading,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (address.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        address,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
            ],
          ),
          if (capacity.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              capacity,
              style: const TextStyle(
                color: _primaryBlue,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              notes,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Material(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _showCenterDetails(center),
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.near_me_outlined,
                            size: 14,
                            color: _primaryBlue,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'View Details',
                            style: TextStyle(
                              color: _primaryBlue,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (phone.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Material(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => launchPhoneCall(context, phone),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.call_outlined,
                              size: 14,
                              color: _darkHeading,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                phone,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _darkHeading,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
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
            ],
          ),
        ],
      ),
    );
  }
}
