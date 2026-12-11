import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../screens/operations/operation_detail_screen.dart';
import '../theme/app_colors.dart';

class OperationCard extends StatelessWidget {
  final Map<String, dynamic> operation;

  const OperationCard({
    super.key,
    required this.operation,
  });

  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static Color get _darkHeading => AppColors.darkHeading;
  static const _mutedIcon = Color(0xFF64748B);

  ({IconData icon, Color bg, Color fg, String label}) _categoryStyle(
    Map<String, dynamic> operation,
  ) {
    final skills = operation['skills'] as List<dynamic>? ?? [];
    String category = 'Volunteer Operations';
    if (skills.isNotEmpty && skills.first is Map) {
      final cat = (skills.first as Map)['category']?.toString().trim();
      if (cat != null && cat.isNotEmpty) category = cat;
    }

    final lower = category.toLowerCase();
    if (lower.contains('medical') || lower.contains('health')) {
      return (
        icon: Icons.medical_services_outlined,
        bg: AppColors.softGreenBg,
        fg: AppColors.softGreenText,
        label: category,
      );
    }
    if (lower.contains('safety') || lower.contains('recovery')) {
      return (
        icon: Icons.waves_rounded,
        bg: AppColors.softOrangeBg,
        fg: AppColors.softOrangeText,
        label: category,
      );
    }
    return (
      icon: Icons.volunteer_activism_outlined,
      bg: AppColors.softBlueBg,
      fg: AppColors.softBlueFg,
      label: category,
    );
  }

  String _formatDateRange(BuildContext context, Map<String, dynamic> op) {
    final startsAt = DateTime.tryParse(op['starts_at']?.toString() ?? '');
    final endsAt = DateTime.tryParse(op['ends_at']?.toString() ?? '');
    if (startsAt == null) return 'Schedule TBA';

    final loc = MaterialLocalizations.of(context);
    final localStart = startsAt.toLocal();
    final datePart = loc.formatMediumDate(localStart);
    final startTime = loc.formatTimeOfDay(TimeOfDay.fromDateTime(localStart));

    if (endsAt != null) {
      final endTime =
          loc.formatTimeOfDay(TimeOfDay.fromDateTime(endsAt.toLocal()));
      return '$datePart · $startTime – $endTime';
    }
    return '$datePart · $startTime';
  }

  @override
  Widget build(BuildContext context) {
    final skills = operation['skills'] as List<dynamic>? ?? [];
    final isFull = operation['is_full'] == true;
    final isSignedUp = operation['is_signed_up'] == true;
    final totalSlots = (operation['volunteer_slots'] as num?)?.toInt() ?? 0;
    final signedUpCount = (operation['signed_up_count'] as num?)?.toInt() ?? 0;
    final remainingSlots =
        (operation['remaining_slots'] as num?)?.toInt() ?? 0;
    final status =
        operation['display_status']?.toString().toLowerCase() ?? 'scheduled';
    final isOngoing = status == 'ongoing';
    final isOngoingLocked = isOngoing && !isSignedUp;
    final progress = totalSlots > 0
        ? (signedUpCount / totalSlots).clamp(0.0, 1.0)
        : 0.0;

    final style = _categoryStyle(operation);

    final (badgeLabel, badgeBg, badgeFg) = isSignedUp
        ? ('Joined', AppColors.softBlueBg, AppColors.softBlueFg)
        : isOngoing
            ? ('Ongoing', AppColors.softOrangeBg, AppColors.softOrangeText)
            : isFull
                ? ('Full', AppColors.softRedBg, AppColors.softRedText)
                : ('Open', AppColors.softGreenBg, AppColors.softGreenText);

    final matchPercent = (operation['match_percent'] as num?)?.round();
    final skillGapWarning =
        operation['skill_gap_warning']?.toString().trim() ?? '';

    void openDetail() {
      HapticFeedback.lightImpact();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OperationDetailScreen(
            operationId: operation['id'] as int,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: openDetail,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: category icon + status pill
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: style.bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(style.icon, size: 22, color: style.fg),
                  ),
                  const Spacer(),
                  if (matchPercent != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softBlueBg,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: AppColors.softBlueFg.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 12,
                            color: AppColors.softBlueFg,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$matchPercent% Match',
                            style: TextStyle(
                              color: AppColors.softBlueFg,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: badgeFg,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          badgeLabel,
                          style: TextStyle(
                            color: badgeFg,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Text(
                style.label,
                style: const TextStyle(
                  color: _primaryBlue,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),

              Text(
                operation['title']?.toString() ?? '',
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: _mutedIcon,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _formatDateRange(context, operation),
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: _mutedIcon,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      operation['location']?.toString() ?? '',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),

              if (skills.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: skills.map((skill) {
                    final name = skill is Map
                        ? skill['name']?.toString() ?? ''
                        : skill.toString();
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.elevatedSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: AppColors.isDark
                            ? Border.all(color: AppColors.border)
                            : null,
                      ),
                      child: Text(
                        name,
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              if (skillGapWarning.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softOrangeBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.softOrangeText.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: AppColors.softOrangeText,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          skillGapWarning,
                          style: TextStyle(
                            color: AppColors.softOrangeText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // Slot progress bar + remaining text
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: AppColors.elevatedSurface,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isFull ? AppColors.error : _buttonBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isFull
                        ? 'Full ($signedUpCount/$totalSlots)'
                        : '$remainingSlots of $totalSlots slots left',
                    style: TextStyle(
                      color: isFull
                          ? AppColors.error
                          : const Color(0xFFC2410C),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // CTA button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: isOngoingLocked
                        ? AppColors.disabledBg
                        : isSignedUp
                            ? AppColors.softBlueBg
                            : isFull
                                ? AppColors.elevatedSurface
                                : _buttonBlue,
                    foregroundColor: isOngoingLocked
                        ? AppColors.disabledFg
                        : isSignedUp
                            ? AppColors.softBlueFg
                            : isFull
                                ? AppColors.secondaryText
                                : Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: isOngoingLocked
                      ? () {
                          HapticFeedback.selectionClick();
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'You cannot join an ongoing operation.',
                                ),
                              ),
                            );
                        }
                      : openDetail,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isOngoingLocked) ...[
                        const Icon(Icons.timelapse_rounded, size: 16),
                        const SizedBox(width: 6),
                        const Text(
                          'Ongoing',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else ...[
                        Text(
                          isSignedUp
                              ? 'View signup details'
                              : isFull
                                  ? 'Operation full — view details'
                                  : 'Sign up for this operation',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward, size: 16),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
