import 'package:material_ui/material_ui.dart';

/// Floating AI Chatbot button matching the Figma design (`9:58998`).
/// Placeholder action only — Chatbot page is intentionally not created yet.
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
      message: 'E-Sagip AI Assistant',
      child: GestureDetector(
        onTap: onTap ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('E-Sagip AI Assistant is coming soon.'),
                  duration: Duration(seconds: 2),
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
