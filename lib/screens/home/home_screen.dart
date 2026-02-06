import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/location_tracking_provider.dart';
import '../../models/lead_model.dart';
import '../../core/responsiveness/screen_utils.dart';
import '../../core/theme/app_dimens.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  Map<String, int> _leadStats = {
    'Total': 0,
    'Dealer': 0,
    'Retailer': 0,
    'Manufacturer': 0,
    'Distributor': 0,
    'Other': 0,
  };
  bool _isLoading = true;
  int _touchedIndex = -1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final leadProvider = context.read<LeadProvider>();

      if (authProvider.currentUser != null) {
        final user = authProvider.currentUser!;
        final stats = await leadProvider.getLeadsCountByPriority(
          user.companyId,
          userId: user.isStaff ? user.uid : null,
        );
        if (mounted) {
          setState(() {
            _leadStats = stats;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: _loadStats,
        color: theme.colorScheme.secondary,
        backgroundColor: theme.cardColor,
        child: CustomScrollView(
          key: const PageStorageKey<String>('homeScreenScrollPosition'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildSliverAppBar(user, theme),
            SliverPadding(
              padding: EdgeInsets.symmetric(
                horizontal:
                    ScreenUtils.width(context) > AppDimens.maxContentWidth
                        ? (ScreenUtils.width(context) -
                                AppDimens.maxContentWidth) /
                            2
                        : 16.0,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 16),
                  _buildWelcomeHeader(user, theme),
                  const SizedBox(height: 24),
                  // Session Card
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: _buildSessionCard(context, theme, isDark),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Overview Section
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionHeader('Overview', theme),
                          const SizedBox(height: 12),
                          _buildAnalyticsSection(theme, isDark),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Categories Section (Full Width up to 1200)
                  _buildSectionHeader('Categories', theme),
                  const SizedBox(height: 12),
                  _buildStatsGrid(theme, isDark, user),
                  const SizedBox(height: 24),

                  // Quick Actions Section
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionHeader('Quick Actions', theme),
                          const SizedBox(height: 12),
                          _buildQuickActionsGrid(context, theme, isDark),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 120,
                  ), // Adjusted bottom padding for floating nav bar
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(dynamic user, ThemeData theme) {
    return SliverAppBar(
      pinned: true,
      centerTitle: false, // Force left alignment
      // Use scaffold background color so it merges with body
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 0,
      title: Text(
        'LeadBook',
        style: GoogleFonts.outfit(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.bold,
          fontSize: 22,
          letterSpacing: 0.5,
        ),
      ),
      actions: [
        if (user?.isAdmin ?? false)
          _buildAppBarIcon(
            icon: Icons.admin_panel_settings,
            tooltip: 'Admin Panel',
            onTap: () => Navigator.pushNamed(context, '/admin'),
            isHighlight: true,
            theme: theme,
          ),
        _buildAppBarIcon(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Notifications coming soon!')),
            );
          },
          theme: theme,
        ),
        _buildAppBarIcon(
          icon: Icons.person_outline_rounded,
          tooltip: 'Profile',
          onTap: () => Navigator.pushNamed(context, '/profile'),
          theme: theme,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildAppBarIcon({
    required IconData icon,
    required VoidCallback onTap,
    required ThemeData theme,
    String? tooltip,
    bool isHighlight = false,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = theme.colorScheme.secondary;
    final iconColor = theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color:
                isHighlight
                    ? accentColor.withValues(alpha: 0.2)
                    : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
            shape: BoxShape.circle,
            border: Border.all(
              color:
                  isHighlight
                      ? accentColor
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.05)),
              width: 1,
            ),
            boxShadow:
                isDark
                    ? []
                    : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
          ),
          child: Icon(
            icon,
            size: 20,
            color: isHighlight ? accentColor : iconColor,
          ),
        ),
        tooltip: tooltip,
        onPressed: onTap,
      ),
    );
  }

  Widget _buildWelcomeHeader(dynamic user, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hello,',
          style: GoogleFonts.outfit(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              user?.name ?? 'User',
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: theme.colorScheme.secondary.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                user?.role.toUpperCase() ?? 'STAFF',
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurface,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildAnalyticsSection(ThemeData theme, bool isDark) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: theme.colorScheme.secondary),
      );
    }

    final total = _leadStats['Total'] ?? 0;
    if (total == 0) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color:
                isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.05),
          ),
          boxShadow:
              isDark
                  ? []
                  : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
        ),
        child: Center(
          child: Text(
            'No data available',
            style: GoogleFonts.outfit(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow:
            isDark
                ? []
                : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.pushNamed(context, '/analytics'),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  flex: 1,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (
                              FlTouchEvent event,
                              pieTouchResponse,
                            ) {
                              // Disable touch here to prevent conflict with InkWell or just let it pass
                            },
                          ),
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 4,
                          centerSpaceRadius: 40,
                          sections: _showingSections(),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$total',
                            style: GoogleFonts.outfit(
                              color: theme.colorScheme.onSurface,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Leads',
                            style: GoogleFonts.outfit(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.5,
                              ),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(
                        'Dealers',
                        BusinessType.getColor(BusinessType.dealer),
                        theme,
                      ),
                      _buildLegendItem(
                        'Retailers',
                        BusinessType.getColor(BusinessType.retailer),
                        theme,
                      ),
                      _buildLegendItem(
                        'Mnfg',
                        BusinessType.getColor(BusinessType.manufacturer),
                        theme,
                      ),
                      _buildLegendItem(
                        'Dist',
                        BusinessType.getColor(BusinessType.distributor),
                        theme,
                      ),
                      _buildLegendItem(
                        'Other',
                        BusinessType.getColor(BusinessType.other),
                        theme,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<PieChartSectionData> _showingSections() {
    return List.generate(5, (i) {
      final isTouched = i == _touchedIndex;
      final double radius = isTouched ? 25.0 : 20.0;

      double value = 0;
      Color color = Colors.grey;

      switch (i) {
        case 0:
          value = (_leadStats['Dealer'] ?? 0).toDouble();
          color = BusinessType.getColor(BusinessType.dealer);
          break;
        case 1:
          value = (_leadStats['Retailer'] ?? 0).toDouble();
          color = BusinessType.getColor(BusinessType.retailer);
          break;
        case 2:
          value = (_leadStats['Manufacturer'] ?? 0).toDouble();
          color = BusinessType.getColor(BusinessType.manufacturer);
          break;
        case 3:
          value = (_leadStats['Distributor'] ?? 0).toDouble();
          color = BusinessType.getColor(BusinessType.distributor);
          break;
        case 4:
          value = (_leadStats['Other'] ?? 0).toDouble();
          color = BusinessType.getColor(BusinessType.other);
          break;
      }

      if (value == 0) {
        return PieChartSectionData(
          color: Colors.transparent,
          value: 0,
          radius: 0,
          title: '',
        );
      }

      return PieChartSectionData(
        color: color,
        value: value,
        title: '',
        radius: radius,
      );
    });
  }

  Widget _buildLegendItem(String title, Color color, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.outfit(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(ThemeData theme, bool isDark, dynamic user) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          crossAxisCount: AppDimens.gridCount(context), // Adaptive count
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: ScreenUtils.isMobile(context) ? 1.1 : 1.3,
          children: [
            _buildStatCard(
              title: 'Dealers',
              count: _leadStats['Dealer'] ?? 0,
              icon: Icons.store_rounded,
              color: BusinessType.getColor(BusinessType.dealer),
              theme: theme,
              isDark: isDark,
              onTap:
                  () => _navigateToCategory(
                    BusinessType.dealer,
                    user?.companyId ?? '',
                  ),
            ),
            _buildStatCard(
              title: 'Retailers',
              count: _leadStats['Retailer'] ?? 0,
              icon: Icons.shopping_bag_rounded,
              color: BusinessType.getColor(BusinessType.retailer),
              theme: theme,
              isDark: isDark,
              onTap:
                  () => _navigateToCategory(
                    BusinessType.retailer,
                    user?.companyId ?? '',
                  ),
            ),
            _buildStatCard(
              title: 'Manufacturing',
              count: _leadStats['Manufacturer'] ?? 0,
              icon: Icons.precision_manufacturing_rounded,
              color: BusinessType.getColor(BusinessType.manufacturer),
              theme: theme,
              isDark: isDark,
              onTap:
                  () => _navigateToCategory(
                    BusinessType.manufacturer,
                    user?.companyId ?? '',
                  ),
            ),
            _buildStatCard(
              title: 'Distributors',
              count: _leadStats['Distributor'] ?? 0,
              icon: Icons.local_shipping_rounded,
              color: BusinessType.getColor(BusinessType.distributor),
              theme: theme,
              isDark: isDark,
              onTap:
                  () => _navigateToCategory(
                    BusinessType.distributor,
                    user?.companyId ?? '',
                  ),
            ),
          ],
        );
      },
    );
  }

  void _navigateToCategory(String category, String companyId) {
    if (companyId.isEmpty) return;
    Navigator.pushNamed(
      context,
      '/category-detail',
      arguments: {'category': category, 'companyId': companyId},
    ).then((_) => _loadStats()); // Refresh stats when returning
  }

  Widget _buildStatCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
    required ThemeData theme,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radiusL),
        child: Container(
          decoration: BoxDecoration(
            // Removed color from here to allow InkWell ripple on Material
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(AppDimens.radiusL),
            border: Border.all(
              color:
                  isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.black.withValues(alpha: 0.05),
            ),
            boxShadow:
                isDark
                    ? []
                    : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
          ),
          padding: EdgeInsets.all(
            AppDimens.paddingS(context),
          ), // Responsive padding
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimens.radiusM),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    // Fixed: Added FittedBox to adapt very large numbers
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$count',
                      style: GoogleFonts.outfit(
                        fontSize: ScreenUtils.isMobile(context) ? 28 : 32,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: ScreenUtils.isMobile(context) ? 12 : 14,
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

  Widget _buildQuickActionsGrid(
    BuildContext context,
    ThemeData theme,
    bool isDark,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            context,
            icon: Icons.person_add_rounded,
            label: 'Add Lead',
            isPrimary: true,
            theme: theme,
            isDark: isDark,
            onTap: () async {
              final result = await Navigator.pushNamed(context, '/add-lead');
              if (result == true && mounted) _loadStats();
            },
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildActionButton(
            context,
            icon: Icons.list_alt_rounded,
            label: 'View All',
            theme: theme,
            isDark: isDark,
            onTap: () async {
              await Navigator.pushNamed(context, '/leads-list');
              if (mounted) _loadStats();
            },
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildActionButton(
            context,
            icon: Icons.file_download_outlined,
            label: 'Export',
            theme: theme,
            isDark: isDark,
            onTap: () => Navigator.pushNamed(context, '/export'),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required ThemeData theme,
    required bool isDark,
    bool isPrimary = false,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
          decoration: BoxDecoration(
            color: isPrimary ? theme.colorScheme.secondary : theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border:
                isPrimary
                    ? null
                    : Border.all(
                      color:
                          isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.black.withValues(alpha: 0.05),
                    ),
            boxShadow:
                isPrimary
                    ? [
                      BoxShadow(
                        color: theme.colorScheme.secondary.withValues(
                          alpha: 0.3,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                    : (isDark
                        ? []
                        : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isPrimary ? Colors.white : theme.colorScheme.onSurface,
                size: 26,
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isPrimary ? Colors.white : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSessionCard(BuildContext context, ThemeData theme, bool isDark) {
    return _BouncyCard(
      onTap: () => Navigator.pushNamed(context, '/follow-up-leads'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              const Color(0xFFFF6D00), // Brand Orange
              const Color(0xFFFF9100), // Lighter Orange
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF6D00).withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_today_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Today's Follow-Ups",
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'View and manage your scheduled calls',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BouncyCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _BouncyCard({required this.child, required this.onTap});

  @override
  State<_BouncyCard> createState() => _BouncyCardState();
}

class _BouncyCardState extends State<_BouncyCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
    );
  }
}
