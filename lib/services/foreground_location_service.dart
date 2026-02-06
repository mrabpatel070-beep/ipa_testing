import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

/// Foreground location service for active tracking
/// Updates location every 10 minutes when app is in background
/// Updates more frequently (every 30 seconds) when app is active
class ForegroundLocationService {
  static final ForegroundLocationService _instance =
      ForegroundLocationService._internal();
  factory ForegroundLocationService() => _instance;
  ForegroundLocationService._internal();

  Timer? _backgroundTimer;
  StreamSubscription<Position>? _realtimeSubscription;
  String? _activeSessionId;
  DateTime? _lastUpdateTime;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Start real-time tracking when app is active
  Future<void> startRealtimeTracking(String sessionId) async {
    _activeSessionId = sessionId;

    // Cancel background timer if running
    _backgroundTimer?.cancel();

    // Start real-time position stream (updates every 30 seconds or when user moves 50m)
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 50, // Update when user moves 50 meters
      timeLimit: Duration(seconds: 30),
    );

    _realtimeSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        _updateSessionLocation(sessionId, position);
      },
      onError: (error) {
        print('Real-time location error: $error');
      },
    );

    print('📍 Real-time tracking started for session: $sessionId');
  }

  /// Start background tracking (10-minute intervals)
  void startBackgroundTracking(String sessionId) {
    _activeSessionId = sessionId;

    // Cancel real-time stream if running
    _realtimeSubscription?.cancel();

    // Start 10-minute interval timer
    _backgroundTimer = Timer.periodic(const Duration(minutes: 10), (
      timer,
    ) async {
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 15),
        );
        await _updateSessionLocation(sessionId, position);
      } catch (e) {
        print('Background location update error: $e');
      }
    });

    // Get immediate location
    _getAndUpdateLocation(sessionId);

    print('🕐 Background tracking (10-min) started for session: $sessionId');
  }

  Position? _lastPosition;

  /// Update session location in Firestore
  Future<void> _updateSessionLocation(
    String sessionId,
    Position position,
  ) async {
    // Throttle updates - don't update more than once per minute
    if (_lastUpdateTime != null &&
        DateTime.now().difference(_lastUpdateTime!) <
            const Duration(minutes: 1)) {
      return;
    }

    try {
      // Calculate distance traveled since last update
      double additionalDistance = 0.0;
      if (_lastPosition != null) {
        additionalDistance = Geolocator.distanceBetween(
          _lastPosition!.latitude,
          _lastPosition!.longitude,
          position.latitude,
          position.longitude,
        );
      }

      // Update session document
      final updates = {
        'lastLatitude': position.latitude,
        'lastLongitude': position.longitude,
        'lastLocationUpdate': FieldValue.serverTimestamp(),
      };

      // Add distance if we calculated it
      if (additionalDistance > 0) {
        updates['distanceTraveled'] = FieldValue.increment(
          additionalDistance / 1000,
        ); // Convert to KM
      }

      await _firestore
          .collection('work_sessions')
          .doc(sessionId)
          .update(updates);

      _lastPosition = position;
      _lastUpdateTime = DateTime.now();

      if (additionalDistance > 0) {
        print(
          '📍 Location updated: ${position.latitude}, ${position.longitude} (+${(additionalDistance / 1000).toStringAsFixed(2)} km)',
        );
      }
    } catch (e) {
      print('Error updating session location: $e');
    }
  }

  /// Helper to get current location immediately
  Future<void> _getAndUpdateLocation(String sessionId) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      await _updateSessionLocation(sessionId, position);
    } catch (e) {
      print('Error getting immediate location: $e');
    }
  }

  /// Stop all tracking
  void stopTracking() {
    _backgroundTimer?.cancel();
    _realtimeSubscription?.cancel();
    _activeSessionId = null;
    _lastUpdateTime = null;
    print('🛑 Location tracking stopped');
  }

  /// Check if tracking is active
  bool get isTracking =>
      _backgroundTimer != null || _realtimeSubscription != null;
}
