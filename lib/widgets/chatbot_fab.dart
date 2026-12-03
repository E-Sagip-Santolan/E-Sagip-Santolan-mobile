import 'package:material_ui/material_ui.dart';

import '../screens/guide/guide_screen.dart';

/// Floating AI Guide button matching the Figma design (`9:58998`).
class ChatbotFab extends StatelessWidget {
  final VoidCallback? onTap;

  const ChatbotFab({
    super.key,
    this.onTap,
  });

  static const _chatbotAsset = 'assets/images/chatbot_icon.png';

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'E-Sagip Guide',
      child: GestureDetector(
        onTap: onTap ??
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GuideScreen(),
                ),
              );
            },
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              _chatbotAsset,
              width: 54,
              height: 54,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF1D4ED8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
