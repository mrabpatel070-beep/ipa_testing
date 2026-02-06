import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:leadbook/services/firestore_service.dart';
import 'package:leadbook/providers/auth_provider.dart';

import 'package:leadbook/services/export_service.dart';

class TrackingPerformanceScreen extends StatefulWidget {
  const TrackingPerformanceScreen({super.key});

  @override
  State<TrackingPerformanceScreen> createState() =>
      _TrackingPerformanceScreenState();
}

class _TrackingPerformanceScreenState extends State<TrackingPerformanceScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final ExportService _exportService = ExportService();
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  List<Map<String, dynamic>> _stats = [];
  bool _isLoading = false;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    setState(() {
      _isLoading = true;
    });

    final stats = await _firestoreService.getPerformanceStats(
      user.companyId,
      _startDate,
      _endDate,
    );

    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
  }

  Future<void> _exportReport() async {
    if (_stats.isEmpty) return;

    setState(() => _isExporting = true);

    final result = await _exportService.exportTrackingStatsToExcel(
      _stats,
      _startDate,
      _endDate,
    );

    if (mounted) {
      setState(() => _isExporting = false);

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Report exported: ${result['fileName']}'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'Share',
              textColor: Colors.white,
              onPressed: () {
                _exportService.shareFile(
                  result['filePath'],
                  result['fileName'],
                );
              },
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFFF6D00),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _fetchStats();
    }
  }

  double _getChartMaxY() {
    if (_stats.isEmpty) return 100;
    double maxVal = 0;
    for (var stat in _stats) {
      final leads = (stat['totalLeads'] as num).toDouble();
      final dist = (stat['totalDistance'] as num).toDouble();
      if (leads > maxVal) maxVal = leads;
      if (dist > maxVal) maxVal = dist;
    }
    return maxVal * 1.2; // Add 20% buffer
  }

  Widget _buildLegendItem(String label, Color color, ThemeData theme) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Removed unused isDark variable to fix lint

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Performance Analytics',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: theme.colorScheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isExporting)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(right: 16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: Icon(
                Icons.download_rounded,
                color: theme.colorScheme.primary,
              ),
              tooltip: 'Export Report',
              onPressed: _exportReport,
            ),
          IconButton(
            icon: Icon(
              Icons.date_range_rounded,
              color: theme.colorScheme.primary,
            ),
            onPressed: () => _selectDateRange(context),
          ),
        ],
      ),
      body:
          _isLoading
              ? Center(
                child: CircularProgressIndicator(
                  color: theme.colorScheme.primary,
                ),
              )
              : _stats.isEmpty
              ? Center(
                child: Text(
                  'No data found for this period',
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                ),
              )
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date Range Display
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: theme.dividerColor.withOpacity(0.1),
                          ),
                        ),
                        child: Text(
                          '${DateFormat('MMM d').format(_startDate)} - ${DateFormat('MMM d').format(_endDate)}',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 1. Bar Chart (Leads vs Distance)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Performance Overview',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Row(
                          children: [
                            _buildLegendItem(
                              'Leads',
                              const Color(0xFFFF6D00),
                              theme,
                            ),
                            const SizedBox(width: 12),
                            _buildLegendItem(
                              'Distance (km)',
                              Colors.blueAccent,
                              theme,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 250,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY:
                              _getChartMaxY(), // Dynamic max based on both datasets
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (group) => Colors.black87,
                              getTooltipItem: (
                                group,
                                groupIndex,
                                rod,
                                rodIndex,
                              ) {
                                final stat = _stats[group.x.toInt()];
                                String label;
                                String value;
                                if (rodIndex == 0) {
                                  label = 'Leads';
                                  value = '${stat['totalLeads']}';
                                } else {
                                  label = 'Distance';
                                  value =
                                      '${(stat['totalDistance'] as double).toStringAsFixed(1)} km';
                                }
                                return BarTooltipItem(
                                  '$label: $value',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  if (value.toInt() >= 0 &&
                                      value.toInt() < _stats.length &&
                                      value.toInt() < 5) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Text(
                                        (_stats[value.toInt()]['userName']
                                                as String)
                                            .split(' ')
                                            .first,
                                        style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.6),
                                        ),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          barGroups:
                              _stats.take(5).toList().asMap().entries.map((
                                entry,
                              ) {
                                final index = entry.key;
                                final stat = entry.value;
                                return BarChartGroupData(
                                  x: index,
                                  barsSpace: 4, // Space between bars in group
                                  barRods: [
                                    // Leads Rod
                                    BarChartRodData(
                                      toY:
                                          (stat['totalLeads'] as int)
                                              .toDouble(),
                                      color: const Color(0xFFFF6D00),
                                      width: 12,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                    // Distance Rod
                                    BarChartRodData(
                                      toY:
                                          (stat['totalDistance'] as num)
                                              .toDouble(),
                                      color: Colors.blueAccent,
                                      width: 12,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // 2. Leaderboard List
                    Text(
                      'Leaderboard',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _stats.length,
                      itemBuilder: (context, index) {
                        final stat = _stats[index];
                        final isTop3 = index < 3;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border:
                                isTop3
                                    ? Border.all(
                                      color: const Color(
                                        0xFFFF6D00,
                                      ).withOpacity(0.3),
                                      width: 1.5,
                                    )
                                    : null,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              // Rank
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color:
                                      isTop3
                                          ? const Color(
                                            0xFFFF6D00,
                                          ).withOpacity(0.1)
                                          : theme.colorScheme.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '#${index + 1}',
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        isTop3
                                            ? const Color(0xFFFF6D00)
                                            : theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),

                              // User Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      stat['userName'],
                                      style: GoogleFonts.outfit(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                    Text(
                                      '${stat['sessionCount']} Sessions • ${(stat['totalDistance'] as double).toStringAsFixed(1)} km',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: theme.colorScheme.onSurface
                                            .withOpacity(0.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Metric (Leads)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${stat['totalLeads']}',
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  Text(
                                    'Leads',
                                    style: GoogleFonts.outfit(
                                      fontSize: 10,
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
    );
  }
}
