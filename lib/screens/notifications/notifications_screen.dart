import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/notifications_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/skeleton_loader.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static Color get _darkHeading => AppColors.darkHeading;

  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationsController>().loadNotifications();
    });
  }

  String _formatTimestamp(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return '';

    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  ({IconData icon, Color bg, Color fg, String label}) _styleForType(
    String type,
  ) {
    final lower = type.toLowerCase();
    if (lower.contains('readiness') ||
        lower.contains('weather') ||
        lower.contains('alert') ||
        lower.contains('broadcast')) {
      return (
        icon: Icons.warning_amber_rounded,
        bg: AppColors.softAmberBg,
        fg: AppColors.softAmberText,
        label: 'Readiness Alert',
      );
    }
    if (lower.contains('reject') || lower.contains('cancel')) {
      return (
        icon: Icons.error_outline_rounded,
        bg: AppColors.softRedBg,
        fg: AppColors.softRedText,
        label: 'Action Needed',
      );
    }
    if (lower.contains('approve') ||
        lower.contains('confirm') ||
        lower.contains('cert')) {
      return (
        icon: Icons.verified_rounded,
        bg: AppColors.softGreenBg,
        fg: AppColors.softGreenText,
        label: 'Confirmed',
      );
    }
    if (lower.contains('operation') || lower.contains('update')) {
      return (
        icon: Icons.campaign_rounded,
        bg: AppColors.softBlueBg,
        fg: AppColors.softBlueFg,
        label: 'Operation Update',
      );
    }
    return (
      icon: Icons.notifications_rounded,
      bg: AppColors.softBlueBg,
      fg: AppColors.softBlueFg,
      label: 'Notification',
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final controller = context.watch<NotificationsController>();
    final items = _unreadOnly
        ? controller.items.where((item) => item['read_at'] == null).toList()
        : controller.items;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: _darkHeading,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Home › Notifications',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Notifications',
                              style: TextStyle(
                                color: _darkHeading,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (controller.unreadCount > 0)
                        TextButton(
                          onPressed: controller.isMarkingAll
                              ? null
                              : () async {
                                  final ok = await controller.markAllAsRead();
                                  if (!context.mounted) return;
                                  if (!ok) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not mark all notifications as read.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                          style: TextButton.styleFrom(
                            foregroundColor: _primaryBlue,
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          child: controller.isMarkingAll
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Mark all read',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      children: [
                        _buildFilterChip(
                          label: 'All (${controller.items.length})',
                          selected: !_unreadOnly,
                          onTap: () => setState(() => _unreadOnly = false),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: 'Unread (${controller.unreadCount})',
                          selected: _unreadOnly,
                          onTap: () => setState(() => _unreadOnly = true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => controller.loadNotifications(),
                child: _buildBody(controller, items),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _primaryBlue : AppColors.elevatedSurface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? _primaryBlue : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.primaryText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    NotificationsController controller,
    List<Map<String, dynamic>> items,
  ) {
    if (controller.isLoading && controller.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 40, height: 40, borderRadius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 180, height: 14, borderRadius: 6),
                    SizedBox(height: 8),
                    SkeletonBox(width: double.infinity, height: 11, borderRadius: 6),
                    SizedBox(height: 6),
                    SkeletonBox(width: 140, height: 11, borderRadius: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.error != null && controller.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(
            Icons.notifications_off_outlined,
            size: 48,
            color: AppColors.secondaryText,
          ),
          const SizedBox(height: 12),
          Text(
            controller.error!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _darkHeading,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton.icon(
              onPressed: () => controller.loadNotifications(),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white,
                minimumSize: const Size(120, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    if (items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 64),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.softBlueBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                size: 32,
                color: AppColors.softBlueFg,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _unreadOnly ? 'You’re all caught up!' : 'No notifications yet',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _darkHeading,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _unreadOnly
                ? 'All your notifications have been read.'
                : 'Coordinator updates, readiness alerts, and approval notices will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildNotificationCard(controller, item);
      },
    );
  }

  Widget _buildNotificationCard(
    NotificationsController controller,
    Map<String, dynamic> item,
  ) {
    final id = item['id'] is num ? (item['id'] as num).toInt() : null;
    final isUnread = item['read_at'] == null;
    final title = item['title']?.toString().trim() ?? 'Notification';
    final body = item['body']?.toString().trim() ?? '';
    final type = item['type']?.toString() ?? '';
    final createdAt = _formatTimestamp(item['created_at']?.toString());
    final bullets = item['bullets'] is List
        ? (item['bullets'] as List)
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    final style = _styleForType(type);

    return Material(
      color: isUnread
          ? (AppColors.isDark
              ? const Color(0xFF17253B)
              : const Color(0xFFF5F9FF))
          : AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (id != null && isUnread) {
            controller.markAsRead(id);
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isUnread ? AppColors.softBlueBorder : AppColors.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: style.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(style.icon, size: 20, color: style.fg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: style.bg,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            style.label,
                            style: TextStyle(
                              color: style.fg,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (createdAt.isNotEmpty)
                          Text(
                            createdAt,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (isUnread) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _primaryBlue,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: TextStyle(
                        color: _darkHeading,
                        fontSize: 14.5,
                        fontWeight: isUnread ? FontWeight.w800 : FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (bullets.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ...bullets.map(
                        (bullet) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '•  ',
                                style: TextStyle(
                                  color: style.fg,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  bullet,
                                  style: TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 12,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
