import 'package:flutter/material.dart';
import '../../core/theme/swap_colors.dart';
import 'pages/admin_dashboard_page.dart';
import 'pages/admin_profile_page.dart';
import 'pages/broadcast_notification_page.dart';
import 'pages/listings_management_page.dart';
import 'pages/reports_page.dart';
import 'pages/user_management_page.dart';

/// Persistent navigation shell for the SwapIt Admin module.
///
/// Displays the 6-icon bottom tab bar matching the admin mockup:
/// 0: Admin Dashboard
/// 1: User Management
/// 2: Listings Management
/// 3: Reports Page
/// 4: Broadcast Notification
/// 5: My Profile
class AdminNavWrapper extends StatefulWidget {
  const AdminNavWrapper({super.key});

  @override
  State<AdminNavWrapper> createState() => _AdminNavWrapperState();
}

class _AdminNavWrapperState extends State<AdminNavWrapper> {
  int _selectedIndex = 0;

  // The dashboard gets a callback so its Quick Actions can switch tabs.
  late final List<Widget> _pages = [
    AdminDashboardPage(onOpenTab: _onTabSelected),
    const UserManagementPage(),
    const ListingsManagementPage(),
    const ReportsPage(),
    const BroadcastNotificationPage(),
    const AdminProfilePage(),
  ];

  void _onTabSelected(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Scaffold(
      backgroundColor: c.background,
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(
            top: BorderSide(color: c.border, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _AdminNavTab(
                  tooltip: 'Admin Dashboard',
                  isSelected: _selectedIndex == 0,
                  activeIcon: Icons.grid_view_rounded,
                  inactiveIcon: Icons.grid_view_outlined,
                  onTap: () => _onTabSelected(0),
                ),
                _AdminNavTab(
                  tooltip: 'User Management',
                  isSelected: _selectedIndex == 1,
                  activeIcon: Icons.people_alt_rounded,
                  inactiveIcon: Icons.people_outline_rounded,
                  onTap: () => _onTabSelected(1),
                ),
                _AdminNavTab(
                  tooltip: 'Listings Management',
                  isSelected: _selectedIndex == 2,
                  activeIcon: Icons.inventory_2_rounded,
                  inactiveIcon: Icons.inventory_2_outlined,
                  onTap: () => _onTabSelected(2),
                ),
                _AdminNavTab(
                  tooltip: 'Reports Page',
                  isSelected: _selectedIndex == 3,
                  activeIcon: Icons.flag_rounded,
                  inactiveIcon: Icons.flag_outlined,
                  onTap: () => _onTabSelected(3),
                ),
                _AdminNavTab(
                  tooltip: 'Broadcast Notification',
                  isSelected: _selectedIndex == 4,
                  activeIcon: Icons.campaign_rounded,
                  inactiveIcon: Icons.campaign_outlined,
                  onTap: () => _onTabSelected(4),
                ),
                _AdminNavTab(
                  tooltip: 'My Profile',
                  isSelected: _selectedIndex == 5,
                  activeIcon: Icons.person_rounded,
                  inactiveIcon: Icons.person_outline_rounded,
                  onTap: () => _onTabSelected(5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminNavTab extends StatelessWidget {
  final String tooltip;
  final bool isSelected;
  final IconData activeIcon;
  final IconData inactiveIcon;
  final VoidCallback onTap;

  const _AdminNavTab({
    required this.tooltip,
    required this.isSelected,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Icon(
            isSelected ? activeIcon : inactiveIcon,
            size: 24,
            color: isSelected ? c.ink : c.muted,
          ),
        ),
      ),
    );
  }
}
