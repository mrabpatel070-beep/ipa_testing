import 'package:flutter/material.dart';

import '../home/home_screen.dart';
import '../leads/leads_list_screen.dart';
import '../leads/add_lead_screen.dart';
import '../profile/profile_screen.dart';

/// Professional main navigation wrapper with bottom navigation bar
/// This provides consistent navigation across all main screens
class MainNavigation extends StatefulWidget {
  final int initialIndex;

  const MainNavigation({super.key, this.initialIndex = 0});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  late int _currentIndex;

  // List of navigation screens
  final List<Widget> _screens = const [
    HomeScreen(),
    LeadsListScreen(),
    AddLeadScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  // Add this to prevent rebuilds from breaking state
  @override
  void didUpdateWidget(MainNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIndex != oldWidget.initialIndex) {
      setState(() {
        _currentIndex = widget.initialIndex;
      });
    }
  }

  void _onTabTapped(int index) {
    if (_currentIndex == index) return; // Avoid unnecessary rebuilds

    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        setState(() {
          _currentIndex = 0;
        });
      },
      child: Scaffold(
        extendBody: true, // Allow body to scroll behind bottom navigation bar
        body: SafeArea(
          bottom: false, // Allow content to go behind nav bar
          child: IndexedStack(index: _currentIndex, children: _screens),
        ),
        bottomNavigationBar: _buildBottomNavigationBar(),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16,
      ), // Reduced top margin to 0 to sit closer to content
      // Minimal padding for a cleaner, smaller pill
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(
          32,
        ), // High border radius for floating look
        boxShadow: [
          BoxShadow(
            color:
                isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : Colors.black.withValues(
                      alpha: 0.1,
                    ), // Slightly increased shadow
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        // Clip to match container radius
        borderRadius: BorderRadius.circular(32),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          // Remove default elevation and background color to let Container handle it
          elevation: 0,
          backgroundColor: Colors.transparent,
          // Properties inherited from Theme where possible, but we ensure transparent bg here
          items: [
            _buildNavItem(
              icon: Icons.grid_view_rounded,
              activeIcon: Icons.grid_view_rounded,
              label: 'Home',
              index: 0,
            ),
            _buildNavItem(
              icon: Icons.people_outline_rounded,
              activeIcon: Icons.people_rounded,
              label: 'Leads',
              index: 1,
            ),
            _buildNavItem(
              icon: Icons.add_circle_outline_rounded,
              activeIcon: Icons.add_circle_rounded,
              label: 'Add',
              index: 2,
            ),
            _buildNavItem(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'Profile',
              index: 3,
            ),
          ],
        ),
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
  }) {
    return BottomNavigationBarItem(
      icon: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Icon(icon, size: 24),
      ),
      activeIcon: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Icon(activeIcon, size: 26),
      ),
      label: label,
      tooltip: label,
    );
  }
}

/// Helper class for navigating to specific tabs from anywhere in the app
class NavigationHelper {
  /// Navigate to a specific tab in MainNavigation
  static void navigateToTab(BuildContext context, int tabIndex) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => MainNavigation(initialIndex: tabIndex),
      ),
    );
  }

  /// Navigate to Home tab
  static void navigateToHome(BuildContext context) {
    navigateToTab(context, 0);
  }

  /// Navigate to Leads tab
  static void navigateToLeads(BuildContext context) {
    navigateToTab(context, 1);
  }

  /// Navigate to Add Lead tab
  static void navigateToAddLead(BuildContext context) {
    navigateToTab(context, 2);
  }

  /// Navigate to Profile tab
  static void navigateToProfile(BuildContext context) {
    navigateToTab(context, 3);
  }
}
