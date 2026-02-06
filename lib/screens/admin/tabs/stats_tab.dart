import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../tracking/live_tracking_screen.dart';
import '../tracking/daily_reports_screen.dart';
import '../tracking/tracking_performance_screen.dart';

class StatsTab extends StatelessWidget {
  final String companyId;

  const StatsTab({super.key, required this.companyId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Business Insights',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          // Stats Cards with nested SteamBuilders
          StreamBuilder<QuerySnapshot>(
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
                      leadsSnapshot.hasData
                          ? leadsSnapshot.data!.docs.length
                          : 0;
                  final totalStaff =
                      staffSnapshot.hasData
                          ? staffSnapshot.data!.docs.length
                          : 0;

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
                            return data['interestLevel'] == 'Hot';
                          }).length
                          : 0;

                  return GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.5,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildStatCard(
                        'Total Leads',
                        totalLeads.toString(),
                        Icons.description_rounded,
                        const Color(0xFF2196F3),
                        context,
                      ),
                      _buildStatCard(
                        'This Month',
                        leadsThisMonth.toString(),
                        Icons.trending_up_rounded,
                        const Color(0xFF4CAF50),
                        context,
                      ),
                      _buildStatCard(
                        'Hot Leads',
                        hotLeads.toString(),
                        Icons.local_fire_department_rounded,
                        const Color(0xFFF44336),
                        context,
                      ),
                      _buildStatCard(
                        'Total Staff',
                        totalStaff.toString(),
                        Icons.people_rounded,
                        const Color(0xFFFF6D00),
                        context,
                      ),
                    ],
                  );
                },
              );
            },
          ),

          const SizedBox(height: 32),

          // Tracking Section
          Text(
            'Team Tracking',
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          _buildTrackingCard(
            'Live Tracking',
            'View real-time employee locations',
            Icons.location_on_rounded,
            const Color(0xFF4CAF50),
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LiveTrackingScreen()),
            ),
            isDark,
          ),
          const SizedBox(height: 12),
          _buildTrackingCard(
            'Daily Reports',
            'View tracking session history',
            Icons.description_rounded,
            const Color(0xFF2196F3),
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DailyReportsScreen()),
            ),
            isDark,
          ),
          const SizedBox(height: 12),
          _buildTrackingCard(
            'Performance Analytics',
            'Staff performance leaderboard',
            Icons.analytics_rounded,
            const Color(0xFFFF6D00),
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TrackingPerformanceScreen(),
              ),
            ),
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Flexible(
            child: Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 4),
          Flexible(
            child: Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
    bool isDark,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle, style: GoogleFonts.outfit(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
