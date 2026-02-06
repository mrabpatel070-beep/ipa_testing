import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role; // 'admin' or 'staff'
  final String companyId;
  final DateTime createdAt;
  final DateTime? lastLogin;

  // Notification preferences
  final String notificationTime; // "10:00" format (24-hour)
  final bool notificationsEnabled;
  final DateTime? notificationTimeUpdated;

  // FCM token for push notifications
  final String? fcmToken;
  final DateTime? fcmTokenUpdated;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.companyId,
    required this.createdAt,
    this.lastLogin,
    this.notificationTime = '10:00', // Default 10:00 AM
    this.notificationsEnabled = true,
    this.notificationTimeUpdated,
    this.fcmToken,
    this.fcmTokenUpdated,
  });

  // Convert to Map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'companyId': companyId,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLogin': lastLogin != null ? Timestamp.fromDate(lastLogin!) : null,
      'notificationTime': notificationTime,
      'notificationsEnabled': notificationsEnabled,
      'notificationTimeUpdated': notificationTimeUpdated != null
          ? Timestamp.fromDate(notificationTimeUpdated!)
          : null,
      'fcmToken': fcmToken,
      'fcmTokenUpdated': fcmTokenUpdated != null
          ? Timestamp.fromDate(fcmTokenUpdated!)
          : null,
    };
  }

  // Create from Firebase Document
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'staff',
      companyId: map['companyId'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      lastLogin: map['lastLogin'] != null
          ? (map['lastLogin'] as Timestamp).toDate()
          : null,
      notificationTime: map['notificationTime'] ?? '10:00',
      notificationsEnabled: map['notificationsEnabled'] ?? true,
      notificationTimeUpdated: map['notificationTimeUpdated'] != null
          ? (map['notificationTimeUpdated'] as Timestamp).toDate()
          : null,
      fcmToken: map['fcmToken'],
      fcmTokenUpdated: map['fcmTokenUpdated'] != null
          ? (map['fcmTokenUpdated'] as Timestamp).toDate()
          : null,
    );
  }

  // Check if user is admin
  bool get isAdmin => role == 'admin';

  // Check if user is staff
  bool get isStaff => role == 'staff';

  // Get notification time as TimeOfDay
  TimeOfDay getNotificationTimeOfDay() {
    try {
      final parts = notificationTime.split(':');
      return TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
    } catch (e) {
      return const TimeOfDay(hour: 10, minute: 0); // Default fallback
    }
  }

  // Format TimeOfDay to string for storage
  static String formatTimeOfDay(TimeOfDay time) {
    return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
  }

  // Get formatted notification time for display (12-hour format)
  String getFormattedNotificationTime() {
    final time = getNotificationTimeOfDay();
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  // Create a copy with updated fields
  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    String? companyId,
    DateTime? createdAt,
    DateTime? lastLogin,
    String? notificationTime,
    bool? notificationsEnabled,
    DateTime? notificationTimeUpdated,
    String? fcmToken,
    DateTime? fcmTokenUpdated,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      companyId: companyId ?? this.companyId,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
      notificationTime: notificationTime ?? this.notificationTime,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationTimeUpdated: notificationTimeUpdated ?? this.notificationTimeUpdated,
      fcmToken: fcmToken ?? this.fcmToken,
      fcmTokenUpdated: fcmTokenUpdated ?? this.fcmTokenUpdated,
    );
  }
}