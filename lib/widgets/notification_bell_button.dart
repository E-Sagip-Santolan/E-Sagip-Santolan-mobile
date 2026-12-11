import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/notifications_controller.dart';
import '../screens/notifications/notifications_screen.dart';
import '../theme/app_colors.dart';

/// Reusable 44×44 notification bell button with a live unread badge.
/// Safely tolerates test trees where [NotificationsController] is not provided.
class NotificationBellButton extends StatelessWidget {
  final bool onGradient;

  const NotificationBellButton({
    super.key,
    this.onGradient = false,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    NotificationsController? controller;
    try {
      controller = context.watch<NotificationsController>();
    } on ProviderNotFoundException {
      controller = null;
    }

    final unreadCount = controller?.unreadCount ?? 0;

    return Tooltip(
      message: unreadCount > 0
          ? '$unreadCount unread notifications'
          : 'Notifications',
      child: Material(
        color: onGradient
            ? Colors.white.withValues(alpha: 0.16)
            : AppColors.elevatedSurface,
        shape: onGradient
            ? const CircleBorder()
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: AppColors.border),
              ),
        child: InkWell(
          customBorder: onGradient
              ? const CircleBorder()
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => controller != null
                    ? const NotificationsScreen()
                    : ChangeNotifierProvider(
                        create: (_) => NotificationsController(),
                        child: const NotificationsScreen(),
                      ),
              ),
            );
          },
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.notifications_outlined,
                  color: onGradient ? Colors.white : AppColors.darkHeading,
                  size: 21,
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: onGradient
                              ? const Color(0xFF2563EB)
                              : AppColors.surface,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
