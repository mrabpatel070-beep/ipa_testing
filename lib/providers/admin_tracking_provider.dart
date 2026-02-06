import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Model for Active Employee Session (for Live Dashboard)
class ActiveEmployeeSession {
  final String sessionId;
  final String userId;
  final String userName;
  final DateTime startTime;
  final String? lastCity;
  final double? lastLatitude;
  final double? lastLongitude;
  final DateTime? lastLocationUpdate;
  final int leadsCount;
  final double distanceTraveled;
  final List<Map<String, double>> routePoints; // New: History for Polyline
  final Color? color; // New: Marker/Polyline Color

  ActiveEmployeeSession({
    required this.sessionId,
    required this.userId,
    required this.userName,
    required this.startTime,
    this.lastCity,
    this.lastLatitude,
    this.lastLongitude,
    this.lastLocationUpdate,
    this.leadsCount = 0,
    this.distanceTraveled = 0.0,
    this.routePoints = const [],
    this.color,
  });

  factory ActiveEmployeeSession.fromFirestore(Map<String, dynamic> data) {
    return ActiveEmployeeSession(
      sessionId: data['sessionId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      startTime: (data['startTime'] as Timestamp).toDate(),
      lastCity: data['lastCity'] as String?,
      lastLatitude: (data['lastLatitude'] as num?)?.toDouble(),
      lastLongitude: (data['lastLongitude'] as num?)?.toDouble(),
      lastLocationUpdate:
          data['lastLocationUpdate'] != null
              ? (data['lastLocationUpdate'] as Timestamp).toDate()
              : null,
      leadsCount: data['leadsCount'] ?? 0,
      distanceTraveled: (data['distanceTraveled'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AdminTrackingProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<ActiveEmployeeSession> _activeSessions = [];
  Map<String, Map<String, dynamic>> _latestLocations =
      {}; // sessionId -> location data
  bool _isLoading = false;

  List<ActiveEmployeeSession> get activeSessions => _activeSessions;
  Map<String, Map<String, dynamic>> get latestLocations => _latestLocations;
  bool get isLoading => _isLoading;

  Stream<List<ActiveEmployeeSession>>? _sessionsStream;
  Stream<QuerySnapshot>? _leadsStream; // Listen to leads directly
  StreamSubscription? _sessionsSubscription;
  StreamSubscription? _leadsSubscription;
  String? _companyId;

  // Internal storage
  List<ActiveEmployeeSession> _rawSessions = [];
  Map<String, int> _realTimeLeadCounts = {};

  /// Start listening to active sessions and leads
  void startListening(String companyId) {
    stopListening(); // Clear previous
    _companyId = companyId;
    _isLoading = true;
    notifyListeners();

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day, 0, 0, 0);

    // 1. Listen to Sessions
    _sessionsStream = _firestore
        .collection('work_sessions') // Root collection
        .where('status', isEqualTo: 'active')
        .where('companyId', isEqualTo: companyId) // Filter by company
        .snapshots()
        .asyncMap((snapshot) async {
          print("🔥 FIRESTORE: Got ${snapshot.docs.length} active sessions");
          List<ActiveEmployeeSession> sessions = [];
          for (var doc in snapshot.docs) {
            final data = doc.data();
            print(
              "   Session Data: ${data['userName']} - lat: ${data['lastLatitude']}, lng: ${data['lastLongitude']}",
            );
            final session = ActiveEmployeeSession.fromFirestore(data);
            print(
              "   After fromFirestore: ${session.userName} - lat: ${session.lastLatitude}, lng: ${session.lastLongitude}",
            );
            sessions.add(session);
            _fetchLatestLocation(session.sessionId); // Fire and forget update
          }
          return sessions;
        });

    _sessionsSubscription = _sessionsStream!.listen((sessions) {
      _rawSessions = sessions;
      _combineData();
    });

    // 2. Listen to Leads (Real-time accuracy)
    // Keep this as is, assuming leads are still under companies or root?
    // User plan didn't specify changing leads structure.
    // Leads are likely under `companies` or `leads`.
    // Checking previous code... leads were `companies/cid/leads`.
    _leadsStream =
        _firestore
            .collection('companies')
            .doc(companyId)
            .collection('leads')
            .where(
              'createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
            )
            .snapshots();

    _leadsSubscription = _leadsStream!.listen((snapshot) {
      Map<String, int> counts = {};
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>; // Cast to Map
        final userId = data['addedBy'] as String?;
        if (userId != null) {
          counts[userId] = (counts[userId] ?? 0) + 1;
        }
      }
      _realTimeLeadCounts = counts;
      _combineData();
    });
  }

  Map<String, List<Map<String, double>>> _routeHistory =
      {}; // sessionId -> List<LatLng>

  /// Generate consistent color for user
  Color _getUserColor(String userId) {
    // List of distinct colors
    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.deepOrange,
      Colors.indigo,
      Colors.pink,
      Colors.cyan,
      Colors.amber,
      Colors.lime,
      Colors.lightBlue,
      Colors.lightGreen,
      Colors.deepPurple,
      Colors.brown,
      Colors.blueGrey,
      Colors.redAccent,
      Colors.blueAccent,
      Colors.greenAccent,
      Colors.orangeAccent,
      Colors.purpleAccent,
      Colors.tealAccent,
      Colors.pinkAccent,
      Colors.amberAccent,
      Colors.cyanAccent,
      Colors.indigoAccent,
      Colors.limeAccent,
      Colors.deepOrangeAccent,
    ];
    // Hash string to index
    int hash = userId.codeUnits.fold(0, (prev, element) => prev + element);
    return colors[hash % colors.length];
  }

  void _combineData() {
    print("🔄 COMBINING DATA: ${_rawSessions.length} sessions");
    // Merge raw sessions with real-time lead counts & route history
    _activeSessions =
        _rawSessions.map((session) {
          final accurateCount = _realTimeLeadCounts[session.userId] ?? 0;
          final route = _routeHistory[session.sessionId] ?? [];

          print(
            "   ${session.userName}: lat=${session.lastLatitude}, lng=${session.lastLongitude}, leads=$accurateCount",
          );

          return ActiveEmployeeSession(
            sessionId: session.sessionId,
            userId: session.userId,
            userName: session.userName,
            startTime: session.startTime,
            lastCity: session.lastCity,
            lastLatitude: session.lastLatitude,
            lastLongitude: session.lastLongitude,
            lastLocationUpdate: session.lastLocationUpdate,
            distanceTraveled: session.distanceTraveled,
            leadsCount: accurateCount,
            routePoints: route,
            color: _getUserColor(session.userId),
          );
        }).toList();

    print("✅ FINAL: ${_activeSessions.length} sessions ready for map");
    _isLoading = false;
    notifyListeners();
  }

  /// Fetch Recent Locations (Route History) for a session
  Future<void> _fetchLatestLocation(String sessionId) async {
    if (_companyId == null) return;
    try {
      // Fetch up to 100 recent points for polyline
      final locationSnapshot =
          await _firestore
              .collection('work_sessions')
              .doc(sessionId)
              .collection('location_points')
              .orderBy('timestamp', descending: true)
              .limit(100) // Performance limit
              .get();

      if (locationSnapshot.docs.isNotEmpty) {
        // Latest point
        final latestDoc = locationSnapshot.docs.first.data();

        _latestLocations[sessionId] = {
          'latitude': latestDoc['latitude'],
          'longitude': latestDoc['longitude'],
          'city': latestDoc['city'] ?? 'Unknown',
          'timestamp': latestDoc['timestamp'],
        };

        // Full Route Construction (Reverse to be chronological for Polyline)
        List<Map<String, double>> route = [];
        for (var doc in locationSnapshot.docs.reversed) {
          route.add({
            'lat': (doc['latitude'] as num).toDouble(),
            'lng': (doc['longitude'] as num).toDouble(),
          });
        }
        _routeHistory[sessionId] = route;

        // Re-combine to update UI
        _combineData();
      }
    } catch (e) {
      print('Error fetching route for session $sessionId: $e');
    }
  }

  /// Get employee session with location
  ActiveEmployeeSession? getSessionWithLocation(String sessionId) {
    if (_activeSessions.isEmpty) return null;
    return _activeSessions.firstWhere(
      (s) => s.sessionId == sessionId,
      orElse: () => _activeSessions.first,
    );
  }

  void stopListening() {
    _sessionsSubscription?.cancel();
    _leadsSubscription?.cancel();
    _activeSessions.clear();
    _rawSessions.clear();
    _realTimeLeadCounts.clear();
    _latestLocations.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    stopListening();
    super.dispose();
  }
}
