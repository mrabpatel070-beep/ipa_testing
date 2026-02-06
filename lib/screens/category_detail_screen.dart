import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/lead_model.dart';
import '../providers/auth_provider.dart';
import '../providers/lead_provider.dart';
import '../widgets/lead_card.dart';
import 'leads/lead_detail_screen.dart';

class CategoryDetailScreen extends StatelessWidget {
  final String category;
  final String companyId;

  const CategoryDetailScreen({
    super.key,
    required this.category,
    required this.companyId,
  });

  @override
  Widget build(BuildContext context) {
    final leadProvider = context.read<LeadProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Get color based on category
    final categoryColor = BusinessType.getColor(category);
    final categoryIcon = BusinessType.getIcon(category);

    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: StreamBuilder<List<LeadModel>>(
        // Use client-side filtering to ensure LeadModel migration logic applies
        stream: leadProvider.getLeadsStream(
          companyId,
          userId: (user != null && user.isStaff) ? user.uid : null,
        ),
        builder: (context, snapshot) {
          final allLeads = snapshot.data ?? [];
          final isLoading = snapshot.connectionState == ConnectionState.waiting;

          // Filter locally: This works because LeadModel converts 'Hot' -> 'Dealer' etc.
          final leads =
              allLeads.where((lead) => lead.priority == category).toList();

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 140,
                pinned: true,
                backgroundColor: theme.scaffoldBackgroundColor,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors:
                                isDark
                                    ? [
                                      categoryColor.withValues(alpha: 0.3),
                                      theme.scaffoldBackgroundColor,
                                    ]
                                    : [
                                      categoryColor.withValues(alpha: 0.1),
                                      Colors.white,
                                    ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: -30,
                        top: -30,
                        child: Icon(
                          categoryIcon,
                          size: 150,
                          color: categoryColor.withValues(alpha: 0.1),
                        ),
                      ),
                    ],
                  ),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: categoryColor.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          categoryIcon,
                          color: categoryColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        category,
                        style: GoogleFonts.outfit(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  centerTitle: false,
                  titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
                ),
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.arrow_back,
                      color: theme.colorScheme.onSurface,
                      size: 20,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              if (isLoading)
                SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: categoryColor),
                  ),
                )
              else if (leads.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          categoryIcon,
                          size: 64,
                          color: theme.disabledColor.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No $category Leads',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final lead = leads[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: LeadCard(
                          lead: lead,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => LeadDetailScreen(lead: lead),
                              ),
                            );
                          },
                        ),
                      );
                    }, childCount: leads.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
