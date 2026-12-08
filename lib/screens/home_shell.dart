import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/attendance_controller.dart';
import '../data/auth_controller.dart';
import '../data/community_controller.dart';
import '../data/operations_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/chatbot_fab.dart';
import 'community/community_screen.dart';
import 'home_screen.dart';
import 'operations/my_tasks_screen.dart';
import 'operations_screen.dart';
import 'profile/profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _activeBlue = Color(0xFF2563EB);
  static const _inactiveSlate = Color(0xFF94A3B8);

  int _selectedIndex = 0;
  bool _syncing = false;

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);

    final auth = context.read<AuthController>();
    final attendance = context.read<AttendanceController>();
    final ops = context.read<OperationsController>();
    final community = context.read<CommunityController>();

    final reconnected = await auth.reconnect();
    final syncedCount = await attendance.syncOfflineQueue();
    await Future.wait([
      ops.loadOperations(),
      ops.loadMyTasks(),
      attendance.loadHistory(),
      community.loadAll(),
    ]);

    if (!mounted) return;
    setState(() => _syncing = false);

    final String message;
    if (attendance.syncNotice != null) {
      message = attendance.syncNotice!;
    } else if (syncedCount > 0) {
      message =
          'Synced $syncedCount offline attendance ${syncedCount == 1 ? 'record' : 'records'}.';
    } else if (reconnected) {
      message = 'Back online — your data is up to date.';
    } else {
      message = 'Still offline. Saved tasks, community info, and check-in queue remain available.';
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final screens = [
      HomeScreen(onNavigateToTab: _selectTab),
      const OperationsScreen(),
      const MyTasksScreen(),
      const CommunityScreen(),
      const ProfileScreen(),
    ];

    final items = [
      (
        label: 'Home',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      (
        label: 'Operations',
        icon: Icons.support_outlined,
        activeIcon: Icons.support_rounded,
      ),
      (
        label: 'Tasks',
        icon: Icons.checklist_rounded,
        activeIcon: Icons.checklist_rounded,
      ),
      (
        label: 'Community',
        icon: Icons.people_outline_rounded,
        activeIcon: Icons.people_rounded,
      ),
      (
        label: 'Profile',
        icon: Icons.account_circle_outlined,
        activeIcon: Icons.account_circle_rounded,
      ),
    ];

    final auth = context.watch<AuthController>();
    final attendance = context.watch<AttendanceController>();
    final showOfflineBar =
        auth.isOfflineMode || attendance.pendingOfflineCount > 0;

    return Scaffold(
      body: Column(
        children: [
          if (showOfflineBar)
            _buildOfflineStatusBar(
              isOffline: auth.isOfflineMode,
              pendingCount: attendance.pendingOfflineCount,
              isSyncing: _syncing || attendance.isSyncingQueue,
            ),
          Expanded(
            child: Stack(
              children: [
                IndexedStack(
                  index: _selectedIndex,
                  children: screens,
                ),
                const Positioned(
                  right: 16,
                  bottom: 14,
                  child: ChatbotFab(),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.border, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final isSelected = index == _selectedIndex;

                return Expanded(
                  child: InkWell(
                    onTap: () => _selectTab(index),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              size: 24,
                              color: isSelected ? _activeBlue : _inactiveSlate,
                            ),
                            if (isSelected)
                              Positioned(
                                right: -4,
                                top: -2,
                                child: Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accentOrange,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? _activeBlue : _inactiveSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOfflineStatusBar({
    required bool isOffline,
    required int pendingCount,
    required bool isSyncing,
  }) {
    final bg = isOffline ? AppColors.softAmberBg : AppColors.softBlueBg;
    final border =
        isOffline ? AppColors.softAmberBorder : AppColors.softBlueBorder;
    final fg = isOffline ? AppColors.softAmberText : AppColors.softBlueFg;

    final label = isOffline
        ? (pendingCount > 0
            ? 'Offline mode · $pendingCount pending sync'
            : 'Offline mode · Showing saved data')
        : '$pendingCount offline attendance ${pendingCount == 1 ? 'record' : 'records'} ready to sync';

    return Material(
      color: bg,
      child: SafeArea(
        bottom: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: border)),
          ),
          child: Row(
            children: [
              Icon(
                isOffline ? Icons.cloud_off_rounded : Icons.sync_rounded,
                size: 15,
                color: fg,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: isSyncing ? null : _syncNow,
                style: TextButton.styleFrom(
                  foregroundColor: fg,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  isSyncing ? 'Syncing...' : 'Sync now',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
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
