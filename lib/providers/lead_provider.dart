import 'package:flutter/material.dart';
import '../models/lead_model.dart';
import '../models/product_model.dart';
import '../services/firestore_service.dart';

class LeadProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<LeadModel> _leads = [];
  List<ProductModel> _products = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<LeadModel> get leads => _leads;
  List<ProductModel> get products => _products;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Load products
  Future<void> loadProducts(
    String companyId, {
    bool forceRefresh = false,
  }) async {
    // If we have products and don't need to force refresh, return early
    if (!forceRefresh && _products.isNotEmpty) {
      print('📦 Using cached products: ${_products.length}');
      return;
    }

    print(
      '🔄 Loading products for company: $companyId (forceRefresh: $forceRefresh)',
    );

    _isLoading = true;
    notifyListeners();

    try {
      _products = await _firestoreService.getProducts(companyId);
      print('📦 Products loaded: ${_products.length}');

      // If no products exist, initialize default ones
      if (_products.isEmpty) {
        print('⚠️ No products found, initializing defaults...');
        await _firestoreService.initializeDefaultProducts(companyId);
        _products = await _firestoreService.getProducts(companyId);
        print('✅ Default products initialized: ${_products.length}');
      }

      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      print('❌ Error loading products: $e');
      _errorMessage = 'Failed to load products';
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add lead
  Future<String?> addLead({
    required String companyId,
    required LeadModel lead,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Check for duplicate phone number
      bool phoneExists = await _firestoreService.checkPhoneExists(
        companyId,
        lead.phone,
      );

      if (phoneExists) {
        _errorMessage = 'A lead with this phone number already exists';
        _isLoading = false;
        notifyListeners();
        return null;
      }

      final result = await _firestoreService.addLead(
        companyId: companyId,
        lead: lead,
      );

      _isLoading = false;

      if (result['success']) {
        _errorMessage = null;
        notifyListeners();
        return result['leadId'] as String?;
      } else {
        _errorMessage = result['message'];
        notifyListeners();
        return null;
      }
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // Update lead
  Future<bool> updateLead({
    required String companyId,
    required String leadId,
    required LeadModel lead,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _firestoreService.updateLead(
        companyId: companyId,
        leadId: leadId,
        lead: lead,
      );

      _isLoading = false;

      if (result['success']) {
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['message'];
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Delete lead
  Future<bool> deleteLead({
    required String companyId,
    required String leadId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _firestoreService.deleteLead(
        companyId: companyId,
        leadId: leadId,
      );

      _isLoading = false;

      if (result['success']) {
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['message'];
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Get leads stream
  Stream<List<LeadModel>> getLeadsStream(String companyId, {String? userId}) {
    if (userId != null) {
      return _firestoreService.getLeadsByUser(companyId, userId);
    }
    return _firestoreService.getLeads(companyId);
  }

  // Get leads by priority stream
  Stream<List<LeadModel>> getLeadsByPriorityStream(
    String companyId,
    String priority, {
    String? userId,
  }) {
    if (userId != null) {
      // We need to add this method to FirestoreService if not exists,
      // or implement client side filtering for now if simpler,
      // but better to add to service.
      // For now, let's use the service method I'll add.
      return _firestoreService.getLeadsByPriorityAndUser(
        companyId,
        priority,
        userId,
      );
    }
    return _firestoreService.getLeadsByPriority(companyId, priority);
  }

  // Get leads count by priority (UPDATED METHOD)
  Future<Map<String, int>> getLeadsCountByPriority(
    String companyId, {
    String? userId,
  }) async {
    try {
      print('🔄 Getting leads count for company: $companyId (User: $userId)');

      // Try to get from FirestoreService first
      Map<String, int> counts = await _firestoreService.getLeadsCountByPriority(
        companyId,
        userId: userId,
      );

      print('📊 Counts received: $counts');

      // Check if we got valid counts (not all zeros)
      int total = counts.values.fold(0, (sum, count) => sum + count);

      if (total == 0) {
        print('⚠️ All counts are zero, might need to check Firestore data');
      }

      // Ensure all required keys exist
      Map<String, int> finalCounts = {
        'Total': counts['Total'] ?? 0,
        'Dealer': counts['Dealer'] ?? 0,
        'Retailer': counts['Retailer'] ?? 0,
        'Manufacturer': counts['Manufacturer'] ?? 0,
        'Distributor': counts['Distributor'] ?? 0,
        'Other': counts['Other'] ?? 0,
      };

      return finalCounts;
    } catch (e) {
      print('❌ Error getting leads count: $e');
      // Return zero counts on error
      return {
        'Total': 0,
        'Dealer': 0,
        'Retailer': 0,
        'Manufacturer': 0,
        'Distributor': 0,
        'Other': 0,
      };
    }
  }

  // Get today's leads count
  Future<int> getTodayLeadsCount(String companyId, {String? userId}) async {
    return await _firestoreService.getTodayLeadsCount(
      companyId,
      userId: userId,
    );
  }

  // Get analytics data
  Future<Map<String, dynamic>> getLeadsAnalytics(
    String companyId, {
    String? userId,
  }) async {
    try {
      // 1. Get all leads (filtered by user if needed)
      List<LeadModel> leads = [];
      if (userId != null) {
        // We can't use the stream here, so we fetch once or modify FirestoreService to return Future<List>
        // For efficiency, we'll use existing getLeads method logic but as a one-time fetch
        // Or better, just fetch all and filter in memory if the dataset isn't huge (start with this)
        final snapshot =
            await _firestoreService.getLeadsByUser(companyId, userId).first;
        leads = snapshot;
      } else {
        final snapshot = await _firestoreService.getLeads(companyId).first;
        leads = snapshot;
      }

      // 2. Calculate Stats
      int total = leads.length;
      int active =
          leads
              .where(
                (l) =>
                    l.priority != BusinessType.other &&
                    l.priority != 'Cold' && // Legacy support
                    l.priority != 'Other',
              )
              .length;

      // 3. Prepare Chart Data (Last 6 Months)
      Map<String, int> monthlyCounts = {};
      final now = DateTime.now();
      for (int i = 5; i >= 0; i--) {
        final date = DateTime(now.year, now.month - i, 1);
        final key = "${_getMonthName(date.month)}";
        monthlyCounts[key] = 0;
      }

      for (var lead in leads) {
        // Check if lead is within last 6 months
        // Simple logic: check if month key exists in our map
        final key = "${_getMonthName(lead.createdAt.month)}";
        if (monthlyCounts.containsKey(key)) {
          // Note: This simple key logic might collide if we span years (e.g. Jan 2024 vs Jan 2025)
          // For a robust solution, we should check year too, but this is a starting point.
          // Let's refine it to be year-aware if needed, but for "Last 6 months" simplified:
          final diff = now.difference(lead.createdAt).inDays;
          if (diff <= 180) {
            // Only count if it's actually recent
            monthlyCounts[key] = (monthlyCounts[key] ?? 0) + 1;
          }
        }
      }

      // 4. Prepare Category Data
      Map<String, int> categoryCounts = {};
      for (var lead in leads) {
        String priority = lead.priority;
        // Migrate/Normalize if needed (LeadModel factory handles most, but safe to check)
        categoryCounts[priority] = (categoryCounts[priority] ?? 0) + 1;
      }

      return {
        'total': total,
        'active': active,
        'monthlyTrend': monthlyCounts,
        'categoryDistribution': categoryCounts,
      };
    } catch (e) {
      print('❌ Error getting analytics: $e');
      return {};
    }
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  // Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
