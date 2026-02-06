import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/firestore_service.dart';

class LocationTrackingProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  StreamSubscription<Position>? _positionStreamSubscription;
  String? _activeSessionId;
  String? _companyId;
  Position? _lastPosition;
  String? _currentCity;
  DateTime? _lastLogTime;

  bool _isTracking = false;
  bool get isTracking => _isTracking;
  Position? get lastPosition => _lastPosition;
  String? get currentCity => _currentCity;

  // Start Tracking
  Future<bool> startTracking(String sessionId, String companyId) async {
    _activeSessionId = sessionId;
    _companyId = companyId;

    // 1. Check Permissions
    bool hasPermission = await _checkPermissions();
    if (!hasPermission) return false;

    // 2. Configure Settings
    LocationSettings locationSettings;

    if (defaultTargetPlatform == TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        forceLocationManager: true,
        intervalDuration: const Duration(seconds: 10),
        // Foreground Notification to keep service alive in background
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: "LeadBook Tracking",
          notificationText: "Tracking your session is active",
          enableWakeLock: true,
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.fitness,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
      );
    }

    // 3. Start Stream
    try {
      _isTracking = true;
      notifyListeners();

      _positionStreamSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) {
          _handlePositionUpdate(position);
        },
        onError: (e) {
          print('Tracking Error: $e');
          _isTracking = false;
          notifyListeners();
        },
      );

      // Log initial point immediately
      Position current = await Geolocator.getCurrentPosition();
      _handlePositionUpdate(current, force: true);

      return true;
    } catch (e) {
      print('Failed to start tracking: $e');
      _isTracking = false;
      notifyListeners();
      return false;
    }
  }

  // Handle Position Update
  Future<void> _handlePositionUpdate(
    Position position, {
    bool force = false,
  }) async {
    _lastPosition = position;
    notifyListeners();

    // Throttling Logic: Log if forced OR >8 minutes passed since last log
    final now = DateTime.now();
    if (_activeSessionId != null && _companyId != null) {
      if (force ||
          _lastLogTime == null ||
          now.difference(_lastLogTime!).inMinutes >= 8) {
        _lastLogTime = now;

        // Get City Name
        String cityName = 'Unknown';
        try {
          List<Placemark> placemarks = await placemarkFromCoordinates(
            position.latitude,
            position.longitude,
          );
          if (placemarks.isNotEmpty) {
            cityName =
                placemarks.first.locality ??
                placemarks.first.subAdministrativeArea ??
                'Unknown';
            _currentCity = cityName;
            notifyListeners();
          }
        } catch (e) {
          print('Geocoding error: $e');
        }

        // Upload to Firestore
        await _firestoreService
            .logLocationPoint(_activeSessionId!, _companyId!, {
              'timestamp': DateTime.now(),
              'latitude': position.latitude,
              'longitude': position.longitude,
              'accuracy': position.accuracy,
              'city': cityName,
            });

        print(
          '📍 Location Logged: ${position.latitude}, ${position.longitude} ($cityName)',
        );
      }
    }
  }

  // Stop Tracking
  Future<void> stopTracking() async {
    await _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
    _isTracking = false;
    _activeSessionId = null;
    _companyId = null;
    _lastLogTime = null;
    notifyListeners();
  }

  Future<bool> _checkPermissions() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return false;
    }
    return true;
  }
}
