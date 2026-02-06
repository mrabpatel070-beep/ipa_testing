import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/lead_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../widgets/lead_card.dart';
import '../../widgets/priority_badge.dart';
import 'lead_detail_screen.dart';
import 'add_lead_screen.dart';

class LeadsListScreen extends StatefulWidget {
  final String? initialPriority;
  final bool onlyMyLeads;
  final bool thisMonthOnly;
  final bool importantOnly;

  const LeadsListScreen({
    super.key,
    this.initialPriority,
    this.onlyMyLeads = false,
    this.thisMonthOnly = false,
    this.importantOnly = false,
  });

  @override
  State<LeadsListScreen> createState() => _LeadsListScreenState();
}

class _LeadsListScreenState extends State<LeadsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _filterPriority;
  LeadStatus? _filterStatus;

  @override
  void initState() {
    super.initState();
    if (widget.initialPriority != null) {
      _filterPriority = widget.initialPriority;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  final Color orangeAccent = Colors.deepOrangeAccent;

  void _showFilterDialog(ThemeData theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter by Type',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _buildFilterOption('All', null, theme),
                  for (String type in BusinessType.all)
                    _buildFilterOption(type, type, theme),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Filter by Status',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _buildStatusFilterOption('All', null, theme),
                  for (LeadStatus status in LeadStatus.values)
                    _buildStatusFilterOption(status.label, status, theme),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterOption(String label, String? value, ThemeData theme) {
    bool isSelected = _filterPriority == value;
    return InkWell(
      onTap: () {
        setState(() {
          _filterPriority = value;
        });
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.secondary : theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
            isSelected
                ? theme.colorScheme.secondary
                : theme.dividerColor.withValues(alpha: 0.1),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: isSelected ? Colors.white : theme.colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusFilterOption(
      String label,
      LeadStatus? value,
      ThemeData theme,
      ) {
    bool isSelected = _filterStatus == value;
    return InkWell(
      onTap: () {
        setState(() {
          _filterStatus = value;
        });
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.secondary : theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
            isSelected
                ? theme.colorScheme.secondary
                : theme.dividerColor.withValues(alpha: 0.1),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: isSelected ? Colors.white : theme.colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  List<LeadModel> _filterLeads(List<LeadModel> leads) {
    List<LeadModel> filtered = leads;

    // Filter by This Month logic
    if (widget.thisMonthOnly) {
      final now = DateTime.now();
      filtered =
          filtered.where((lead) {
            return lead.createdAt.year == now.year &&
                lead.createdAt.month == now.month;
          }).toList();
    }

    // Filter by Important (Dealer, Retailer, Manufacturer, Distributor)
    if (widget.importantOnly) {
      filtered =
          filtered.where((lead) {
            return lead.priority == BusinessType.dealer ||
                lead.priority == BusinessType.retailer ||
                lead.priority == BusinessType.manufacturer ||
                lead.priority == BusinessType.distributor;
          }).toList();
    }

    // Filter by priority
    if (_filterPriority != null) {
      filtered =
          filtered.where((lead) => lead.priority == _filterPriority).toList();
    }

    // Filter by status
    if (_filterStatus != null) {
      filtered =
          filtered.where((lead) => lead.status == _filterStatus).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered =
          filtered.where((lead) {
            String query = _searchQuery.toLowerCase();
            return lead.name.toLowerCase().contains(query) ||
                lead.company.toLowerCase().contains(query) ||
                lead.phone.contains(query) ||
                lead.city.toLowerCase().contains(query);
          }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final leadProvider = context.watch<LeadProvider>();
    final user = authProvider.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // ... (keep gradientColors and orangeAccent)

    if (user == null) {
      // ... (keep login check)
      return Scaffold(
        body: Center(
          child: Text(
            'Please login',
            style: TextStyle(color: theme.colorScheme.onSurface),
          ),
        ),
      );
    }

    // Determine the title based on filters
    String title = 'All Leads';
    if (widget.onlyMyLeads) title = 'My Leads';
    if (widget.thisMonthOnly) title = 'This Month\'s Leads';
    if (widget.importantOnly) title = 'Important Leads';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        // ... (keep decoration)
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                isDark ? const Color(0xFF1E1E1E) : const Color(0xFFFFFFFF),
                isDark ? const Color(0xFF000000) : const Color(0xFFF5F7FA),
              ], // Simplified for brevity in replace, ensure proper values
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          title, // Use dynamic title
          style: GoogleFonts.outfit(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),

        actions: [
          // Filter Button
          // ... (keep existing filter button code)
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: Stack(
                children: [
                  // ... (keep existing icon stack)
                  Icon(
                    Icons.filter_list_rounded,
                    color: theme.colorScheme.onSurface,
                  ),
                ],
              ),
              onPressed: () => _showFilterDialog(theme),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<LeadModel>>(
        // Logic:
        // If widget.onlyMyLeads is true, ALWAYS filter by user.uid
        // Else if user.isStaff is true, filter by user.uid (standard logic)
        // Else (Admin looking at global list), filter by null (all leads)
        stream: leadProvider.getLeadsStream(
          user.companyId,
          userId: (widget.onlyMyLeads || user.isStaff) ? user.uid : null,
        ),
        builder: (context, snapshot) {
          // ... (keep existing builder logic)

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: orangeAccent),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading leads',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            );
          }

          List<LeadModel> allLeads = snapshot.data ?? [];
          List<LeadModel> filteredLeads = _filterLeads(allLeads);

          return Column(
            children: [
              // Search Bar
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color:
                      isDark
                          ? Colors.black.withValues(alpha: 0.2)
                          : Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  style: GoogleFonts.outfit(color: theme.colorScheme.onSurface),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search leads...',
                    hintStyle: GoogleFonts.outfit(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: orangeAccent, // Orange Icon
                    ),
                    suffixIcon:
                    _searchQuery.isNotEmpty
                        ? IconButton(
                      icon: Icon(
                        Icons.clear_rounded,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                        });
                      },
                    )
                        : null,
                    filled: true,
                    fillColor: Colors.transparent, // Handled by container
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                  ),
                ),
              ),

              // Active Filters Display
              if (_filterPriority != null || _filterStatus != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 0,
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Text(
                        'Filtered by:',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_filterPriority != null)
                                PriorityBadge(priority: _filterPriority!),
                              if (_filterPriority != null &&
                                  _filterStatus != null)
                                const SizedBox(width: 8),
                              if (_filterStatus != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _filterStatus!.color.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _filterStatus!.color.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    _filterStatus!.label,
                                    style: GoogleFonts.outfit(
                                      color: _filterStatus!.color,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _filterPriority = null;
                            _filterStatus = null;
                          });
                        },
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('Clear'),
                        style: TextButton.styleFrom(
                          foregroundColor: orangeAccent,
                          textStyle: GoogleFonts.outfit(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Main List Content
              Expanded(
                child:
                filteredLeads.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        allLeads.isEmpty
                            ? Icons.people_outline_rounded
                            : Icons.search_off_rounded,
                        size: 80,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.3,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        allLeads.isEmpty
                            ? 'No Leads Yet'
                            : 'No Results Found',
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        allLeads.isEmpty
                            ? 'Add your first lead to get started!'
                            : 'Try adjusting your search or filters',
                        style: GoogleFonts.outfit(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                      if (allLeads.isEmpty) ...[
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => const AddLeadScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add First Lead'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: orangeAccent,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                )
                    : RefreshIndicator(
                  color: orangeAccent,
                  backgroundColor: theme.cardColor,
                  onRefresh: () async {
                    await Future.delayed(
                      const Duration(milliseconds: 500),
                    );
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.only(
                      bottom: 120,
                    ), // Space for floating nav bar
                    itemCount: filteredLeads.length,
                    itemBuilder: (context, index) {
                      final lead = filteredLeads[index];
                      return LeadCard(
                        lead: lead,
                        showAddedBy: user.isAdmin,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) =>
                                  LeadDetailScreen(lead: lead),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
