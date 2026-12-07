import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
import '../../widgets/server_wakeup_banner.dart';
import 'community_widgets.dart';

class EmergencyDirectoryScreen extends StatefulWidget {
  const EmergencyDirectoryScreen({super.key});

  @override
  State<EmergencyDirectoryScreen> createState() =>
      _EmergencyDirectoryScreenState();
}

class _EmergencyDirectoryScreenState extends State<EmergencyDirectoryScreen> {
  static const _darkHeading = Color(0xFF0F172A);
  static const _redPrimary = Color(0xFFDC2626);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<CommunityController>();
      if (controller.emergencyContacts.isEmpty && !controller.isLoadingContacts) {
        controller.loadEmergencyContacts();
      }
    });
  }

  (Color bg, Color fg) _categoryColors(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('rescue') || lower.contains('emergency')) {
      return (const Color(0xFFFEF2F2), const Color(0xFFDC2626));
    }
    if (lower.contains('medical') || lower.contains('health')) {
      return (const Color(0xFFF0FDF4), const Color(0xFF16A34A));
    }
    if (lower.contains('fire')) {
      return (const Color(0xFFFFFBEB), const Color(0xFFD97706));
    }
    if (lower.contains('police') || lower.contains('peace')) {
      return (const Color(0xFFF5F3FF), const Color(0xFF7C3AED));
    }
    return (const Color(0xFFEFF6FF), const Color(0xFF2563EB));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CommunityController>();
    final contacts = controller.emergencyContacts;

    Map<String, dynamic>? primaryContact;
    final agencyContacts = <Map<String, dynamic>>[];

    for (final c in contacts) {
      if (primaryContact == null && c['is_primary'] == true) {
        primaryContact = c;
      } else {
        agencyContacts.add(c);
      }
    }

    if (primaryContact == null && contacts.isNotEmpty) {
      primaryContact = contacts.first;
      agencyContacts.removeAt(0);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                const CommunityHeader(
                  title: 'Emergency Directory',
                  subtitle: 'Verified 24/7 Barangay Santolan & Pasig hotlines.',
                  showBack: true,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: controller.loadEmergencyContacts,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                      children: [
                        if (controller.isLoadingContacts && contacts.isEmpty)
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
                        else if (controller.contactsError != null &&
                            contacts.isEmpty)
                          CommunityErrorState(
                            message: controller.contactsError!,
                            onRetry: controller.loadEmergencyContacts,
                          )
                        else if (contacts.isEmpty)
                          const CommunityEmptyState(
                            icon: Icons.contact_phone_outlined,
                            title: 'No emergency contacts available',
                            subtitle:
                                'Pull down to refresh or tap 911 in the header for immediate emergency assistance.',
                          )
                        else ...[
                          if (primaryContact != null) ...[
                            _buildHeroContactCard(primaryContact),
                            const SizedBox(height: 14),
                          ],
                          const Text(
                            'VERIFIED RESPONSE AGENCIES',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (agencyContacts.isEmpty && primaryContact != null)
                            _buildAgencyCard(primaryContact)
                          else
                            ...agencyContacts.map(
                              (contact) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _buildAgencyCard(contact),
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

  Widget _buildHeroContactCard(Map<String, dynamic> contact) {
    final name = contact['name']?.toString() ?? 'Santolan BDRRMC Hotline';
    final phone = contact['phone_number']?.toString() ?? '(02) 8645-1098';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _redPrimary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _redPrimary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'IMMEDIATE RESPONSE · 1-TAP CALL',
                      style: TextStyle(
                        color: Color(0xFFFFE0E0),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '24/7',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => launchPhoneCall(context, phone),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.call_rounded,
                        size: 16,
                        color: _redPrimary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Call $phone Now',
                        style: const TextStyle(
                          color: _redPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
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
    );
  }

  Widget _buildAgencyCard(Map<String, dynamic> contact) {
    final name = contact['name']?.toString() ?? 'Emergency Contact';
    final phone = contact['phone_number']?.toString() ?? '';
    final category =
        (contact['category']?.toString().trim().isNotEmpty ?? false)
            ? contact['category'].toString().trim().toUpperCase()
            : 'HOTLINE';
    final hours = contact['hours']?.toString().trim() ?? '';
    final subtitle = hours.isNotEmpty ? '$phone · $hours' : phone;
    final (badgeBg, badgeFg) = _categoryColors(category);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    category,
                    style: TextStyle(
                      color: badgeFg,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: const TextStyle(
                    color: _darkHeading,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: phone.isEmpty ? null : () => launchPhoneCall(context, phone),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.call_rounded, size: 14, color: _redPrimary),
                    SizedBox(width: 5),
                    Text(
                      'Call',
                      style: TextStyle(
                        color: _redPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
