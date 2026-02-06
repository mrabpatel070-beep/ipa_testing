import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/tracking_models.dart';

class ReportsProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<WorkSession> _sessions = [];
  Map<String, List<LocationPoint>> _sessionRoutes = {};
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<WorkSession> get sessions => _sessions;
  Map<String, List<LocationPoint>> get sessionRoutes => _sessionRoutes;
  DateTime get selectedDate => _selectedDate;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Group sessions by employee
  Map<String, List<WorkSession>> get sessionsByEmployee {
    final Map<String, List<WorkSession>> grouped = {};
    for (var session in _sessions) {
      if (!grouped.containsKey(session.userId)) {
        grouped[session.userId] = [];
      }
      grouped[session.userId]!.add(session);
    }
    return grouped;
  }

  /// Fetch all sessions for a specific date and company
  Future<void> fetchSessionsByDate(String companyId, DateTime date) async {
    _isLoading = true;
    _errorMessage = null;
    _selectedDate = date;
    notifyListeners();

    try {
      final dateString = DateFormat('yyyy-MM-dd').format(date);

      print('📊 Fetching sessions for date: $dateString, company: $companyId');

      final snapshot =
          await _firestore
              .collection('work_sessions')
              .where('companyId', isEqualTo: companyId)
              .where('date', isEqualTo: dateString)
              .orderBy('startTime', descending: true)
              .get();

      _sessions =
          snapshot.docs.map((doc) => WorkSession.fromMap(doc.data())).toList();

      print('✅ Found ${_sessions.length} sessions');
    } catch (e) {
      _errorMessage = 'Error fetching sessions: $e';
      print('❌ Error: $_errorMessage');
      _sessions = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetch location points for a specific session to draw route
  Future<List<LocationPoint>> fetchSessionRoute(String sessionId) async {
    // Check cache first
    if (_sessionRoutes.containsKey(sessionId)) {
      return _sessionRoutes[sessionId]!;
    }

    try {
      print('🗺️ Fetching route for session: $sessionId');

      final snapshot =
          await _firestore
              .collection('work_sessions')
              .doc(sessionId)
              .collection('location_points')
              .orderBy('timestamp')
              .get();

      final points =
          snapshot.docs
              .map((doc) => LocationPoint.fromMap(doc.data()))
              .toList();

      // Cache the route
      _sessionRoutes[sessionId] = points;

      print('✅ Loaded ${points.length} location points');
      notifyListeners();

      return points;
    } catch (e) {
      print('❌ Error fetching route: $e');
      return [];
    }
  }

  /// Clear cached route data
  void clearRouteCache() {
    _sessionRoutes.clear();
    notifyListeners();
  }

  /// Select a different date
  void selectDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }
}
