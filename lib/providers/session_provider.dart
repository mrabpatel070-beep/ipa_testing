import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../services/tracking_service.dart';
import '../services/background_location_service.dart';
import '../services/foreground_location_service.dart';
import '../models/tracking_models.dart';

class SessionProvider extends ChangeNotifier {
  final TrackingService _trackingService = TrackingService();
  final BackgroundLocationService _backgroundService =
      BackgroundLocationService();
  final ForegroundLocationService _foregroundService =
      ForegroundLocationService();

  WorkSession? _currentSession;
  bool _isLoading = false;
  bool _isAppInForeground = true;

  WorkSession? get currentSession => _currentSession;
  bool get isSessionActive =>
      _currentSession != null && _currentSession!.status == 'active';
  bool get isLoading => _isLoading;

  String get formattedStartTime =>
      _currentSession?.startTime != null
          ? DateFormat('hh:mm a').format(_currentSession!.startTime)
          : '--:--';

  Future<void> checkActiveSession(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _currentSession = await _trackingService.getActiveSession(userId);
      if (isSessionActive) {
        // Resume hybrid tracking if active session exists
        await _backgroundService.startTracking(_currentSession!.sessionId);
        if (_isAppInForeground) {
          await _foregroundService.startRealtimeTracking(
            _currentSession!.sessionId,
          );
        } else {
          _foregroundService.startBackgroundTracking(
            _currentSession!.sessionId,
          );
        }
      }
    } catch (e) {
      print('Error checking session: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> startDay({
    required String userId,
    required String userName,
    required String companyId, // Now required and used
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Get Start Location
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Create Session ID
      String sessionId =
          'session_${DateTime.now().toIso8601String().split('T')[0]}_${userId}_${DateTime.now().millisecondsSinceEpoch}';

      // Create Session Object
      WorkSession newSession = WorkSession(
        sessionId: sessionId,
        userId: userId,
        userName: userName,
        companyId: companyId, // Added companyId
        date: DateTime.now(),
        startTime: DateTime.now(),
        status: 'active',
        startLocation: SessionLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          address: 'Fetching address...', // TODO: Integrate Geocoding
          placeName: 'Start Location',
        ),
      );

      // Save to Firestore
      await _trackingService.startSession(newSession);

      // Start Background Tracking (15-min fallback)
      await _backgroundService.startTracking(sessionId);

      // Start Foreground Real-time Tracking
      await _foregroundService.startRealtimeTracking(sessionId);

      _currentSession = newSession;
    } catch (e) {
      print('Error starting day: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> endDay() async {
    if (_currentSession == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      // Get End Location
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Stop Background & Foreground Tracking
      await _backgroundService.stopTracking();
      _foregroundService.stopTracking();

      // Update Session in Firestore
      await _trackingService.endSession(
        _currentSession!.sessionId,
        SessionLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          address: 'Fetching address...',
          placeName: 'End Location',
        ),
        0.0, // Total Distance (TODO: Calculate)
        0, // Total Stops (TODO: Calculate)
        0, // Leads Added (TODO: Query)
        [], // Places Visited
      );

      _currentSession = null;
    } catch (e) {
      print('Error ending day: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Call when app goes to background
  void onAppPaused() {
    _isAppInForeground = false;
    if (isSessionActive) {
      // Switch to background tracking (10-min intervals)
      _foregroundService.startBackgroundTracking(_currentSession!.sessionId);
      print('📱 App paused - switched to background tracking');
    }
  }

  /// Call when app comes to foreground
  void onAppResumed() {
    _isAppInForeground = true;
    if (isSessionActive) {
      // Switch to real-time tracking
      _foregroundService.startRealtimeTracking(_currentSession!.sessionId);
      print('📱 App resumed - switched to real-time tracking');
    }
  }
}
