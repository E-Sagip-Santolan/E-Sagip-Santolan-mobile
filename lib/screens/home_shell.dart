import 'package:material_ui/material_ui.dart';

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

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      body: Stack(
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
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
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
}
