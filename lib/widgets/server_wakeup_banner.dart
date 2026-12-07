import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/auth_controller.dart';

const String serverWakeUpMessage =
    'Waking up E-Sagip server… this takes a moment on first load';

/// Friendly notice shown when the free Render backend takes more than 4 seconds
/// to respond on a cold start, paired with a quick Continue Offline action.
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 2),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFD97706),
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  serverWakeUpMessage,
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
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
                  foregroundColor: const Color(0xFF1D4ED8),
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  backgroundColor: Colors.white,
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
                  color: Color(0xFF92400E),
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
