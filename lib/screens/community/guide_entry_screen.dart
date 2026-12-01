import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
import 'community_widgets.dart';
import 'emergency_directory_screen.dart';
import 'evacuation_centers_screen.dart';
import 'preparedness_tips_screen.dart';

/// E-Sagip Disaster Guide entry screen (Figma 470:497).
/// Presents topic cards that open Preparedness Tips and offline guides,
/// with a note that the interactive AI chatbot comes in a later phase.
class GuideEntryScreen extends StatelessWidget {
  const GuideEntryScreen({super.key});

  static const _royalBlue = Color(0xFF1E40AF);
  static const _primaryBlue = Color(0xFF2563EB);
  static const _darkHeading = Color(0xFF0F172A);
  static const _mutedIcon = Color(0xFF94A3B8);

  void _openTips(BuildContext context, {String filter = 'All'}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PreparednessTipsScreen(initialFilter: filter),
      ),
    );
  }

  void _showChatbotComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'E-Sagip AI Guide Chat is coming in a later phase. Browse the topic cards below for verified guidance.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                const CommunityHeader(
                  title: 'Disaster Guide',
                  subtitle: 'Quick safety guidance & E-Sagip AI Assistant.',
                  showBack: true,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                    children: [
                      // E-Sagip Assistant Entry Hero (Figma 470:512)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: _royalBlue,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: _royalBlue.withValues(alpha: 0.24),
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
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.smart_toy_outlined,
                                    color: _royalBlue,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'E-SAGIP ASSISTANT · COMING SOON',
                                        style: TextStyle(
                                          color: Color(0xFFBFD9FF),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Need disaster help right now?',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Interactive AI chatbot assistance in English and Filipino is coming soon. In the meantime, tap any topic below to view verified Santolan BDRRMC checklists.',
                              style: TextStyle(
                                color: Color(0xFFDBEBFF),
                                fontSize: 11.5,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => _showChatbotComingSoon(context),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 11),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.smart_toy_outlined,
                                          size: 16,
                                          color: _royalBlue,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'E-Sagip Guide Chat (Coming Soon)',
                                          style: TextStyle(
                                            color: _royalBlue,
                                            fontSize: 12,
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
                      ),
                      const SizedBox(height: 16),

                      // QUICK QUESTIONS / TOPIC CARDS (Figma 470:527)
                      const Text(
                        'QUICK TOPICS & QUESTIONS',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildTopicQuestionCard(
                        question:
                            'Saan ang pinakamalapit na evacuation center sa Santolan?',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EvacuationCentersScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildTopicQuestionCard(
                        question:
                            'What should I pack in my 72-hour emergency go-bag?',
                        onTap: () => _openTips(context, filter: 'Before'),
                      ),
                      const SizedBox(height: 8),
                      _buildTopicQuestionCard(
                        question:
                            'What should I do when Marikina River flood warning turns Orange?',
                        onTap: () => _openTips(context, filter: 'Flood'),
                      ),
                      const SizedBox(height: 8),
                      _buildTopicQuestionCard(
                        question:
                            'Ano ang 24/7 hotline ng Barangay Santolan BDRRMC?',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EmergencyDirectoryScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // BROWSE OFFLINE GUIDES (Figma 470:540)
                      const Text(
                        'BROWSE OFFLINE GUIDES',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildGuideCard(
                        icon: Icons.location_on_outlined,
                        iconBg: const Color(0xFFEFF6FF),
                        iconColor: _primaryBlue,
                        title: 'Evacuation Centers & Routes',
                        subtitle:
                            'Santolan Elementary, Covered Court, Multipurpose Hall',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EvacuationCentersScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildGuideCard(
                        icon: Icons.menu_book_outlined,
                        iconBg: const Color(0xFFFFFBEB),
                        iconColor: const Color(0xFFD97706),
                        title: 'Preparedness & Recovery Checklists',
                        subtitle:
                            'Before, During & After Typhoon, Flood & Earthquake',
                        onTap: () => _openTips(context),
                      ),
                      const SizedBox(height: 8),
                      _buildGuideCard(
                        icon: Icons.call_outlined,
                        iconBg: const Color(0xFFFEF2F2),
                        iconColor: const Color(0xFFDC2626),
                        title: 'Emergency Hotlines Directory',
                        subtitle:
                            'One-tap calling for BDRRMC, Pasig C3, BFP & PNP',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EmergencyDirectoryScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      const EmergencyHotlineBanner(),
                    ],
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

  Widget _buildTopicQuestionCard({
    required String question,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  question,
                  style: const TextStyle(
                    color: _darkHeading,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _primaryBlue,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuideCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _darkHeading,
                        fontSize: 12.5,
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
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _mutedIcon,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
