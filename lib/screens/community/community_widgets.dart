import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/skeleton_loader.dart';

/// Optional override used in widget tests to capture launched `tel:` URIs.
@visibleForTesting
Future<bool> Function(Uri uri)? debugCommunityPhoneLauncher;

/// Strips spaces, parentheses, and dashes while preserving leading `+` and digits.
String sanitizePhoneNumber(String raw) {
  final trimmed = raw.trim();
  final hasLeadingPlus = trimmed.startsWith('+');
  final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  return hasLeadingPlus ? '+$digits' : digits;
}

/// Opens the device dialer with a `tel:` URI via `url_launcher`.
Future<void> launchPhoneCall(BuildContext context, String rawNumber) async {
  final sanitized = sanitizePhoneNumber(rawNumber);
  if (sanitized.isEmpty) return;

  final uri = Uri(scheme: 'tel', path: sanitized);

  try {
    final launched = debugCommunityPhoneLauncher != null
        ? await debugCommunityPhoneLauncher!(uri)
        : await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!launched && context.mounted) {
      await Clipboard.setData(ClipboardData(text: rawNumber.trim()));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to open dialer on this device. Number copied: ${rawNumber.trim()}',
          ),
        ),
      );
    }
  } catch (_) {
    if (!context.mounted) return;
    await Clipboard.setData(ClipboardData(text: rawNumber.trim()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Unable to open dialer. Number copied: ${rawNumber.trim()}',
        ),
      ),
    );
  }
}

/// Always-visible 911 emergency call button in the Community app bar.
class Emergency911Button extends StatelessWidget {
  const Emergency911Button({super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Call 911 Emergency',
      child: Material(
        color: const Color(0xFFDC2626),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => launchPhoneCall(context, '911'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.call_rounded, size: 15, color: Colors.white),
                  SizedBox(width: 5),
                  Text(
                    '911',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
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
}

/// Consistent Phase 5 Community header matching Figma 470:95 / 470:191 / 470:310 / 470:403 / 470:497.
class CommunityHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showBack;

  const CommunityHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBack) ...[
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => Navigator.pop(context),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                            color: Color(0xFF2563EB),
                          ),
                          SizedBox(width: 2),
                          Text(
                            'Community',
                            style: TextStyle(
                              color: Color(0xFF2563EB),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 14,
                  color: AppColors.secondaryText,
                ),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.darkHeading,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (!showBack) ...[
                const NotificationBellButton(),
                const SizedBox(width: 8),
              ],
              const Emergency911Button(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Red 24/7 Emergency Hotline Banner matching Figma 470:163 / 470:282 / 470:570.
/// Reads the primary contact dynamically from [CommunityController.emergencyContacts]
/// and falls back to [fallbackLabel] / [fallbackNumber] when offline or empty.
class EmergencyHotlineBanner extends StatelessWidget {
  final String? label;
  final String? number;

  static const String fallbackLabel = 'BRGY. COMMAND CENTER · 24/7';
  static const String fallbackNumber = '(02) 8551 5409';

  const EmergencyHotlineBanner({
    super.key,
    this.label,
    this.number,
  });

  CommunityController? _maybeCommunity(BuildContext context) {
    try {
      return Provider.of<CommunityController>(context);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = _maybeCommunity(context)?.primaryEmergencyContact;
    final apiName = primary?['name']?.toString().trim() ?? '';
    final apiPhone = primary?['phone_number']?.toString().trim() ?? '';

    final resolvedLabel = label ??
        (apiName.isNotEmpty ? '${apiName.toUpperCase()} · 24/7' : fallbackLabel);
    final resolvedNumber =
        number ?? (apiPhone.isNotEmpty ? apiPhone : fallbackNumber);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFDC2626),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFDC2626).withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.call_outlined,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resolvedLabel,
                  style: const TextStyle(
                    color: Color(0xFFFFE0E0),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  resolvedNumber,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => launchPhoneCall(context, resolvedNumber),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.call_rounded,
                      size: 14,
                      color: Color(0xFFDC2626),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Call Now',
                      style: TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 12,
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

class CommunityListSkeleton extends StatelessWidget {
  final int count;

  const CommunityListSkeleton({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(count, (index) {
        return Padding(
          padding: EdgeInsets.only(bottom: index == count - 1 ? 0 : 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 84, height: 18, borderRadius: 99),
                SizedBox(height: 10),
                SkeletonBox(width: 210, height: 15, borderRadius: 6),
                SizedBox(height: 7),
                SkeletonBox(width: double.infinity, height: 12, borderRadius: 6),
                SizedBox(height: 5),
                SkeletonBox(width: 170, height: 12, borderRadius: 6),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Full hub placeholder matching CommunityScreen's strip, 2x2 section grid, and feed cards.
class CommunityHubSkeleton extends StatelessWidget {
  const CommunityHubSkeleton({super.key});

  Widget _sectionCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 36, height: 36, borderRadius: 10),
          SizedBox(height: 10),
          SkeletonBox(width: 104, height: 13, borderRadius: 6),
          SizedBox(height: 5),
          SkeletonBox(width: 82, height: 10, borderRadius: 6),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(
          width: double.infinity,
          height: 40,
          borderRadius: 12,
        ),
        const SizedBox(height: 14),
        const SkeletonBox(width: 120, height: 11, borderRadius: 6),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _sectionCard()),
            const SizedBox(width: 10),
            Expanded(child: _sectionCard()),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _sectionCard()),
            const SizedBox(width: 10),
            Expanded(child: _sectionCard()),
          ],
        ),
        const SizedBox(height: 18),
        const SkeletonBox(width: 140, height: 12, borderRadius: 6),
        const SizedBox(height: 10),
        const CommunityListSkeleton(count: 2),
      ],
    );
  }
}

class CommunityErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const CommunityErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 44,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class CommunityEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const CommunityEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 38, color: const Color(0xFF94A3B8)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
