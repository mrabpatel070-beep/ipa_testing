import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:leadbook/screens/admin/pages/all_admin_pages.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import 'pages/dashboard_home_page.dart';
import 'pages/user_management_page.dart';
import 'pages/product_management_page.dart';
import 'pages/lead_management_page.dart';
import 'pages/analytics_page.dart';

/// 🎯 ENTERPRISE ADMIN DASHBOARD
/// Modern SaaS-style admin panel with persistent sidebar navigation
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  // Color Palette (as per requirements)
  // Color Palette (Unified with App Theme)
  static const Color primaryOrange = Color(0xFFFF6D00); // Brand Orange
  static const Color secondaryYellow = Color(0xFFFFE600); // Brand Yellow
  static const Color primaryDark = Color(
    0xFF1E1E1E,
  ); // Matches Home/Profile Dark
  static const Color accentBlue = Color(
    0xFF3B82F6,
  ); // Kept for functional accents (info, etc)
  static const Color successGreen = Color(0xFF34C759); // Matches AppColors
  static const Color warningOrange = Color(0xFFFF9500); // Matches AppColors
  static const Color dangerRed = Color(0xFFFF3B30); // Matches AppColors

  final List<NavItem> _navItems = [
    NavItem(
      icon: Icons.dashboard_rounded,
      label: 'Dashboard',
      route: '/admin/dashboard',
    ),
    NavItem(
      icon: Icons.people_rounded,
      label: 'User Management',
      route: '/admin/users',
    ),
    NavItem(
      icon: Icons.inventory_2_rounded,
      label: 'Product Management',
      route: '/admin/products',
    ),
    NavItem(
      icon: Icons.analytics_rounded,
      label: 'Analytics & Reports',
      route: '/admin/analytics',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    // Access control
    if (user == null || !user.isAdmin) {
      return _buildAccessDenied(theme);
    }

    return WillPopScope(
      onWillPop: () async {
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Column(
          children: [
            // 🔝 TOP BAR (Unified)
            _buildTopBar(user, theme, isDark),

            // 📄 CONTENT
            Expanded(child: _buildContent(user.companyId, theme, isDark)),
          ],
        ),
      ),
    );
  }

  /// 🔝 TOP BAR (Professional & Stylish)
  Widget _buildTopBar(dynamic user, ThemeData theme, bool isDark) {
    return Container(
      // Increased height to accommodate top padding/safe area
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(30), // Curve on both sides at bottom
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isSmall = constraints.maxWidth < 600;
          final isMedium = constraints.maxWidth < 900;

          return Row(
            children: [
              // 1. Navigation / Brand Pill
              if (_selectedIndex != 0)
                _buildNeumorphicButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: () => setState(() => _selectedIndex = 0),
                  theme: theme,
                  isDark: isDark,
                  tooltip: 'Dashboard',
                )
              else
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primaryOrange, primaryOrange.withOpacity(0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: primaryOrange.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),

              const SizedBox(width: 20),

              // 2. Title & Breadcrumbs
              Expanded(
                flex: 2,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _navItems[_selectedIndex].label,
                      style: GoogleFonts.outfit(
                        fontSize: isSmall ? 20 : 24,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                        letterSpacing: -0.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!isSmall)
                      Row(
                        children: [
                          Icon(
                            Icons.subdirectory_arrow_right_rounded,
                            size: 14,
                            color: theme.colorScheme.onSurface.withOpacity(0.4),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _selectedIndex == 0
                                ? 'Overview & Stats'
                                : 'Manage your business',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.5,
                              ),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // 3. Right Actions
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isMedium) ...[
                    Flexible(child: _buildDateSelector(theme, isDark)),
                    const SizedBox(width: 12),
                  ],
                  if (!isSmall) ...[
                    _buildNeumorphicButton(
                      icon: Icons.search_rounded,
                      onTap: () {},
                      theme: theme,
                      isDark: isDark,
                    ),
                    const SizedBox(width: 12),
                  ],
                  // Profile encapsulated
                  _buildStylishProfilePill(user, theme, isDark, isSmall),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateSelector(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withOpacity(0.1)
                  : Colors.black.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.calendar_today_rounded,
            size: 16,
            color: primaryOrange,
          ),
          const SizedBox(width: 8),
          Text(
            'This Month',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.arrow_drop_down_rounded,
            size: 20,
            color: theme.colorScheme.onSurface,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme, bool isDark) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 250),
      height: 42,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withOpacity(0.1)
                  : Colors.black.withOpacity(0.1),
        ),
      ),
      child: TextField(
        style: GoogleFonts.outfit(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search...',
          hintStyle: GoogleFonts.outfit(
            color: theme.colorScheme.onSurface.withOpacity(0.4),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: theme.colorScheme.onSurface.withOpacity(0.4),
            size: 20,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildNeumorphicButton({
    required IconData icon,
    required VoidCallback onTap,
    required ThemeData theme,
    required bool isDark,
    String? tooltip,
    int? badgeCount,
  }) {
    return Stack(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
              ),
            ),
            child: Icon(
              icon,
              size: 22,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ),
        if (badgeCount != null)
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: dangerRed,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStylishProfilePill(
    dynamic user,
    ThemeData theme,
    bool isDark,
    bool isSmall,
  ) {
    return PopupMenuButton(
      offset: const Offset(0, 60),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(50),
          border: Border.all(
            color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: primaryOrange.withOpacity(0.1),
              child: Text(
                user.name[0].toUpperCase(),
                style: GoogleFonts.outfit(
                  color: primaryOrange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (!isSmall) ...[
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    user.name,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    'Admin',
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: theme.colorScheme.onSurface.withOpacity(0.4),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
      itemBuilder:
          (context) => [
            PopupMenuItem(
              child: Row(
                children: [
                  const Icon(Icons.person, size: 18),
                  const SizedBox(width: 8),
                  Text('My Profile', style: GoogleFonts.outfit()),
                ],
              ),
              onTap: () => Navigator.pushNamed(context, '/profile'),
            ),
            PopupMenuItem(
              child: Row(
                children: [
                  const Icon(Icons.logout, size: 18, color: dangerRed),
                  const SizedBox(width: 8),
                  Text('Logout', style: GoogleFonts.outfit(color: dangerRed)),
                ],
              ),
              onTap: () => _handleLogout(),
            ),
          ],
    );
  }

  /// 📄 CONTENT ROUTER
  Widget _buildContent(String companyId, ThemeData theme, bool isDark) {
    switch (_selectedIndex) {
      case 0:
        return DashboardHomePage(
          companyId: companyId,
          onNavigate: (int index) {
            setState(() => _selectedIndex = index);
          },
        );
      case 1:
        return UserManagementPage(companyId: companyId);
      case 2:
        return ProductManagementPage(companyId: companyId);
      case 3:
        return AnalyticsPage(
          companyId: companyId,
          onNavigate: (int index) {
            setState(() => _selectedIndex = index);
          },
        );
      default:
        return DashboardHomePage(
          companyId: companyId,
          onNavigate: (int index) {
            setState(() => _selectedIndex = index);
          },
        );
    }
  }

  /// 🔒 ACCESS DENIED
  Widget _buildAccessDenied(ThemeData theme) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 80, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Access Denied',
              style: GoogleFonts.outfit(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Admin privileges required',
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              'Logout',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: dangerRed),
                child: const Text(
                  'Logout',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );

    if (confirm == true && mounted) {
      await AuthService().signOut();
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    }
  }
}

/// Navigation Item Model
class NavItem {
  final IconData icon;
  final String label;
  final String route;

  NavItem({required this.icon, required this.label, required this.route});
}
