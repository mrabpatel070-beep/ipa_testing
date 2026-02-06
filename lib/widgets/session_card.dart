import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/tracking_models.dart';

class SessionCard extends StatelessWidget {
  final WorkSession session;
  final VoidCallback onTap;

  const SessionCard({super.key, required this.session, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Format times
    final startTime = DateFormat('hh:mm a').format(session.startTime);
    final endTime =
        session.endTime != null
            ? DateFormat('hh:mm a').format(session.endTime!)
            : 'Ongoing';

    // Calculate duration
    final duration =
        session.endTime != null
            ? session.endTime!.difference(session.startTime)
            : DateTime.now().difference(session.startTime);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: isDark ? 4 : 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Time Range
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$startTime - $endTime',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          session.status == 'active'
                              ? Colors.green.withOpacity(0.1)
                              : Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            session.status == 'active'
                                ? Colors.green
                                : Colors.blue,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      session.status == 'active' ? 'Active' : 'Completed',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            session.status == 'active'
                                ? Colors.green
                                : Colors.blue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Duration
              Text(
                'Duration: ${hours}h ${minutes}m',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 16),

              // Stats Row
              Row(
                children: [
                  // Distance
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.route,
                      label: 'Distance',
                      value: '${session.totalDistance.toStringAsFixed(1)} KM',
                      color: Colors.blue,
                      theme: theme,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Leads
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.people,
                      label: 'Leads',
                      value: '${session.leadsAdded}',
                      color: Colors.green,
                      theme: theme,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Stops
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.location_on,
                      label: 'Stops',
                      value: '${session.totalStops}',
                      color: Colors.orange,
                      theme: theme,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required ThemeData theme,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 10,
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
}
