import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    as fln;
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/lead_model.dart';
import 'notification_service.dart';

/// Enterprise-grade Follow-up Scheduler
/// Features:
/// - Schedule reminders based on lead follow-up dates
/// - Restore notifications on app startup
/// - Clean up past notifications
/// - Professional notification styling via NotificationService
class FollowUpScheduler {
  static final FollowUpScheduler _instance = FollowUpScheduler._internal();
  factory FollowUpScheduler() => _instance;
  FollowUpScheduler._internal();

  final fln.FlutterLocalNotificationsPlugin _notifications =
      fln.FlutterLocalNotificationsPlugin();

  /// Initialize the scheduler (timezone only, notifications handled by NotificationService)
  Future<void> initialize() async {
    tzdata.initializeTimeZones();
    debugPrint('✅ FollowUpScheduler initialized');
  }

  /// Schedule a follow-up reminder using professional NotificationService
  Future<void> scheduleFollowUp({
    required LeadModel lead,
    required String userId,
    required String companyId,
    TimeOfDay? notificationTime,
  }) async {
    if (lead.followUpDate == null) {
      debugPrint('⚠️ No follow-up date set for ${lead.name}');
      return;
    }

    // Default to 10:00 AM if not provided
    final time = notificationTime ?? const TimeOfDay(hour: 10, minute: 0);

    final now = DateTime.now();
    var scheduledDate = DateTime(
      lead.followUpDate!.year,
      lead.followUpDate!.month,
      lead.followUpDate!.day,
      time.hour,
      time.minute,
    );

    // If past, don't schedule
    if (scheduledDate.isBefore(now)) {
      debugPrint('⚠️ Date in past for ${lead.name}, skipping schedule');
      return;
    }

    try {
      // Use the professional NotificationService
      await NotificationService().scheduleFollowUpReminder(
        id: lead.id.hashCode,
        customerName: lead.name,
        notes: lead.notes,
        leadId: lead.id,
        scheduledTime: scheduledDate,
        phoneNumber: lead.phone,
        companyId: companyId,
      );

      debugPrint('📅 Scheduled follow-up for ${lead.name} at $scheduledDate');

      // Update Firestore with notification info
      await FirebaseFirestore.instance
          .collection('companies')
          .doc(companyId)
          .collection('leads')
          .doc(lead.id)
          .update({
            'followUpNotificationId': lead.id.hashCode,
            'notificationScheduled': true,
            'notificationTime': '${time.hour}:${time.minute}',
          });

      debugPrint('✅ Firestore updated for ${lead.name}');
    } catch (e) {
      debugPrint('❌ Failed to schedule notification: $e');
    }
  }

  /// Cancel a reminder
  Future<void> cancelFollowUp(String leadId) async {
    await _notifications.cancel(leadId.hashCode);
    debugPrint('❌ Cancelled reminder for $leadId');
  }

  /// Cancel all follow-ups
  Future<void> cancelAllFollowUps() async {
    await _notifications.cancelAll();
    debugPrint('❌ Cancelled all reminders');
  }

  /// Reschedule a follow-up (cancel old + schedule new)
  Future<void> rescheduleFollowUp({
    required LeadModel lead,
    required String userId,
    required String companyId,
    TimeOfDay? notificationTime,
  }) async {
    await cancelFollowUp(lead.id);
    await scheduleFollowUp(
      lead: lead,
      userId: userId,
      companyId: companyId,
      notificationTime: notificationTime,
    );
  }

  /// Restore notifications on app startup
  /// Re-schedules all pending follow-ups from Firestore
  Future<void> restoreNotifications(String userId) async {
    debugPrint('🔄 Restoring notifications for user: $userId');

    try {
      // Get user's company ID first
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();

      if (!userDoc.exists) {
        debugPrint('❌ User document not found');
        return;
      }

      final companyId = userDoc.data()?['companyId'] as String?;
      if (companyId == null) {
        debugPrint('❌ Company ID not found for user');
        return;
      }

      // Get all leads with future follow-up dates
      final now = DateTime.now();
      final leadsQuery =
          await FirebaseFirestore.instance
              .collection('companies')
              .doc(companyId)
              .collection('leads')
              .where(
                'followUpDate',
                isGreaterThanOrEqualTo: Timestamp.fromDate(now),
              )
              .get();

      debugPrint(
        '📋 Found ${leadsQuery.docs.length} leads with future follow-ups',
      );

      int scheduledCount = 0;
      for (final doc in leadsQuery.docs) {
        try {
          final lead = LeadModel.fromMap(doc.data(), doc.id);

          // Parse notification time if stored
          TimeOfDay? notificationTime;
          final timeStr = doc.data()['notificationTime'] as String?;
          if (timeStr != null && timeStr.contains(':')) {
            final parts = timeStr.split(':');
            notificationTime = TimeOfDay(
              hour: int.tryParse(parts[0]) ?? 10,
              minute: int.tryParse(parts[1]) ?? 0,
            );
          }

          await scheduleFollowUp(
            lead: lead,
            userId: userId,
            companyId: companyId,
            notificationTime: notificationTime,
          );
          scheduledCount++;
        } catch (e) {
          debugPrint('⚠️ Error scheduling lead ${doc.id}: $e');
        }
      }

      debugPrint('✅ Restored $scheduledCount notifications');
    } catch (e) {
      debugPrint('❌ Error restoring notifications: $e');
    }
  }

  /// Clean up past notifications from Firestore
  /// Removes notification flags from leads with past follow-up dates
  Future<void> cleanUpPastNotifications(String userId) async {
    debugPrint('🧹 Cleaning up past notifications for user: $userId');

    try {
      // Get user's company ID
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();

      if (!userDoc.exists) {
        debugPrint('❌ User document not found');
        return;
      }

      final companyId = userDoc.data()?['companyId'] as String?;
      if (companyId == null) {
        debugPrint('❌ Company ID not found for user');
        return;
      }

      // Get all leads with past follow-up dates that still have notification scheduled
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      final leadsQuery =
          await FirebaseFirestore.instance
              .collection('companies')
              .doc(companyId)
              .collection('leads')
              .where('followUpDate', isLessThan: Timestamp.fromDate(startOfDay))
              .where('notificationScheduled', isEqualTo: true)
              .get();

      debugPrint(
        '📋 Found ${leadsQuery.docs.length} leads with past notifications to clean',
      );

      int cleanedCount = 0;
      final batch = FirebaseFirestore.instance.batch();

      for (final doc in leadsQuery.docs) {
        batch.update(doc.reference, {
          'notificationScheduled': false,
          'followUpNotificationId': FieldValue.delete(),
        });
        cleanedCount++;
      }

      if (cleanedCount > 0) {
        await batch.commit();
        debugPrint('✅ Cleaned up $cleanedCount past notifications');
      } else {
        debugPrint('✅ No past notifications to clean');
      }
    } catch (e) {
      debugPrint('❌ Error cleaning up notifications: $e');
    }
  }

  /// Get count of pending notifications
  Future<int> getPendingCount() async {
    final pending = await _notifications.pendingNotificationRequests();
    return pending.length;
  }
}
