import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../screens/guide/guide_screen.dart';

/// Option C — Rescue Helmet Mascot asset from Figma (`394:224`).
const String kChatbotMascotAsset = 'assets/images/chatbot_mascot_c.svg';

/// Renders the Option C Rescue Helmet Mascot icon at any size.
class ChatbotMascotIcon extends StatelessWidget {
  final double size;
  final bool showShadow;

  const ChatbotMascotIcon({
    super.key,
    this.size = 53,
    this.showShadow = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = size * (32.5 / 117.0);

    return Container(
      width: size,
      height: size,
      decoration: showShadow
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(37, 99, 235, 0.32),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            )
          : null,
      child: SvgPicture.asset(
        kChatbotMascotAsset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        placeholderBuilder: (_) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white, width: size * 0.045),
          ),
          child: Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: size * 0.46,
          ),
        ),
      ),
    );
  }
}

/// Floating AI Guide button matching Figma Option C (`394:252` — 53×53 px).
class ChatbotFab extends StatelessWidget {
  final VoidCallback? onTap;

  const ChatbotFab({
    super.key,
    this.onTap,
  });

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
        child: const ChatbotMascotIcon(
          size: 53,
          showShadow: true,
        ),
      ),
    );
  }
}
