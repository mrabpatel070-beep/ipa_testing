import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:geolocator/geolocator.dart';
import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:battery_plus/battery_plus.dart';

import '../firebase_options.dart';
import '../models/tracking_models.dart';

// Background Task Name
const String fetchLocationTask = "fetchLocationTask";

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    print("Background Task Initiated: $task");

    if (task == fetchLocationTask) {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );

        final prefs = await SharedPreferences.getInstance();
        final sessionId = prefs.getString('active_session_id');

        if (sessionId != null) {
          await _captureLocation(sessionId);
        } else {
          print("No active session found in background.");
        }
      } catch (e) {
        print("Error in background task: $e");
        return Future.value(false);
      }
    }

    return Future.value(true);
  });
}

Future<void> _captureLocation(String sessionId) async {
  try {
    print("Capturing background location for session: $sessionId");

    // Get Current Position
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 10),
    );

    // Get Battery Level
    final battery = Battery();
    final batteryLevel = await battery.batteryLevel;

    // Create Point ID
    final pointId = 'point_${DateTime.now().millisecondsSinceEpoch}';

    // Determine Place Name (Basic for now, will enhance later)
    String placeName = 'Background Update';

    // Create Location Point
    final point = LocationPoint(
      pointId: pointId,
      sessionId: sessionId,
      timestamp: DateTime.now(),
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      speed: position.speed,
      heading: position.heading,
      placeName: placeName,
      isMoving: position.speed > 1.0,
      batteryLevel: batteryLevel,
    );

    final firestore = FirebaseFirestore.instance;
    final sessionRef = firestore.collection('work_sessions').doc(sessionId);

    // Save location point to subcollection
    await sessionRef
        .collection('location_points')
        .doc(pointId)
        .set(point.toMap());

    // UPDATE: Also update session's root-level location fields for admin tracking
    await sessionRef.update({
      'lastLatitude': position.latitude,
      'lastLongitude': position.longitude,
      'lastCity': placeName, // TODO: Use geocoding to get actual city
      'lastLocationUpdate': FieldValue.serverTimestamp(),
    });

    print(
      "Background location saved: ${position.latitude}, ${position.longitude}",
    );

    // Run Stop Detection Algorithm
    await _detectStops(sessionId);
  } catch (e) {
    print("Error capturing background location: $e");
  }
}

Future<void> _detectStops(String sessionId) async {
  try {
    // 1. Get last 10 points
    final snapshot =
        await FirebaseFirestore.instance
            .collection('work_sessions')
            .doc(sessionId)
            .collection('location_points')
            .orderBy('timestamp', descending: true)
            .limit(10)
            .get();

    if (snapshot.docs.length < 5) return; // Need at least 5 points

    // Convert to List<LocationPoint> - Manual extraction to avoid dependency issues in isolation
    final points =
        snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'lat': (data['latitude'] as num).toDouble(),
            'lng': (data['longitude'] as num).toDouble(),
            'time': (data['timestamp'] as Timestamp).toDate(),
            'id': doc.id,
          };
        }).toList();

    // 2. Calculate Cluster
    double sumLat = 0;
    double sumLng = 0;
    for (var p in points) {
      sumLat += p['lat'] as double;
      sumLng += p['lng'] as double;
    }
    double avgLat = sumLat / points.length;
    double avgLng = sumLng / points.length;

    // Max distance from centroid
    double maxDist = 0;
    for (var p in points) {
      double dist = Geolocator.distanceBetween(
        avgLat,
        avgLng,
        p['lat'] as double,
        p['lng'] as double,
      );
      if (dist > maxDist) maxDist = dist;
    }

    // Time span
    final firstTime = points.last['time'] as DateTime;
    final lastTime = points.first['time'] as DateTime;
    final duration = lastTime.difference(firstTime).inMinutes;

    // 3. Check Stop Condition (Radius < 50m AND Duration > 5 mins)
    bool isStop = maxDist < 50 && duration >= 5;

    // 4. Handle Logic
    final stopsRef = FirebaseFirestore.instance
        .collection('work_sessions')
        .doc(sessionId)
        .collection('detected_stops');

    final activeStops =
        await stopsRef.where('departureTime', isNull: true).limit(1).get();

    if (isStop) {
      if (activeStops.docs.isEmpty) {
        // NEW STOP
        final stopId = 'stop_${DateTime.now().millisecondsSinceEpoch}';
        await stopsRef.doc(stopId).set({
          'stopId': stopId,
          'sessionId': sessionId,
          'arrivalTime': Timestamp.fromDate(firstTime),
          'departureTime': null,
          'duration': duration,
          'location': {
            'lat': avgLat,
            'lng': avgLng,
            'placeName': 'Detected Visit', // Refine with Geocoding later
            'address': '',
          },
          'isLeadCaptured': false,
        });
        print("🛑 New Stop Detected!");
      } else {
        // UPDATE EXISTING STOP
        await activeStops.docs.first.reference.update({'duration': duration});
        print("🛑 Stop Duration Updated: $duration min");
      }
    } else {
      // MOVEMENT RESUMED
      if (activeStops.docs.isNotEmpty) {
        await activeStops.docs.first.reference.update({
          'departureTime': FieldValue.serverTimestamp(),
        });
        print("🚀 Stop Ended (Movement Resumed)");
      }
    }
  } catch (e) {
    print("Error in stop detection: $e");
  }
}

class BackgroundLocationService {
  static final BackgroundLocationService _instance =
      BackgroundLocationService._internal();
  factory BackgroundLocationService() => _instance;
  BackgroundLocationService._internal();

  Future<void> initialize() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: true, // Set to false in production
    );
  }

  Future<void> startTracking(String sessionId) async {
    // Save active session ID locally
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_session_id', sessionId);

    // Register Periodic Task (15 mins)
    await Workmanager().registerPeriodicTask(
      "location_tracking_periodic",
      fetchLocationTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: false,
        requiresCharging: false,
        requiresDeviceIdle: false,
      ),
      inputData: {'sessionId': sessionId},
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );

    print("Background tracking started for session: $sessionId");
  }

  Future<void> stopTracking() async {
    await Workmanager().cancelAll();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('active_session_id');

    print("Background tracking stopped.");
  }
}
