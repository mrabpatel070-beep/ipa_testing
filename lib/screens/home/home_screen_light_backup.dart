import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../models/lead_model.dart';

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
        final stats = await leadProvider.getLeadsCountByPriority(
          authProvider.currentUser!.companyId,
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

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Light grey background
      body: RefreshIndicator(
        onRefresh: _loadStats,
        color: AppColors.primaryRed,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildSliverAppBar(user),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 16),
                  _buildWelcomeCard(user),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Analytics Overview'),
                  const SizedBox(height: 16),
                  _buildAnalyticsSection(),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Breakdown by Type'),
                  const SizedBox(height: 16),
                  _buildStatsGrid(),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Quick Actions'),
                  const SizedBox(height: 16),
                  _buildQuickActionsGrid(context),
                  const SizedBox(height: 80), // Bottom padding
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(dynamic user) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: Colors.white,
      elevation: 0,
      title: Text(
        'LeadBook Dashboard',
        style: GoogleFonts.poppins(
          color: AppColors.darkGrey,
          fontWeight: FontWeight.w600,
          fontSize: 20,
        ),
      ),
      actions: [
        if (user?.isAdmin ?? false)
          IconButton(
            icon: CircleAvatar(
              backgroundColor: AppColors.darkGrey.withValues(alpha: 0.1),
              radius: 16,
              child: const Icon(
                Icons.admin_panel_settings,
                size: 20,
                color: AppColors.darkGrey,
              ),
            ),
            tooltip: 'Admin Panel',
            onPressed: () => Navigator.pushNamed(context, '/admin'),
          ),
        IconButton(
          icon: const Icon(
            Icons.notifications_outlined,
            color: AppColors.darkGrey,
          ),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Notifications coming soon!')),
            );
          },
        ),
        IconButton(
          icon: CircleAvatar(
            backgroundColor: AppColors.primaryRed.withValues(alpha: 0.1),
            radius: 16,
            child: const Icon(
              Icons.person,
              size: 20,
              color: AppColors.primaryRed,
            ),
          ),
          onPressed: () => Navigator.pushNamed(context, '/profile'),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildWelcomeCard(dynamic user) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryRed, const Color(0xFFD32F2F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryRed.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back,',
                    style: GoogleFonts.inter(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    user?.name ?? 'User',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  user?.role.toUpperCase() ?? 'STAFF',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.people,
                    color: AppColors.primaryRed,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Leads',
                      style: GoogleFonts.inter(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '${_leadStats['Total'] ?? 0}',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF2D3748),
      ),
    );
  }

  Widget _buildAnalyticsSection() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final total = _leadStats['Total'] ?? 0;
    if (total == 0) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            'No data available yet',
            style: GoogleFonts.inter(color: Colors.grey),
          ),
        ),
      );
    }

    return Container(
      height: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(
                  touchCallback: (FlTouchEvent event, pieTouchResponse) {
                    setState(() {
                      if (!event.isInterestedForInteractions ||
                          pieTouchResponse == null ||
                          pieTouchResponse.touchedSection == null) {
                        _touchedIndex = -1;
                        return;
                      }
                      _touchedIndex =
                          pieTouchResponse.touchedSection!.touchedSectionIndex;
                    });
                  },
                ),
                borderData: FlBorderData(show: false),
                sectionsSpace: 2,
                centerSpaceRadius: 35,
                sections: _showingSections(),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLegendItem(
                  'Dealer',
                  BusinessType.getColor(BusinessType.dealer),
                ),
                _buildLegendItem(
                  'Retailer',
                  BusinessType.getColor(BusinessType.retailer),
                ),
                _buildLegendItem(
                  'Manufacturer',
                  BusinessType.getColor(BusinessType.manufacturer),
                ),
                _buildLegendItem(
                  'Distributor',
                  BusinessType.getColor(BusinessType.distributor),
                ),
                _buildLegendItem(
                  'Other',
                  BusinessType.getColor(BusinessType.other),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _showingSections() {
    return List.generate(5, (i) {
      final isTouched = i == _touchedIndex;
      final double fontSize = isTouched ? 16.0 : 0.0;
      final double radius = isTouched ? 55.0 : 45.0;

      Color color = Colors.grey;
      double value = 0;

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
        title: isTouched ? '${value.toInt()}' : '',
        radius: radius,
        titleStyle: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    });
  }

  Widget _buildLegendItem(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: const Color(0xFF4A5568),
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return LayoutBuilder(
      builder: (context, _) {
        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.3,
          children: [
            _buildStatCard(
              title: 'Dealers',
              count: _leadStats['Dealer'] ?? 0,
              icon: Icons.store,
              color: BusinessType.getColor(BusinessType.dealer),
            ),
            _buildStatCard(
              title: 'Retailers',
              count: _leadStats['Retailer'] ?? 0,
              icon: Icons.shopping_bag,
              color: BusinessType.getColor(BusinessType.retailer),
            ),
            _buildStatCard(
              title: 'Manufacturers',
              count: _leadStats['Manufacturer'] ?? 0,
              icon: Icons.precision_manufacturing,
              color: BusinessType.getColor(BusinessType.manufacturer),
            ),
            _buildStatCard(
              title: 'Distributors',
              count: _leadStats['Distributor'] ?? 0,
              icon: Icons.local_shipping,
              color: BusinessType.getColor(BusinessType.distributor),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                count.toString(),
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2D3748),
                ),
              ),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: const Color(0xFF718096),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            context,
            icon: Icons.person_add,
            label: 'Add Lead',
            color: AppColors.primaryRed,
            onTap: () async {
              final result = await Navigator.pushNamed(context, '/add-lead');
              if (result == true && mounted) _loadStats();
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionButton(
            context,
            icon: Icons.list_alt,
            label: 'All Leads',
            color: AppColors.secondaryYellow,
            onTap: () async {
              await Navigator.pushNamed(context, '/leads-list');
              if (mounted) _loadStats();
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionButton(
            context,
            icon: Icons.file_download,
            label: 'Export',
            color: AppColors.success,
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
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF4A5568),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
