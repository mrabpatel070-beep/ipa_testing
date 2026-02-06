import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// 🏠 PROFESSIONAL ADMIN DASHBOARD
/// Clean, modern, and fully responsive design
class DashboardHomePage extends StatelessWidget {
  final String companyId;
  final Function(int)? onNavigate;

  const DashboardHomePage({
    super.key,
    required this.companyId,
    this.onNavigate,
  });

  static const Color accentBlue = Color(0xFF3B82F6);
  static const Color successGreen = Color(0xFF10B981);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color primaryOrange = Color(0xFFFF6D00);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quick Actions (Top / Hero)
              Text(
                'Quick Actions',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _buildActionCards(context, theme, isDark, width),

              const SizedBox(height: 32),

              // KPI Cards section (Bottom)
              Text(
                'Overview',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _buildKPISection(theme, isDark, width),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKPISection(ThemeData theme, bool isDark, double maxWidth) {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('companies')
              .doc(companyId)
              .collection('leads')
              .snapshots(),
      builder: (context, leadsSnapshot) {
        return StreamBuilder<QuerySnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('companies')
                  .doc(companyId)
                  .collection('users')
                  .where('role', isEqualTo: 'staff')
                  .snapshots(),
          builder: (context, staffSnapshot) {
            final totalLeads =
                leadsSnapshot.hasData ? leadsSnapshot.data!.docs.length : 0;
            final totalStaff =
                staffSnapshot.hasData ? staffSnapshot.data!.docs.length : 0;

            final activeLeads =
                leadsSnapshot.hasData
                    ? leadsSnapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return data['status'] != 'Closed';
                    }).length
                    : 0;

            final hotLeads =
                leadsSnapshot.hasData
                    ? leadsSnapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return data['interestLevel'] == 'Strong';
                    }).length
                    : 0;

            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            final todayFollowups =
                leadsSnapshot.hasData
                    ? leadsSnapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final followUpDate = data['followUpDate'];
                      if (followUpDate == null) return false;
                      final date = (followUpDate as Timestamp).toDate();
                      final dateOnly = DateTime(
                        date.year,
                        date.month,
                        date.day,
                      );
                      return dateOnly.isAtSameMomentAs(today);
                    }).length
                    : 0;

            final conversionRate =
                totalLeads > 0
                    ? ((hotLeads / totalLeads) * 100).toStringAsFixed(1)
                    : '0.0';

            // Responsive grid calculation for KPI
            int crossAxisCount;
            if (maxWidth > 1400) {
              crossAxisCount = 5;
            } else if (maxWidth > 1100) {
              crossAxisCount = 4;
            } else if (maxWidth > 800) {
              crossAxisCount = 3;
            } else {
              crossAxisCount = 2;
            }

            double spacing = 20.0;
            double padding = 48.0;
            double availableWidth =
                maxWidth - padding - ((crossAxisCount - 1) * spacing);
            double itemWidth = availableWidth / crossAxisCount;
            double targetHeight = 160.0;
            double childAspectRatio = itemWidth / targetHeight;

            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: childAspectRatio,
              children: [
                _buildModernKPICard(
                  'Total Leads',
                  totalLeads.toString(),
                  Icons.people_outline,
                  primaryOrange, // Changed to Brand Orange
                  '+12% from last month',
                  theme,
                  isDark,
                ),
                _buildModernKPICard(
                  'Active',
                  activeLeads.toString(),
                  Icons.trending_up,
                  warningOrange,
                  'In progress',
                  theme,
                  isDark,
                ),
                _buildModernKPICard(
                  'Hot Leads',
                  hotLeads.toString(),
                  Icons.local_fire_department,
                  dangerRed,
                  'High priority',
                  theme,
                  isDark,
                ),
                _buildModernKPICard(
                  'Team',
                  totalStaff.toString(),
                  Icons.groups,
                  successGreen,
                  'Active members',
                  theme,
                  isDark,
                ),
                _buildModernKPICard(
                  'Rate',
                  '$conversionRate%',
                  Icons.analytics,
                  primaryOrange,
                  'Today: $todayFollowups',
                  theme,
                  isDark,
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildModernKPICard(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle,
    ThemeData theme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              // Optional trend indicator or mini graph could go here
            ],
          ),

          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                      height: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCards(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    double maxWidth,
  ) {
    // Make action cards bigger/bolder (Hero style)
    int crossAxisCount;
    if (maxWidth > 1000) {
      crossAxisCount = 4;
    } else if (maxWidth > 600) {
      crossAxisCount = 2;
    } else {
      crossAxisCount = 1; // Stack full width on mobile
    }

    double spacing = 20.0;
    double padding = 48.0;
    double availableWidth =
        maxWidth - padding - ((crossAxisCount - 1) * spacing);
    double itemWidth = availableWidth / crossAxisCount;
    double targetHeight = 140.0; // Reduced height
    double childAspectRatio = itemWidth / targetHeight;

    final actions = [
      _ActionCardData(
        'User Management',
        'Manage team members, permissions & roles',
        Icons.people_alt,
        primaryOrange,
        1,
      ),
      _ActionCardData(
        'Product Inventory',
        'Track stock, manage variants & categories',
        Icons.inventory_2,
        successGreen,
        2,
      ),
      _ActionCardData(
        'Analytics & Reports',
        'View business performance & insights',
        Icons.bar_chart,
        // Changed to yellow or secondary brand color to differentiate
        const Color(0xFFFFB300),
        3,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final action = actions[index];
        return _buildHeroActionCard(
          context,
          action.title,
          action.subtitle,
          action.icon,
          action.color,
          theme,
          isDark,
          () => onNavigate?.call(action.navigationIndex),
        );
      },
    );
  }

  Widget _buildHeroActionCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    ThemeData theme,
    bool isDark,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.black.withOpacity(0.05),
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.15),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: color.withOpacity(0.5),
                    size: 20,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
                maxLines: 1, // Reduced to 1 line for compactness
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCardData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final int navigationIndex;

  _ActionCardData(
    this.title,
    this.subtitle,
    this.icon,
    this.color,
    this.navigationIndex,
  );
}
