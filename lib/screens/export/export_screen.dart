import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/lead_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../services/export_service.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({Key? key}) : super(key: key);

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  final ExportService _exportService = ExportService();
  bool _isExporting = false;
  String? _selectedPriority; // Now maps to BusinessType
  DateTimeRange? _selectedDateRange;

  // Filter Leads Logic
  List<LeadModel> _filterLeads(List<LeadModel> leads) {
    return leads.where((lead) {
      // 1. Priority Filter (ResourceType)
      if (_selectedPriority != null && lead.priority != _selectedPriority) {
        return false;
      }

      // 2. Date Range Filter
      if (_selectedDateRange != null) {
        if (lead.createdAt.isBefore(_selectedDateRange!.start) ||
            lead.createdAt.isAfter(
              _selectedDateRange!.end.add(const Duration(days: 1)),
            )) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: const Color(0xFFE65100), // Orange
              onPrimary: Colors.white,
              surface: Theme.of(context).scaffoldBackgroundColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
    }
  }

  Future<void> _exportLeads(List<LeadModel> leads, bool isPdf) async {
    if (leads.isEmpty) return;

    setState(() => _isExporting = true);

    Map<String, dynamic> result;
    if (isPdf) {
      result = await _exportService.exportToPDF(leads);
    } else {
      result = await _exportService.exportToExcel(leads);
    }

    setState(() => _isExporting = false);

    if (mounted) {
      if (result['success']) {
        _showSuccessDialog(
          isPdf ? 'PDF Export Ready' : 'Excel Export Ready',
          'File has been generated successfully.',
          result['filePath'],
          result['fileName'],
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

  void _showSuccessDialog(
    String title,
    String message,
    String filePath,
    String fileName,
  ) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: Colors.green,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: GoogleFonts.outfit()),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).dividerColor.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        size: 20,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          fileName,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Close',
                  style: GoogleFonts.outfit(color: Colors.grey),
                ),
              ),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _exportService.shareFile(filePath, fileName);
                },
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text('Share', style: GoogleFonts.outfit()),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE65100),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final leadProvider = context.watch<LeadProvider>();
    final user = authProvider.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (user == null) {
      return Scaffold(
        body: Center(child: Text('Please login', style: GoogleFonts.outfit())),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      // Add a subtle gradient background for depth
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors:
                isDark
                    ? [const Color(0xFF1E1E1E), const Color(0xFF000000)]
                    : [
                      const Color(0xFFFFF3E0).withValues(alpha: 0.3),
                      const Color(0xFFFAFAFA),
                    ],
          ),
        ),
        child: StreamBuilder<List<LeadModel>>(
          stream: leadProvider.getLeadsStream(user.companyId),
          builder: (context, snapshot) {
            final allLeads = snapshot.data ?? [];
            final filteredLeads = _filterLeads(allLeads);
            final isLoading =
                snapshot.connectionState == ConnectionState.waiting;

            return CustomScrollView(
              slivers: [
                // 1. Gradient Sliver App Bar
                SliverAppBar(
                  expandedHeight: 140,
                  // Reduced height
                  pinned: true,
                  backgroundColor: theme.scaffoldBackgroundColor,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors:
                              isDark
                                  ? [
                                    const Color(0xFF1E1E1E),
                                    const Color(0xFF000000),
                                  ]
                                  : [
                                    const Color(0xFFFFF3E0),
                                    const Color(0xFFFFFFFF),
                                  ],
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Export Data',
                                style: GoogleFonts.outfit(
                                  fontSize: 28, // Slightly smaller
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                'Generate reports for your team',
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  leading: IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.canvasColor.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),

                // 2. Content
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Stats Card
                        _buildStatsSummary(
                          theme,
                          allLeads.length,
                          filteredLeads.length,
                        ),
                        const SizedBox(height: 24),

                        // Filter Section
                        Text(
                          'FILTERS',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Date Range Picker
                        _buildDateFilter(theme, isDark),
                        const SizedBox(height: 12),

                        // Category Chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildFilterChip(theme, 'All', null),
                              const SizedBox(width: 8),
                              _buildFilterChip(theme, 'Dealers', 'Dealer'),
                              const SizedBox(width: 8),
                              _buildFilterChip(theme, 'Retailers', 'Retailer'),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                theme,
                                'Distributors',
                                'Distributor',
                              ),
                              const SizedBox(width: 8),
                              _buildFilterChip(theme, 'Mnfg', 'Manufacturer'),
                              const SizedBox(width: 8),
                              _buildFilterChip(theme, 'Other', 'Other'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Export Actions
                        Text(
                          'EXPORT ACTIONS',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (isLoading)
                          const Center(child: CircularProgressIndicator())
                        else
                          Row(
                            children: [
                              Expanded(
                                child: _buildExportButton(
                                  theme,
                                  'Excel Report',
                                  'Full data export',
                                  Icons.table_chart_rounded,
                                  const Color(0xFF2E7D32), // Green
                                  () => _exportLeads(filteredLeads, false),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildExportButton(
                                  theme,
                                  'PDF Document',
                                  'Printable summary',
                                  Icons.picture_as_pdf_rounded,
                                  const Color(0xFFC62828), // Red
                                  () => _exportLeads(filteredLeads, true),
                                ),
                              ),
                            ],
                          ),

                        const SizedBox(height: 40), // Bottom padding
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDateFilter(ThemeData theme, bool isDark) {
    String label = 'All time';
    if (_selectedDateRange != null) {
      label =
          '${DateFormat('MMM d').format(_selectedDateRange!.start)} - ${DateFormat('MMM d').format(_selectedDateRange!.end)}';
    }

    return InkWell(
      onTap: _selectDateRange,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.05),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 18,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (_selectedDateRange != null)
              GestureDetector(
                onTap: () => setState(() => _selectedDateRange = null),
                child: Icon(
                  Icons.close,
                  size: 18,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              )
            else
              Icon(
                Icons.arrow_drop_down,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSummary(ThemeData theme, int total, int filtered) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background soft glow - Moved to avoid text intersection
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue.withValues(alpha: 0.05), // More subtle
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: 0.05),
                    blurRadius: 40,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              _buildStatItem(theme, 'Total Database', '$total', Colors.blue),
              // Divider with padding
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  width: 1,
                  height: 48,
                  color: theme.dividerColor.withValues(alpha: 0.5),
                ),
              ),
              _buildStatItem(
                theme,
                'Ready to Export',
                '$filtered',
                const Color(0xFFE65100),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    ThemeData theme,
    String label,
    String value,
    Color color,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center, // Center alignment
        children: [
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 32, // Larger number
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(ThemeData theme, String label, String? value) {
    final isSelected = _selectedPriority == value;
    final activeColor = const Color(0xFFE65100); // Orange

    return InkWell(
      onTap: () => setState(() => _selectedPriority = value),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                isSelected
                    ? activeColor
                    : theme.dividerColor.withValues(alpha: 0.1),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? Colors.white : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildExportButton(
    ThemeData theme,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isExporting ? null : onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 140, // Fixed height for consistency
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.black.withValues(alpha: 0.05),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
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
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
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
}
