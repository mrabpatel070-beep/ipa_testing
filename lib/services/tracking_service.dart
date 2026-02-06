import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/tracking_models.dart';

class TrackingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection References
  CollectionReference get _sessionsRef =>
      _firestore.collection('work_sessions');

  // Start Work Day
  Future<void> startSession(WorkSession session) async {
    await _sessionsRef.doc(session.sessionId).set(session.toMap());
  }

  // End Work Day
  Future<void> endSession(
    String sessionId,
    SessionLocation endLocation,
    double distance,
    int stops,
    int leads,
    List<String> places,
  ) async {
    await _sessionsRef.doc(sessionId).update({
      'status': 'completed',
      'endTime': FieldValue.serverTimestamp(),
      'endLocation': endLocation.toMap(),
      'totalDistance': distance,
      'totalStops': stops,
      'leadsAdded': leads,
      'placesVisited': places,
    });
  }

  // Save Location Point
  Future<void> saveLocationPoint(LocationPoint point) async {
    await _sessionsRef
        .doc(point.sessionId)
        .collection('location_points')
        .doc(point.pointId)
        .set(point.toMap());
  }

  // Save Detected Stop
  Future<void> saveDetectedStop(DetectedStop stop) async {
    await _sessionsRef
        .doc(stop.sessionId)
        .collection('detected_stops')
        .doc(stop.stopId)
        .set(stop.toMap());
  }

  // Update Stop Departure
  Future<void> updateStopDeparture(
    String sessionId,
    String stopId,
    DateTime departureTime,
    int duration,
  ) async {
    await _sessionsRef
        .doc(sessionId)
        .collection('detected_stops')
        .doc(stopId)
        .update({
          'departureTime': Timestamp.fromDate(departureTime),
          'duration': duration,
        });
  }

  // Get Session Stream
  Stream<WorkSession?> getSessionStream(String sessionId) {
    return _sessionsRef.doc(sessionId).snapshots().map((doc) {
      if (doc.exists) {
        return WorkSession.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    });
  }

  // Get Active Session for User
  Future<WorkSession?> getActiveSession(String userId) async {
    final snapshot =
        await _sessionsRef
            .where('userId', isEqualTo: userId)
            .where('status', isEqualTo: 'active')
            .limit(1)
            .get();

    if (snapshot.docs.isNotEmpty) {
      return WorkSession.fromMap(
        snapshot.docs.first.data() as Map<String, dynamic>,
      );
    }
    return null;
  }
}
