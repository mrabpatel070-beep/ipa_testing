import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class LeadModel {
  final String id;
  final String name;
  final String company;
  final String phone;
  final String? email;
  final String city;
  final String state;
  final List<String> interests; // Product interests
  final String
  priority; // Now represents business type: 'Dealer', 'Retailer', 'Manufacturer', 'Distributor', 'Other'
  final String notes;
  final DateTime? followUpDate;
  final String addedBy; // User UID
  final String addedByName; // User Name for display
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? interestLevel; // 'Strong', 'Potential', 'Weak'
  final String? visitingCardUrl;

  // Notification tracking fields
  final int?
  followUpNotificationId; // Unique ID for scheduled notification (hash of leadId)
  final bool notificationScheduled; // Whether notification has been scheduled
  final String?
  notificationTime; // User's notification time at time of scheduling (e.g., "10:00")

  // New fields for Status and History
  final LeadStatus status;
  final List<FollowUpLog> followUpHistory;

  LeadModel({
    required this.id,
    required this.name,
    required this.company,
    required this.phone,
    this.email,
    required this.city,
    required this.state,
    required this.interests,
    required this.priority,
    this.notes = '',
    this.followUpDate,
    required this.addedBy,
    required this.addedByName,
    required this.createdAt,
    required this.updatedAt,
    this.interestLevel,
    this.visitingCardUrl,
    this.followUpNotificationId,
    this.notificationScheduled = false,
    this.notificationTime,
    this.status = LeadStatus.open,
    this.followUpHistory = const [],
  });

  // Convert to Map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'company': company,
      'phone': phone,
      'email': email,
      'city': city,
      'state': state,
      'interests': interests,
      'priority': priority,
      'notes': notes,
      'followUpDate':
          followUpDate != null ? Timestamp.fromDate(followUpDate!) : null,
      'addedBy': addedBy,
      'addedByName': addedByName,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'interestLevel': interestLevel,
      'visitingCardUrl': visitingCardUrl,
      'followUpNotificationId': followUpNotificationId,
      'notificationScheduled': notificationScheduled,
      'notificationTime': notificationTime,
      'status': status.name,
      'followUpHistory': followUpHistory.map((x) => x.toMap()).toList(),
    };
  }

  // Create from Firebase Document
  factory LeadModel.fromMap(Map<String, dynamic> map, String documentId) {
    // Migration: Convert old priority values to new business types
    String rawPriority = map['priority'] ?? 'Other';
    String migratedPriority = _migratePriority(rawPriority);

    return LeadModel(
      id: documentId,
      name: map['name'] ?? '',
      company: map['company'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'],
      city: map['city'] ?? '',
      state: map['state'] ?? '',
      interests: List<String>.from(map['interests'] ?? []),
      priority: migratedPriority,
      notes: map['notes'] ?? '',
      followUpDate:
          map['followUpDate'] != null
              ? (map['followUpDate'] as Timestamp).toDate()
              : null,
      addedBy: map['addedBy'] ?? '',
      addedByName: map['addedByName'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      interestLevel: map['interestLevel'],
      visitingCardUrl: map['visitingCardUrl'],
      followUpNotificationId: map['followUpNotificationId'],
      notificationScheduled: map['notificationScheduled'] ?? false,
      notificationTime: map['notificationTime'],
      status:
          map['status'] != null
              ? LeadStatus.values.firstWhere(
                (e) => e.name == map['status'],
                orElse: () => LeadStatus.open,
              )
              : LeadStatus.open,
      followUpHistory:
          map['followUpHistory'] != null
              ? List<FollowUpLog>.from(
                (map['followUpHistory'] as List).map(
                  (x) => FollowUpLog.fromMap(x),
                ),
              )
              : [],
    );
  }

  // Helper method to migrate old priority values
  static String _migratePriority(String oldPriority) {
    switch (oldPriority) {
      case 'Hot':
        return BusinessType.dealer; // Hot leads -> Dealers (most valuable)
      case 'Warm':
        return BusinessType.retailer; // Warm leads -> Retailers
      case 'Cold':
        return BusinessType.other; // Cold leads -> Other
      default:
        // If it's already a new value, return as is
        if (BusinessType.all.contains(oldPriority)) {
          return oldPriority;
        }
        return BusinessType.other;
    }
  }

  // Copy with method for updating
  LeadModel copyWith({
    String? name,
    String? company,
    String? phone,
    String? email,
    String? city,
    String? state,
    List<String>? interests,
    String? priority,
    String? notes,
    DateTime? followUpDate,
    DateTime? updatedAt,
    String? interestLevel,
    String? visitingCardUrl,
    int? followUpNotificationId,
    bool? notificationScheduled,
    String? notificationTime,
    LeadStatus? status,
    List<FollowUpLog>? followUpHistory,
  }) {
    return LeadModel(
      id: id,
      name: name ?? this.name,
      company: company ?? this.company,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      city: city ?? this.city,
      state: state ?? this.state,
      interests: interests ?? this.interests,
      priority: priority ?? this.priority,
      notes: notes ?? this.notes,
      followUpDate: followUpDate ?? this.followUpDate,
      addedBy: addedBy,
      addedByName: addedByName,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      interestLevel: interestLevel ?? this.interestLevel,
      visitingCardUrl: visitingCardUrl ?? this.visitingCardUrl,
      followUpNotificationId:
          followUpNotificationId ?? this.followUpNotificationId,
      notificationScheduled:
          notificationScheduled ?? this.notificationScheduled,
      notificationTime: notificationTime ?? this.notificationTime,
      status: status ?? this.status,
      followUpHistory: followUpHistory ?? this.followUpHistory,
    );
  }

  // Check if follow-up is overdue
  bool get isOverdue {
    if (followUpDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final followUp = DateTime(
      followUpDate!.year,
      followUpDate!.month,
      followUpDate!.day,
    );
    return followUp.isBefore(today);
  }

  // Check if follow-up is today
  bool get isToday {
    if (followUpDate == null) return false;
    final now = DateTime.now();
    return followUpDate!.year == now.year &&
        followUpDate!.month == now.month &&
        followUpDate!.day == now.day;
  }

  // Check if follow-up is upcoming (within 3 days)
  bool get isUpcoming {
    if (followUpDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final followUp = DateTime(
      followUpDate!.year,
      followUpDate!.month,
      followUpDate!.day,
    );
    final difference = followUp.difference(today).inDays;
    return difference > 0 && difference <= 3;
  }

  // Get formatted follow-up status
  String get followUpStatus {
    if (status == LeadStatus.closed) return 'Closed';
    if (status == LeadStatus.confirmed) return 'Confirmed';
    if (followUpDate == null) return 'No follow-up';
    if (isOverdue) return 'Overdue';
    if (isToday) return 'Today';
    if (isUpcoming) return 'Upcoming';
    return 'Scheduled';
  }

  // Get follow-up status color
  Color get followUpStatusColor {
    if (status == LeadStatus.closed) return Colors.red;
    if (status == LeadStatus.confirmed) return Colors.green;
    if (followUpDate == null) return Colors.grey;
    if (isOverdue) return Colors.red;
    if (isToday) return Colors.orange;
    if (isUpcoming) return Colors.blue;
    return Colors.green;
  }
}

enum LeadStatus {
  open,
  confirmed,
  closed;

  String get label {
    switch (this) {
      case LeadStatus.open:
        return 'Open';
      case LeadStatus.confirmed:
        return 'Confirmed';
      case LeadStatus.closed:
        return 'Closed';
    }
  }

  Color get color {
    switch (this) {
      case LeadStatus.open:
        return Colors.blue;
      case LeadStatus.confirmed:
        return Colors.green;
      case LeadStatus.closed:
        return Colors.red;
    }
  }
}

class FollowUpLog {
  final String id;
  final DateTime date;
  final String note;
  final String addedBy;
  final String addedByName;
  final DateTime? nextFollowUpDate;
  final String? statusChange; // 'Open' -> 'Confirmed', etc.

  FollowUpLog({
    required this.id,
    required this.date,
    required this.note,
    required this.addedBy,
    required this.addedByName,
    this.nextFollowUpDate,
    this.statusChange,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': Timestamp.fromDate(date),
      'note': note,
      'addedBy': addedBy,
      'addedByName': addedByName,
      'nextFollowUpDate':
          nextFollowUpDate != null
              ? Timestamp.fromDate(nextFollowUpDate!)
              : null,
      'statusChange': statusChange,
    };
  }

  factory FollowUpLog.fromMap(Map<String, dynamic> map) {
    return FollowUpLog(
      id: map['id'] ?? '',
      date: (map['date'] as Timestamp).toDate(),
      note: map['note'] ?? '',
      addedBy: map['addedBy'] ?? '',
      addedByName: map['addedByName'] ?? '',
      nextFollowUpDate:
          map['nextFollowUpDate'] != null
              ? (map['nextFollowUpDate'] as Timestamp).toDate()
              : null,
      statusChange: map['statusChange'],
    );
  }
}

// Business Type enum (replacing Priority)
class BusinessType {
  static const String dealer = 'Dealer';
  static const String retailer = 'Retailer';
  static const String manufacturer = 'Manufacturer';
  static const String distributor = 'Distributor';
  static const String other = 'Other';

  static List<String> all = [
    distributor,
    dealer,
    manufacturer,
    retailer,
    other,
  ];

  // Get icon for each business type
  static IconData getIcon(String type) {
    switch (type) {
      case dealer:
        return Icons.store; // Store icon for dealers
      case retailer:
        return Icons.shopping_bag; // Shopping bag for retailers
      case manufacturer:
        return Icons.precision_manufacturing; // Factory icon
      case distributor:
        return Icons.local_shipping; // Truck icon for distributors
      case other:
        return Icons.business; // Generic business icon
      default:
        return Icons.business;
    }
  }

  // Get color for each business type
  static Color getColor(String type) {
    switch (type) {
      case dealer:
        return Color(0xFF2E7D32); // Green - High value
      case retailer:
        return Color(0xFF1976D2); // Blue - Medium value
      case manufacturer:
        return Color(0xFF7B1FA2); // Purple - High potential
      case distributor:
        return Color(0xFFE64A19); // Orange - Distribution
      case other:
        return Color(0xFF616161); // Gray - Other
      default:
        return Color(0xFF616161);
    }
  }

  // Interest Level colors
  static Color getInterestColor(String level) {
    switch (level) {
      case 'Strong':
        return Colors.red;
      case 'Potential':
        return Colors.green;
      case 'Weak':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  // Get display emoji
  static String getEmoji(String type) {
    switch (type) {
      case dealer:
        return '🏪';
      case retailer:
        return '🛍️';
      case manufacturer:
        return '🏭';
      case distributor:
        return '🚛';
      case other:
        return '💼';
      default:
        return '💼';
    }
  }
}

// Keep Priority class for backward compatibility (deprecated)
@Deprecated('Use BusinessType instead')
class Priority {
  static const String hot = 'Hot';
  static const String warm = 'Warm';
  static const String cold = 'Cold';

  static List<String> all = [hot, warm, cold];
}
