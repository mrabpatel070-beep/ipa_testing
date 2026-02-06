import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminSidebar extends StatelessWidget {
  final String currentPage;
  final Function(String) onNavigate;

  const AdminSidebar({
    super.key,
    required this.currentPage,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Logo Header
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.1),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'LEADBOOK',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),

          // Navigation Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                _buildNavItem(
                  icon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  page: 'dashboard',
                  theme: theme,
                ),
                _buildNavItem(
                  icon: Icons.people_rounded,
                  label: 'Staff',
                  page: 'staff',
                  theme: theme,
                ),
                _buildNavItem(
                  icon: Icons.inventory_2_rounded,
                  label: 'Products',
                  page: 'products',
                  theme: theme,
                ),

                // Tracking Submenu
                _buildSectionHeader('Tracking', theme),
                _buildNavItem(
                  icon: Icons.map_rounded,
                  label: 'Live Map',
                  page: 'live_tracking',
                  theme: theme,
                  isSubmenu: true,
                ),
                _buildNavItem(
                  icon: Icons.description_rounded,
                  label: 'Reports',
                  page: 'reports',
                  theme: theme,
                  isSubmenu: true,
                ),
                _buildNavItem(
                  icon: Icons.analytics_rounded,
                  label: 'Performance',
                  page: 'performance',
                  theme: theme,
                  isSubmenu: true,
                ),

                _buildSectionHeader('Tools', theme),
                _buildNavItem(
                  icon: Icons.notifications_active_rounded,
                  label: 'Test Notifications',
                  page: 'test_notifications',
                  theme: theme,
                ),
              ],
            ),
          ),

          // Bottom Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.1),
                ),
              ),
            ),
            child: Column(
              children: [
                _buildNavItem(
                  icon: Icons.settings_rounded,
                  label: 'Settings',
                  page: 'settings',
                  theme: theme,
                ),
                _buildNavItem(
                  icon: Icons.logout_rounded,
                  label: 'Logout',
                  page: 'logout',
                  theme: theme,
                  color: Colors.red,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required String page,
    required ThemeData theme,
    bool isSubmenu = false,
    Color? color,
  }) {
    final isActive = currentPage == page;
    final itemColor =
        color ??
        (isActive
            ? const Color(0xFF1976D2)
            : theme.colorScheme.onSurface.withValues(alpha: 0.7));

    return Padding(
      padding: EdgeInsets.only(left: isSubmenu ? 40 : 16, right: 16, bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onNavigate(page),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color:
                  isActive
                      ? const Color(0xFF1976D2).withValues(alpha: 0.1)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: itemColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight:
                          isActive ? FontWeight.w600 : FontWeight.normal,
                      color: itemColor,
                    ),
                  ),
                ),
                if (isActive)
                  Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: Color(0xFF1976D2),
                      shape: BoxShape.circle,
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
