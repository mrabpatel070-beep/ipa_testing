import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'notification_action_handler.dart';

/// Professional NotificationService for Lead Follow-up Reminders
/// Features:
/// - Orange accent color (#FF6D00)
/// - App icon as large icon
/// - Expandable notes view
/// - Action buttons (Call Now, Dismiss)
/// - Click to navigate to lead details
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // Notification Channels
  static const String _followUpChannelId = 'followup_reminders';
  static const String _followUpChannelName = 'Follow-up Reminders';
  static const String _followUpChannelDesc =
      'Reminders for customer follow-ups and tasks';

  /// Initialize notification system
  Future<void> initialize() async {
    if (_initialized) return;

    // Initialize timezone database
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    // Android settings - use app launcher icon
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/launcher_icon',
    );

    // iOS settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // Initialize with notification tap handler
    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse:
          _onBackgroundNotificationTapped,
    );

    // Create notification channels for Android
    if (Platform.isAndroid) {
      await _createNotificationChannels();
      // Request permissions for Android 13+
      await _requestPermissions();
    }

    _initialized = true;
    debugPrint('✅ NotificationService initialized with professional styling');

    // Check if app was launched from notification
    final launchDetails =
        await _notifications.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final response = launchDetails!.notificationResponse;
      if (response != null) {
        debugPrint('🚀 App launched from notification tap!');
        // Delay slightly to ensure navigator is ready
        Future.delayed(const Duration(milliseconds: 500), () {
          _onNotificationTapped(response);
        });
      }
    }
  }

  // Background notification handler (must be top-level or static)
  @pragma('vm:entry-point')
  static void _onBackgroundNotificationTapped(NotificationResponse response) {
    debugPrint('🔔 Background notification tapped: ${response.payload}');
    // This will be handled when app opens
  }

  /// Create notification channels for Android
  Future<void> _createNotificationChannels() async {
    final androidPlugin =
        _notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

    if (androidPlugin != null) {
      // Main follow-up reminders channel with CUSTOM SOUND
      // IMPORTANT: Sound can only be set when channel is first created!
      // If you change the sound, you must:
      // 1. Uninstall the app, OR
      // 2. Change the channel ID
      const followUpChannel = AndroidNotificationChannel(
        _followUpChannelId,
        _followUpChannelName,
        description: _followUpChannelDesc,
        importance: Importance.high,
        playSound: true,
        // 🔊 CUSTOM SOUND - Place your mp3 in: android/app/src/main/res/raw/notification_sound.mp3
        sound: RawResourceAndroidNotificationSound('notification_sound'),
        enableVibration: true,
        showBadge: true,
        enableLights: true,
        ledColor: Color(0xFFFF6D00),
      );

      await androidPlugin.createNotificationChannel(followUpChannel);
      debugPrint(
        '✅ Notification channel created with custom sound: $_followUpChannelId',
      );
    }
  }

  /// Request permissions (Android 13+)
  Future<bool> _requestPermissions() async {
    final androidPlugin =
        _notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

    if (androidPlugin != null) {
      // Request notification permission
      final granted = await androidPlugin.requestNotificationsPermission();
      debugPrint('📢 Notification permission: $granted');

      // Check and request exact alarm permission
      final canScheduleExact =
          await androidPlugin.canScheduleExactNotifications();
      debugPrint('⏰ Can schedule exact alarms: $canScheduleExact');

      if (canScheduleExact != true) {
        await androidPlugin.requestExactAlarmsPermission();
      }

      return granted ?? false;
    }
    return true;
  }

  /// Handle notification tap and action buttons
  void _onNotificationTapped(NotificationResponse response) {
    final String? payload = response.payload;
    final String? actionId = response.actionId;

    debugPrint('🔔 Notification tapped - Action: $actionId, Payload: $payload');

    // Parse payload
    final data = NotificationActionHandler.parsePayload(payload);
    final leadId = data['leadId'] ?? '';
    final phoneNumber = data['phone'] ?? '';
    final companyId = data['company'] ?? '';

    if (actionId == 'call_now') {
      // Handle "Call Now" action button
      debugPrint('📞 Call Now action triggered');
      if (phoneNumber.isNotEmpty) {
        NotificationActionHandler.makePhoneCall(phoneNumber);
      } else {
        debugPrint('❌ No phone number in payload');
      }
    } else if (actionId == 'dismiss') {
      // Handle "Dismiss" action button - explicitly cancel the notification
      debugPrint('✓ Reminder dismissed');
      if (response.id != null) {
        _notifications.cancel(response.id!);
        debugPrint('🗑️ Notification cancelled: ${response.id}');
      }
      NotificationActionHandler.showSuccessSnackBar('Reminder dismissed');
    } else {
      // Handle notification body tap - navigate to lead details
      debugPrint('📱 Navigating to lead details');
      if (leadId.isNotEmpty && companyId.isNotEmpty) {
        NotificationActionHandler.navigateToLeadDetails(
          leadId: leadId,
          companyId: companyId,
        );
      }
    }
  }

  /// Show professional follow-up reminder notification (immediate)
  Future<void> showFollowUpReminder({
    required int id,
    required String customerName,
    required String notes,
    required String leadId,
    String? phoneNumber,
    String? companyId,
  }) async {
    debugPrint('🎨 Creating professional notification for $customerName');

    // Professional Android notification details
    final androidDetails = AndroidNotificationDetails(
      _followUpChannelId,
      _followUpChannelName,
      channelDescription: _followUpChannelDesc,
      importance: Importance.high,
      priority: Priority.high,

      // 🎨 PROFESSIONAL STYLING
      color: const Color(0xFFFF6D00), // Orange accent
      colorized: true,

      // 📱 LARGE ICON - App icon
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),

      // 📝 EXPANDED VIEW - Shows full notes
      styleInformation: BigTextStyleInformation(
        notes.isNotEmpty ? notes : 'Time to follow up with this lead!',
        contentTitle: '📞 Call $customerName',
        summaryText: 'Follow-up Reminder',
        htmlFormatContentTitle: true,
        htmlFormatBigText: true,
        htmlFormatSummaryText: true,
      ),

      // 🔘 ACTION BUTTONS
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'call_now',
          '📞 Call Now',
          showsUserInterface: true,
          cancelNotification: false,
        ),
        const AndroidNotificationAction(
          'dismiss',
          '✓ Dismiss',
          showsUserInterface: true, // Must be true for handler to work
          cancelNotification: false, // We cancel manually in handler
        ),
      ],

      // ⚙️ VISIBILITY & BEHAVIOR
      visibility: NotificationVisibility.public,
      ticker: 'Follow-up reminder for $customerName',
      category: AndroidNotificationCategory.reminder,

      // 🔊 SOUND & VIBRATION
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
      playSound: true,
      // 🎵 CUSTOM SOUND - File: android/app/src/main/res/raw/notification_sound.mp3
      sound: const RawResourceAndroidNotificationSound('notification_sound'),

      // 💡 LED LIGHTS
      enableLights: true,
      ledColor: const Color(0xFFFF6D00),
      ledOnMs: 1000,
      ledOffMs: 500,

      // 📱 DISPLAY OPTIONS
      showWhen: true,
      when: DateTime.now().millisecondsSinceEpoch,
      autoCancel: true,
      ongoing: false,
      fullScreenIntent: false,
    );

    // iOS notification details
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      subtitle: 'Follow-up Reminder',
      threadIdentifier: _followUpChannelId,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Create payload with all lead information
    final String payload =
        'leadId:$leadId|phone:${phoneNumber ?? ""}|company:${companyId ?? ""}';

    await _notifications.show(
      id,
      '📞 Call $customerName',
      'Follow-up Reminder • Tap to view details',
      platformDetails,
      payload: payload,
    );

    debugPrint('✅ Professional notification displayed for $customerName');
  }

  /// Schedule a follow-up reminder for future time
  Future<void> scheduleFollowUpReminder({
    required int id,
    required String customerName,
    required String notes,
    required String leadId,
    required DateTime scheduledTime,
    String? phoneNumber,
    String? companyId,
  }) async {
    final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);
    final now = tz.TZDateTime.now(tz.local);

    // Don't schedule if in the past
    if (tzScheduledTime.isBefore(now)) {
      debugPrint('⚠️ Cannot schedule for past time: $tzScheduledTime');
      return;
    }

    debugPrint(
      '📅 Scheduling notification for $customerName at $tzScheduledTime',
    );

    // Professional Android notification details
    final androidDetails = AndroidNotificationDetails(
      _followUpChannelId,
      _followUpChannelName,
      channelDescription: _followUpChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      color: const Color(0xFFFF6D00),
      colorized: true,
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
      styleInformation: BigTextStyleInformation(
        notes.isNotEmpty ? notes : 'Time to follow up with this lead!',
        contentTitle: '📞 Call $customerName',
        summaryText: 'Follow-up Reminder',
      ),
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'call_now',
          '📞 Call Now',
          showsUserInterface: true,
          cancelNotification: false,
        ),
        const AndroidNotificationAction(
          'dismiss',
          '✓ Dismiss',
          showsUserInterface: true, // Must be true for handler to work
          cancelNotification: false, // We cancel manually in handler
        ),
      ],
      enableVibration: true,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('notification_sound'),
      category: AndroidNotificationCategory.reminder,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      subtitle: 'Follow-up Reminder',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final String payload =
        'leadId:$leadId|phone:${phoneNumber ?? ""}|company:${companyId ?? ""}';

    await _notifications.zonedSchedule(
      id,
      '📞 Call $customerName',
      'Follow-up Reminder • Tap to view details',
      tzScheduledTime,
      platformDetails,
      payload: payload,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    debugPrint('✅ Scheduled notification #$id for $tzScheduledTime');
  }

  /// Show immediate test notification
  Future<void> showTestNotification() async {
    await showFollowUpReminder(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      customerName: 'Test Customer',
      notes:
          'This is a test notification to verify the professional styling is working correctly.\n\nYou should see:\n• Orange accent color\n• App icon\n• Call Now & Dismiss buttons',
      leadId: 'test_lead',
      phoneNumber: '+919876543210',
      companyId: 'test_company',
    );
    debugPrint('✅ Test notification sent');
  }

  /// Schedule a test notification (10 seconds from now)
  Future<void> scheduleTestNotification() async {
    final scheduledTime = DateTime.now().add(const Duration(seconds: 10));

    await scheduleFollowUpReminder(
      id: 999,
      customerName: 'Scheduled Test',
      notes: 'This notification was scheduled 10 seconds ago!',
      leadId: 'test_scheduled',
      scheduledTime: scheduledTime,
      phoneNumber: '+919876543210',
      companyId: 'test_company',
    );

    debugPrint('✅ Test notification scheduled for 10 seconds from now');
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
    debugPrint('❌ Cancelled notification #$id');
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
    debugPrint('❌ Cancelled all notifications');
  }

  /// Get all pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }

  /// Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    if (Platform.isAndroid) {
      final result =
          await _notifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled();
      return result ?? false;
    }
    return true;
  }
}
