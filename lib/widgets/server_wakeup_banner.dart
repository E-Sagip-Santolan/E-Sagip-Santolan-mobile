import '../theme/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/auth_controller.dart';

const String serverWakeUpMessage =
    'Waking up E-Sagip server… this takes a moment on first load';

/// Friendly notice shown when the free Render backend takes more than 4 seconds
/// to respond on initial load, paired with a quick Continue Offline action.
class ServerWakeUpBanner extends StatelessWidget {
  final VoidCallback? onContinueOffline;
  final String? offlineSubtitle;

  const ServerWakeUpBanner({
    super.key,
    this.onContinueOffline,
    this.offlineSubtitle,
  });

  /// Safely marks [AuthController] as offline when present in the widget tree.
  static void maybeEnterOfflineMode(BuildContext context) {
    try {
      Provider.of<AuthController>(context, listen: false).enterOfflineMode();
    } on ProviderNotFoundException {
      // Isolated widget tests may mount a screen without AuthController.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.cloud_queue_rounded,
                size: 18,
                color: Color(0xFF2563EB),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  serverWakeUpMessage,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          if (onContinueOffline != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onContinueOffline!();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  side: BorderSide(color: AppColors.softBlueBorder),
                  backgroundColor: AppColors.softBlueBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.cloud_off_rounded, size: 16),
                label: const Text(
                  'Continue Offline',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (offlineSubtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                offlineSubtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
