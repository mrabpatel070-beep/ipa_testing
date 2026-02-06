import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../models/lead_model.dart';

class UserDetailScreen extends StatefulWidget {
  final UserModel user;
  final String companyId;

  const UserDetailScreen({
    super.key,
    required this.user,
    required this.companyId,
  });

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  String _selectedCategory = 'All';
  final List<String> _categories = [
    'All',
    'Dealer',
    'Distributor',
    'Retailer',
    'End User',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.user.name,
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // User Info Header
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.primary.withOpacity(0.2),
                ),
              ),
            ),
            child: Column(
              children: [
                // Avatar
                CircleAvatar(
                  radius: 40,
                  backgroundColor: theme.colorScheme.primary,
                  child: Text(
                    widget.user.name[0].toUpperCase(),
                    style: GoogleFonts.outfit(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Name & Email
                Text(
                  widget.user.name,
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.user.email,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 8),

                // Role Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getRoleColor(widget.user.role).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _getRoleColor(widget.user.role)),
                  ),
                  child: Text(
                    widget.user.role,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _getRoleColor(widget.user.role),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Account Info Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildInfoItem(
                      icon: Icons.calendar_today,
                      label: 'Joined',
                      value: DateFormat(
                        'MMM d, yyyy',
                      ).format(widget.user.createdAt),
                      theme: theme,
                    ),
                    _buildInfoItem(
                      icon: Icons.access_time,
                      label: 'Last Login',
                      value:
                          widget.user.lastLogin != null
                              ? DateFormat(
                                'MMM d, HH:mm',
                              ).format(widget.user.lastLogin!)
                              : 'Never',
                      theme: theme,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Category Filter
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                    labelStyle: GoogleFonts.outfit(
                      color:
                          isSelected
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    backgroundColor: theme.colorScheme.surface,
                    selectedColor: theme.colorScheme.primary,
                    checkmarkColor: Colors.white,
                  ),
                );
              },
            ),
          ),

          // Leads List with Stats
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getLeadsStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final leads =
                    snapshot.data!.docs
                        .map(
                          (doc) => LeadModel.fromMap(
                            doc.data() as Map<String, dynamic>,
                            doc.id,
                          ),
                        )
                        .toList();

                if (leads.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 80,
                          color: theme.colorScheme.onSurface.withOpacity(0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Leads Found',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    // Stats Summary
                    _buildStatsRow(leads, theme),

                    // Leads List
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: leads.length,
                        itemBuilder: (context, index) {
                          return _buildLeadCard(leads[index], theme, isDark);
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
    required ThemeData theme,
  }) {
    return Column(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12,
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildStatsRow(List<LeadModel> leads, ThemeData theme) {
    final businessTypeCount = <String, int>{};
    final interestCount = <String, int>{};

    for (var lead in leads) {
      businessTypeCount[lead.priority] =
          (businessTypeCount[lead.priority] ?? 0) + 1;
      if (lead.interestLevel != null) {
        interestCount[lead.interestLevel!] =
            (interestCount[lead.interestLevel!] ?? 0) + 1;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.onSurface.withOpacity(0.1),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem('Total', leads.length.toString(), Colors.blue, theme),
          _buildStatItem(
            'Strong Interest',
            (interestCount['Strong'] ?? 0).toString(),
            Colors.red,
            theme,
          ),
          _buildStatItem(
            'Dealers',
            (businessTypeCount['Dealer'] ?? 0).toString(),
            Colors.green,
            theme,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    Color color,
    ThemeData theme,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12,
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildLeadCard(LeadModel lead, ThemeData theme, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getCategoryColor(lead.priority).withOpacity(0.2),
          child: Text(
            lead.company[0].toUpperCase(),
            style: GoogleFonts.outfit(
              color: _getCategoryColor(lead.priority),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          lead.company,
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${lead.priority} • ${lead.name}',
          style: GoogleFonts.outfit(fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getPriorityColor(lead.priority).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                lead.priority,
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _getPriorityColor(lead.priority),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('MMM d').format(lead.createdAt),
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Stream<QuerySnapshot> _getLeadsStream() {
    var query = FirebaseFirestore.instance
        .collection('companies')
        .doc(widget.companyId)
        .collection('leads')
        .where('addedBy', isEqualTo: widget.user.uid)
        .orderBy('createdAt', descending: true);

    if (_selectedCategory != 'All') {
      query = query.where('priority', isEqualTo: _selectedCategory);
    }

    return query.snapshots();
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.purple;
      case 'staff':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Color _getCategoryColor(String businessType) {
    switch (businessType) {
      case 'Dealer':
        return Colors.green;
      case 'Distributor':
        return Color(0xFFE64A19);
      case 'Retailer':
        return Colors.blue;
      case 'Manufacturer':
        return Color(0xFF7B1FA2);
      default:
        return Colors.grey;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }
}
