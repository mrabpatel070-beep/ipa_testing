import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/lead_model.dart';
import '../models/product_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== LEADS ====================

  // Add new lead
  Future<Map<String, dynamic>> addLead({
    required String companyId,
    required LeadModel lead,
  }) async {
    try {
      DocumentReference docRef = await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('leads')
          .add(lead.toMap());

      print('✅ Lead added successfully: ${docRef.id}');

      // Increment active session lead count
      try {
        final now = DateTime.now();
        final today =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

        final sessionQuery =
            await _firestore
                .collection('companies')
                .doc(companyId)
                .collection('work_sessions')
                .where('userId', isEqualTo: lead.addedBy)
                .where('date', isEqualTo: today)
                .where('status', isEqualTo: 'active')
                .limit(1)
                .get();

        if (sessionQuery.docs.isNotEmpty) {
          await sessionQuery.docs.first.reference.update({
            'leadsCount': FieldValue.increment(1),
          });
          print('✅ Active session updated');
        }
      } catch (e) {
        print('⚠️ Failed to update session lead count: $e');
      }

      return {
        'success': true,
        'message': 'Lead added successfully',
        'leadId': docRef.id,
      };
    } catch (e) {
      print('❌ Error adding lead: $e');
      return {'success': false, 'message': 'Failed to add lead: $e'};
    }
  }

  // Get all leads for company
  Stream<List<LeadModel>> getLeads(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('leads')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return LeadModel.fromMap(doc.data(), doc.id);
          }).toList();
        });
  }

  // Get single lead
  Future<LeadModel?> getLead(String companyId, String leadId) async {
    try {
      DocumentSnapshot doc =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('leads')
              .doc(leadId)
              .get();

      if (doc.exists) {
        return LeadModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      print('❌ Error getting lead: $e');
      return null;
    }
  }

  // Update lead
  Future<Map<String, dynamic>> updateLead({
    required String companyId,
    required String leadId,
    required LeadModel lead,
  }) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('leads')
          .doc(leadId)
          .update(lead.toMap());

      print('✅ Lead updated successfully');

      return {'success': true, 'message': 'Lead updated successfully'};
    } catch (e) {
      print('❌ Error updating lead: $e');
      return {'success': false, 'message': 'Failed to update lead: $e'};
    }
  }

  // Delete lead (Admin only)
  Future<Map<String, dynamic>> deleteLead({
    required String companyId,
    required String leadId,
  }) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('leads')
          .doc(leadId)
          .delete();

      print('✅ Lead deleted successfully');

      return {'success': true, 'message': 'Lead deleted successfully'};
    } catch (e) {
      print('❌ Error deleting lead: $e');
      return {'success': false, 'message': 'Failed to delete lead: $e'};
    }
  }

  // Check if phone number exists (duplicate detection)
  Future<bool> checkPhoneExists(String companyId, String phone) async {
    try {
      QuerySnapshot query =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('leads')
              .where('phone', isEqualTo: phone)
              .limit(1)
              .get();

      return query.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking phone: $e');
      return false;
    }
  }

  // Get leads by priority (now business type)
  Stream<List<LeadModel>> getLeadsByPriority(
    String companyId,
    String priority,
  ) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('leads')
        .where('priority', isEqualTo: priority)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return LeadModel.fromMap(doc.data(), doc.id);
          }).toList();
        });
  }

  // Get leads by priority and user
  Stream<List<LeadModel>> getLeadsByPriorityAndUser(
    String companyId,
    String priority,
    String userId,
  ) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('leads')
        .where('priority', isEqualTo: priority)
        .where('addedBy', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          var leads =
              snapshot.docs.map((doc) {
                return LeadModel.fromMap(doc.data(), doc.id);
              }).toList();

          // Client-side sort to avoid composite index requirement
          leads.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return leads;
        });
  }

  // Get leads added by specific user
  Stream<List<LeadModel>> getLeadsByUser(String companyId, String userId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('leads')
        .where('addedBy', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          var leads =
              snapshot.docs.map((doc) {
                return LeadModel.fromMap(doc.data(), doc.id);
              }).toList();

          // Client-side sort to avoid composite index requirement
          leads.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return leads;
        });
  }

  // Get today's leads count
  Future<int> getTodayLeadsCount(String companyId, {String? userId}) async {
    try {
      DateTime today = DateTime.now();
      DateTime startOfDay = DateTime(today.year, today.month, today.day);

      Query query = _firestore
          .collection('companies')
          .doc(companyId)
          .collection('leads')
          .where(
            'createdAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
          );

      if (userId != null) {
        query = query.where('addedBy', isEqualTo: userId);
      }

      QuerySnapshot snapshot = await query.get();
      return snapshot.docs.length;
    } catch (e) {
      print('❌ Error getting today\'s count: $e');
      return 0;
    }
  }

  // Get leads count by priority (UPDATED FOR BUSINESS TYPES)
  Future<Map<String, int>> getLeadsCountByPriority(
    String companyId, {
    String? userId,
  }) async {
    try {
      print('🔄 Fetching leads count for company: $companyId (User: $userId)');

      Query query = _firestore
          .collection('companies')
          .doc(companyId)
          .collection('leads');

      if (userId != null) {
        query = query.where('addedBy', isEqualTo: userId);
      }

      QuerySnapshot allLeads = await query.get();

      print('📊 Total leads found: ${allLeads.docs.length}');

      // Initialize counts for all business types
      Map<String, int> counts = {
        'Total': allLeads.docs.length,
        'Dealer': 0,
        'Retailer': 0,
        'Manufacturer': 0,
        'Distributor': 0,
        'Other': 0,
      };

      // Count each business type
      for (var doc in allLeads.docs) {
        try {
          String businessType = doc.get('priority') ?? 'Other';

          print('📋 Lead: ${doc.get('name')} - Business Type: $businessType');

          // Handle migration from old priority system to new business types
          businessType = _migratePriority(businessType);

          // Increment the count for this business type
          if (counts.containsKey(businessType)) {
            counts[businessType] = (counts[businessType] ?? 0) + 1;
          } else {
            // If unknown type, add to 'Other'
            counts['Other'] = (counts['Other'] ?? 0) + 1;
          }
        } catch (e) {
          print('⚠️ Error processing lead ${doc.id}: $e');
          counts['Other'] = (counts['Other'] ?? 0) + 1;
        }
      }

      print('✅ Final counts: $counts');
      return counts;
    } catch (e) {
      print('❌ Error getting priority counts: $e');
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

  // Helper method to migrate old priority values to new business types
  String _migratePriority(String priority) {
    // If it's already a new business type, return as is
    if (priority == 'Dealer' ||
        priority == 'Retailer' ||
        priority == 'Manufacturer' ||
        priority == 'Distributor' ||
        priority == 'Other') {
      return priority;
    }

    // Migrate old priority values
    switch (priority) {
      case 'Hot':
        return 'Dealer'; // Hot leads -> Dealers (highest value)
      case 'Warm':
        return 'Retailer'; // Warm leads -> Retailers
      case 'Cold':
        return 'Other'; // Cold leads -> Other
      default:
        return 'Other'; // Unknown values -> Other
    }
  }

  // ==================== PRODUCTS ====================

  // Get all products (Stream) - Using Stream for real-time updates (Fixes Cache Issue)
  Stream<List<ProductModel>> getProductsStream(String companyId) {
    print('🔄 Listening to products stream for company: $companyId');
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('products')
        .where('active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          print('📦 Products stream updated: ${snapshot.docs.length} docs');
          List<ProductModel> products =
              snapshot.docs.map((doc) {
                return ProductModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                );
              }).toList();

          // Sort by name
          products.sort((a, b) => a.name.compareTo(b.name));
          return products;
        });
  }

  // Get all products (Future - Legacy/One-time fetch)
  Future<List<ProductModel>> getProducts(String companyId) async {
    try {
      print('🔍 Fetching products from Firestore for company: $companyId');

      QuerySnapshot query =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('products')
              .where('active', isEqualTo: true)
              .get();

      print('📦 Found ${query.docs.length} products');

      List<ProductModel> products =
          query.docs.map((doc) {
            return ProductModel.fromMap(
              doc.data() as Map<String, dynamic>,
              doc.id,
            );
          }).toList();

      // Sort by name
      products.sort((a, b) => a.name.compareTo(b.name));

      return products;
    } catch (e) {
      print('❌ Error getting products: $e');
      return [];
    }
  }

  // Add product (Admin only)
  Future<Map<String, dynamic>> addProduct({
    required String companyId,
    required ProductModel product,
  }) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(product.id)
          .set(product.toMap());

      return {'success': true, 'message': 'Product added successfully'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to add product: $e'};
    }
  }

  // Initialize default products for a company
  Future<void> initializeDefaultProducts(String companyId) async {
    try {
      print('🔄 Initializing default products for company: $companyId');

      List<ProductModel> defaultProducts = ProductsList.createDefaultProducts();

      for (ProductModel product in defaultProducts) {
        await _firestore
            .collection('companies')
            .doc(companyId)
            .collection('products')
            .doc(product.id)
            .set(product.toMap());

        print(
          '✅ Added product: ${product.name}${product.hasVariants ? " (with ${product.variants!.length} variants)" : ""}',
        );
      }

      print('✅ All default products initialized');
    } catch (e) {
      print('❌ Error initializing products: $e');
    }
  }

  // Update product (Admin only)
  Future<Map<String, dynamic>> updateProduct({
    required String companyId,
    required ProductModel product,
  }) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(product.id)
          .update(product.toMap());

      return {'success': true, 'message': 'Product updated successfully'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to update product: $e'};
    }
  }

  // Delete product (Admin only)
  Future<Map<String, dynamic>> deleteProduct({
    required String companyId,
    required String productId,
  }) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId)
          .delete();

      return {'success': true, 'message': 'Product deleted successfully'};
    } catch (e) {
      return {'success': false, 'message': 'Failed to delete product: $e'};
    }
  }

  // ==================== WORK SESSIONS ====================

  // Start a new work session
  Future<String> startWorkSession(
    String userId,
    String userName,
    String companyId,
  ) async {
    try {
      final now = DateTime.now();
      // Store under companies/{companyId}/work_sessions
      final docRef =
          _firestore
              .collection('companies')
              .doc(companyId)
              .collection('work_sessions')
              .doc();

      await docRef.set({
        'sessionId': docRef.id,
        'userId': userId,
        'userName': userName,
        'companyId': companyId,
        'date':
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}', // YYYY-MM-DD
        'startTime': Timestamp.fromDate(now),
        'status': 'active',
        'leadsCount': 0,
        'totalDuration': 0,
        'distanceTraveled': 0.0,
      });

      return docRef.id;
    } catch (e) {
      print('Error starting session: $e');
      rethrow;
    }
  }

  // End work session
  Future<void> endWorkSession(
    String sessionId,
    String companyId,
    Map<String, dynamic> endData,
  ) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('work_sessions')
          .doc(sessionId)
          .update({
            'endTime': Timestamp.fromDate(DateTime.now()),
            'status': 'completed',
            ...endData,
          });
    } catch (e) {
      print('Error ending session: $e');
      rethrow;
    }
  }

  // Check for active session
  Future<Map<String, dynamic>?> getActiveSession(
    String userId,
    String companyId,
  ) async {
    try {
      final now = DateTime.now();
      final today =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final query =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('work_sessions')
              .where('userId', isEqualTo: userId)
              .where('date', isEqualTo: today)
              .where('status', isEqualTo: 'active')
              .limit(1)
              .get();

      if (query.docs.isNotEmpty) {
        return query.docs.first.data();
      }
      return null;
    } catch (e) {
      print('Error checking active session: $e');
      return null;
    }
  }

  // Log location point
  Future<void> logLocationPoint(
    String sessionId,
    String companyId,
    Map<String, dynamic> pointData,
  ) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('work_sessions')
          .doc(sessionId)
          .collection('location_points')
          .add(pointData);
    } catch (e) {
      print('Error logging location: $e');
    }
  }

  // Get sessions by date (for admin report)
  Future<List<Map<String, dynamic>>> getSessionsByDate(
    String companyId,
    String date,
  ) async {
    try {
      // Queries ROOT collection 'work_sessions'
      final query =
          await _firestore
              .collection('work_sessions')
              .where('companyId', isEqualTo: companyId) // Filter by company
              .where('date', isEqualTo: date)
              .get();

      final List<Map<String, dynamic>> sessions =
          query.docs.map((doc) => doc.data()).toList();

      // 2. Fetch Leads for this date to get accurate counts
      try {
        DateTime parsedDate = DateTime.parse(date);
        DateTime startOfDay = DateTime(
          parsedDate.year,
          parsedDate.month,
          parsedDate.day,
          0,
          0,
          0,
        );
        DateTime endOfDay = DateTime(
          parsedDate.year,
          parsedDate.month,
          parsedDate.day,
          23,
          59,
          59,
        );

        final leadsQuery =
            await _firestore
                .collection('companies')
                .doc(companyId)
                .collection('leads')
                .where(
                  'createdAt',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
                )
                .where(
                  'createdAt',
                  isLessThanOrEqualTo: Timestamp.fromDate(endOfDay),
                )
                .get();

        // Count leads per user
        Map<String, int> userLeadCounts = {};
        for (var doc in leadsQuery.docs) {
          final userId = doc.data()['addedBy'] as String?;
          if (userId != null) {
            userLeadCounts[userId] = (userLeadCounts[userId] ?? 0) + 1;
          }
        }

        // Update sessions with accurate lead counts
        for (var session in sessions) {
          final userId = session['userId'] as String?;
          if (userId != null) {
            session['leadsCount'] = userLeadCounts[userId] ?? 0;
          }
        }
      } catch (e) {
        print('Error fetching accurate daily leads: $e');
      }

      // Client-side sort to avoid composite index requirement
      sessions.sort((a, b) {
        final tA = (a['startTime'] as Timestamp).toDate();
        final tB = (b['startTime'] as Timestamp).toDate();
        return tB.compareTo(tA); // Descending
      });

      return sessions;
    } catch (e) {
      print('Error fetching sessions by date: $e');
      return [];
    }
  }

  // Get full location history for a session
  Future<List<Map<String, dynamic>>> getSessionLocationHistory(
    String companyId,
    String sessionId,
  ) async {
    try {
      final query =
          await _firestore
              .collection('work_sessions') // Root collection
              .doc(sessionId)
              .collection('location_points')
              .orderBy('timestamp', descending: false)
              .get();

      return query.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      print('Error fetching location history: $e');
      return [];
    }
  }

  // Get leads added by user during specific time range (for activity timeline)
  Future<List<Map<String, dynamic>>> getLeadsForTimeRange(
    String companyId,
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    try {
      final query =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('leads')
              .where(
                'createdAt',
                isGreaterThanOrEqualTo: Timestamp.fromDate(start),
              )
              .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
              .get();

      return query.docs
          .map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          })
          .where((data) => data['addedBy'] == userId) // Client-side filter
          .toList();
    } catch (e) {
      print('Error fetching leads for timeline: $e');
      return [];
    }
  }

  // Get aggregated performance stats for a date range
  Future<List<Map<String, dynamic>>> getPerformanceStats(
    String companyId,
    DateTime start,
    DateTime end,
  ) async {
    try {
      // Ensure we cover the full range of days (00:00:00 to 23:59:59)
      final effectiveStart = DateTime(
        start.year,
        start.month,
        start.day,
        0,
        0,
        0,
      );
      final effectiveEnd = DateTime(end.year, end.month, end.day, 23, 59, 59);

      final startStr =
          '${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';
      final endStr =
          '${end.year}-${end.month.toString().padLeft(2, '0')}-${end.day.toString().padLeft(2, '0')}';

      // 1. Fetch Sessions (for Distance & Duration) from ROOT collection
      final sessionsQuery =
          await _firestore
              .collection('work_sessions')
              .where('companyId', isEqualTo: companyId) // Filter by company
              .where('date', isGreaterThanOrEqualTo: startStr)
              .where('date', isLessThanOrEqualTo: endStr)
              .get();

      // 2. Fetch Leads (for accurate Lead counts)
      final leadsQuery =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('leads')
              .where(
                'createdAt',
                isGreaterThanOrEqualTo: Timestamp.fromDate(effectiveStart),
              )
              .where(
                'createdAt',
                isLessThanOrEqualTo: Timestamp.fromDate(effectiveEnd),
              )
              .get();

      // Aggregate data by user
      Map<String, Map<String, dynamic>> userStats = {};

      // Process Sessions
      for (var doc in sessionsQuery.docs) {
        final data = doc.data();
        final userId = data['userId'] as String;
        final userName = data['userName'] as String;
        final distance = (data['distanceTraveled'] as num?)?.toDouble() ?? 0.0;
        final duration = data['totalDuration'] as int? ?? 0;

        if (!userStats.containsKey(userId)) {
          userStats[userId] = {
            'userId': userId,
            'userName': userName,
            'totalLeads': 0,
            'totalDistance': 0.0,
            'totalDuration': 0,
            'sessionCount': 0,
          };
        }

        userStats[userId]!['totalDistance'] += distance;
        userStats[userId]!['totalDuration'] += duration;
        userStats[userId]!['sessionCount'] += 1;
      }

      // Process Leads
      for (var doc in leadsQuery.docs) {
        final data = doc.data();
        final userId = data['addedBy'] as String?;
        final userName = data['addedByName'] as String? ?? 'Unknown';

        if (userId != null) {
          if (!userStats.containsKey(userId)) {
            userStats[userId] = {
              'userId': userId,
              'userName': userName,
              'totalLeads': 0,
              'totalDistance': 0.0,
              'totalDuration': 0,
              'sessionCount': 0,
            };
          }
          userStats[userId]!['totalLeads'] += 1;
        }
      }

      // Convert to list and sort by leads (Leaderboard)
      List<Map<String, dynamic>> statsList = userStats.values.toList();
      statsList.sort(
        (a, b) => (b['totalLeads'] as int).compareTo(a['totalLeads'] as int),
      );

      return statsList;
    } catch (e) {
      print('Error fetching performance stats: $e');
      return [];
    }
  }
}
