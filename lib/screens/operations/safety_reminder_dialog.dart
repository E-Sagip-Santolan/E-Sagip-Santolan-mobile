import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class SafetyReminderDialog extends StatefulWidget {
  final String reminder;
  final String? version;
  final String? operationTitle;
  final String? location;

  const SafetyReminderDialog({
    super.key,
    required this.reminder,
    this.version,
    this.operationTitle,
    this.location,
  });

  @override
  State<SafetyReminderDialog> createState() => _SafetyReminderDialogState();
}

class _SafetyReminderDialogState extends State<SafetyReminderDialog> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _amberBg = Color(0xFFFEF3C7);
  static const _amberColor = Color(0xFFD97706);
  static const _darkHeading = Color(0xFF0F172A);

  bool _acknowledged = false;

  @override
  Widget build(BuildContext context) {
    final versionLabel = (widget.version != null && widget.version!.isNotEmpty)
        ? widget.version!
        : '1.0';
    final subtitleParts = [
      if (widget.operationTitle != null && widget.operationTitle!.isNotEmpty)
        widget.operationTitle!,
      if (widget.location != null && widget.location!.isNotEmpty)
        widget.location!,
    ];

    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Amber exclamation icon badge
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _amberBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Icon(
                    Icons.priority_high_rounded,
                    size: 26,
                    color: _amberColor,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Version eyebrow
              Text(
                'SAFETY REMINDER · VERSION $versionLabel',
                style: const TextStyle(
                  color: _amberColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 6),

              // Heading
              const Text(
                'Before you join this operation',
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),

              if (subtitleParts.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  subtitleParts.join(' · '),
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Safety reminder text box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  widget.reminder,
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Acknowledgment checkbox tile
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _acknowledged = !_acknowledged),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _acknowledged
                        ? const Color(0xFFEFF6FF)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _acknowledged ? _primaryBlue : AppColors.border,
                      width: _acknowledged ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: _acknowledged,
                          activeColor: _primaryBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          onChanged: (value) {
                            setState(() => _acknowledged = value ?? false);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'I have read and understood the safety reminder',
                          style: TextStyle(
                            color: _primaryBlue,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Join Operation button
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    disabledBackgroundColor: const Color(0xFFCBD5E1),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _acknowledged
                      ? () {
                          HapticFeedback.lightImpact();
                          Navigator.pop(context, true);
                        }
                      : null,
                  child: const Text(
                    'Join Operation',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              const Center(
                child: Text(
                  'Button stays disabled until the safety reminder is ticked.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Cancel button
              SizedBox(
                width: double.infinity,
                height: 42,
                child: TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF1F5F9),
                    foregroundColor: const Color(0xFF475569),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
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
