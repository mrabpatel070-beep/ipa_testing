import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../tracking/live_tracking_screen.dart';
import '../tracking/daily_reports_screen.dart';
import '../tracking/tracking_performance_screen.dart';

/// 📊 ANALYTICS PAGE
/// Business insights, metrics, and team tracking
class AnalyticsPage extends StatelessWidget {
  final String companyId;
  final Function(int)? onNavigate;

  const AnalyticsPage({super.key, required this.companyId, this.onNavigate});

  static const Color accentBlue = Color(0xFFFF6D00); // Brand Orange
  static const Color successGreen = Color(0xFF34C759);
  static const Color warningOrange = Color(0xFFFF9500);
  static const Color dangerRed = Color(0xFFFF3B30);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Page Header
          _buildPageHeader(theme),
          const SizedBox(height: 32),

          // Business Insights Section
          Text(
            'Business Insights',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),

          // Stats Cards
          _buildStatsCards(theme, isDark),

          const SizedBox(height: 40),

          // Team Tracking Section
          Text(
            'Team Tracking',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),

          _buildTrackingSection(context, theme, isDark),
        ],
      ),
    );
  }

  Widget _buildPageHeader(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analytics & Reports',
          style: GoogleFonts.outfit(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Track performance and business metrics',
          style: GoogleFonts.outfit(
            fontSize: 14,
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsCards(ThemeData theme, bool isDark) {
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
            final now = DateTime.now();
            final startOfMonth = DateTime(now.year, now.month, 1);

            final leadsThisMonth =
                leadsSnapshot.hasData
                    ? leadsSnapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final createdAt = data['createdAt'];
                      if (createdAt == null) return false;
                      final date = (createdAt as Timestamp).toDate();
                      return date.isAfter(startOfMonth);
                    }).length
                    : 0;

            final hotLeads =
                leadsSnapshot.hasData
                    ? leadsSnapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return data['interestLevel'] ==
                          'Strong'; // Updated from 'Hot'
                    }).length
                    : 0;

            final closedLeads =
                leadsSnapshot.hasData
                    ? leadsSnapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return data['status'] == 'Closed';
                    }).length
                    : 0;

            final conversionRate =
                totalLeads > 0
                    ? ((closedLeads / totalLeads) * 100).toStringAsFixed(1)
                    : '0.0';

            return LayoutBuilder(
              builder: (context, constraints) {
                // 2 columns on small screens, 4 on larger
                final crossAxisCount = constraints.maxWidth < 600 ? 2 : 4;
                // Adjust aspect ratio for mobile to prevent bottom overflow
                final childAspectRatio = constraints.maxWidth < 600 ? 1.1 : 1.3;

                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: childAspectRatio,
                  children: [
                    _buildStatCard(
                      'Total Leads',
                      totalLeads.toString(),
                      Icons.assignment_rounded,
                      accentBlue,
                      theme,
                      isDark,
                      onTap: () => Navigator.pushNamed(context, '/leads-list'),
                    ),
                    _buildStatCard(
                      'This Month',
                      leadsThisMonth.toString(),
                      Icons.trending_up_rounded,
                      successGreen,
                      theme,
                      isDark,
                    ),
                    _buildStatCard(
                      'Hot Leads',
                      hotLeads.toString(),
                      Icons.local_fire_department_rounded,
                      dangerRed,
                      theme,
                      isDark,
                    ),
                    _buildStatCard(
                      'Total Staff',
                      totalStaff.toString(),
                      Icons.people_rounded,
                      warningOrange,
                      theme,
                      isDark,
                      onTap: () => onNavigate?.call(1),
                    ),
                    _buildStatCard(
                      'Closed Deals',
                      closedLeads.toString(),
                      Icons.check_circle_rounded,
                      successGreen,
                      theme,
                      isDark,
                    ),
                    _buildStatCard(
                      'Conversion',
                      '$conversionRate%',
                      Icons.analytics_rounded,
                      accentBlue,
                      theme,
                      isDark,
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    ThemeData theme,
    bool isDark, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16), // Reduced padding slightly
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                isDark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.05),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: GoogleFonts.outfit(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      title,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackingSection(
    BuildContext context,
    ThemeData theme,
    bool isDark,
  ) {
    return Column(
      children: [
        _buildTrackingCard(
          context,
          'Live Tracking',
          'View real-time employee locations',
          Icons.location_on_rounded,
          successGreen,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LiveTrackingScreen()),
          ),
          theme,
          isDark,
        ),
        const SizedBox(height: 12),
        _buildTrackingCard(
          context,
          'Daily Reports',
          'View tracking session history',
          Icons.description_rounded,
          accentBlue,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DailyReportsScreen()),
          ),
          theme,
          isDark,
        ),
        const SizedBox(height: 12),
        _buildTrackingCard(
          context,
          'Performance Analytics',
          'Staff performance leaderboard',
          Icons.analytics_rounded,
          warningOrange,
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TrackingPerformanceScreen(),
            ),
          ),
          theme,
          isDark,
        ),
      ],
    );
  }

  Widget _buildTrackingCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
    ThemeData theme,
    bool isDark,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 18,
                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
