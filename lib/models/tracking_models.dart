import 'package:cloud_firestore/cloud_firestore.dart';

class WorkSession {
  final String sessionId;
  final String userId;
  final String userName;
  final String companyId; // Added for filtering
  final DateTime date;
  final DateTime startTime;
  final DateTime? endTime;
  final String status; // 'active', 'completed', 'abandoned'
  final SessionLocation startLocation;
  final SessionLocation? endLocation;
  final double totalDistance; // in km
  final int totalStops;
  final int leadsAdded;
  final List<String> placesVisited;

  WorkSession({
    required this.sessionId,
    required this.userId,
    required this.userName,
    required this.companyId,
    required this.date,
    required this.startTime,
    this.endTime,
    required this.status,
    required this.startLocation,
    this.endLocation,
    this.totalDistance = 0,
    this.totalStops = 0,
    this.leadsAdded = 0,
    this.placesVisited = const [],
  });

  factory WorkSession.fromMap(Map<String, dynamic> map) {
    return WorkSession(
      sessionId: map['sessionId'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      companyId: map['companyId'] ?? '',
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: (map['endTime'] as Timestamp?)?.toDate(),
      status: map['status'] ?? 'unknown',
      startLocation: SessionLocation.fromMap(map['startLocation'] ?? {}),
      endLocation:
          map['endLocation'] != null
              ? SessionLocation.fromMap(map['endLocation'])
              : null,
      totalDistance: (map['totalDistance'] ?? 0).toDouble(),
      totalStops: map['totalStops'] ?? 0,
      leadsAdded: map['leadsAdded'] ?? 0,
      placesVisited: List<String>.from(map['placesVisited'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'userId': userId,
      'userName': userName,
      'companyId': companyId,
      'date': date.toIso8601String().split('T')[0],
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'status': status,
      'startLocation': startLocation.toMap(),
      'endLocation': endLocation?.toMap(),
      // Add root-level location fields for easy admin tracking access
      'lastLatitude': startLocation.latitude,
      'lastLongitude': startLocation.longitude,
      'lastCity': startLocation.address,
      'lastLocationUpdate': Timestamp.fromDate(startTime),
      'distanceTraveled': totalDistance,
      'totalDistance': totalDistance,
      'totalStops': totalStops,
      'leadsAdded': leadsAdded,
      'placesVisited': placesVisited,
    };
  }
}

class SessionLocation {
  final double latitude;
  final double longitude;
  final String address;
  final String placeName;

  SessionLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.placeName,
  });

  factory SessionLocation.fromMap(Map<String, dynamic> map) {
    return SessionLocation(
      latitude: (map['lat'] ?? 0).toDouble(),
      longitude: (map['lng'] ?? 0).toDouble(),
      address: map['address'] ?? '',
      placeName: map['placeName'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'lat': latitude,
      'lng': longitude,
      'address': address,
      'placeName': placeName,
    };
  }
}

class LocationPoint {
  final String pointId;
  final String sessionId;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final double accuracy;
  final double speed;
  final double heading;
  final String placeName;
  final bool isMoving;
  final bool isStop;
  final String? stopId;
  final int batteryLevel;

  LocationPoint({
    required this.pointId,
    required this.sessionId,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    this.accuracy = 0,
    this.speed = 0,
    this.heading = 0,
    this.placeName = 'Unknown',
    this.isMoving = false,
    this.isStop = false,
    this.stopId,
    this.batteryLevel = 0,
  });

  factory LocationPoint.fromMap(Map<String, dynamic> map) {
    return LocationPoint(
      pointId: map['pointId'] ?? '',
      sessionId: map['sessionId'] ?? '',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      latitude: (map['latitude'] ?? 0).toDouble(),
      longitude: (map['longitude'] ?? 0).toDouble(),
      accuracy: (map['accuracy'] ?? 0).toDouble(),
      speed: (map['speed'] ?? 0).toDouble(),
      heading: (map['heading'] ?? 0).toDouble(),
      placeName: map['placeName'] ?? 'Unknown',
      isMoving: map['isMoving'] ?? false,
      isStop: map['isStop'] ?? false,
      stopId: map['stopId'],
      batteryLevel: map['batteryLevel'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pointId': pointId,
      'sessionId': sessionId,
      'timestamp': Timestamp.fromDate(timestamp),
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'speed': speed,
      'heading': heading,
      'placeName': placeName,
      'isMoving': isMoving,
      'isStop': isStop,
      'stopId': stopId,
      'batteryLevel': batteryLevel,
    };
  }
}

class DetectedStop {
  final String stopId;
  final String sessionId;
  final DateTime arrivalTime;
  final DateTime? departureTime;
  final int duration; // in minutes
  final SessionLocation location;
  final bool isLeadCaptured;
  final String? leadId;
  final String? clientName;
  final String placeType;

  DetectedStop({
    required this.stopId,
    required this.sessionId,
    required this.arrivalTime,
    this.departureTime,
    this.duration = 0,
    required this.location,
    this.isLeadCaptured = false,
    this.leadId,
    this.clientName,
    this.placeType = 'unknown',
  });

  Map<String, dynamic> toMap() {
    return {
      'stopId': stopId,
      'sessionId': sessionId,
      'arrivalTime': Timestamp.fromDate(arrivalTime),
      'departureTime':
          departureTime != null ? Timestamp.fromDate(departureTime!) : null,
      'duration': duration,
      'location': location.toMap(),
      'isLeadCaptured': isLeadCaptured,
      'leadId': leadId,
      'clientName': clientName,
      'placeType': placeType,
    };
  }
}
