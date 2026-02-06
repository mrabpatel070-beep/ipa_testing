import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/lead_model.dart';

/// Handles notification actions and navigation
/// Provides global navigator key for deep linking from notifications
class NotificationActionHandler {
  // Global navigator key - MUST be added to MaterialApp
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Parse notification payload
  /// Format: "leadId:xxx|phone:xxx|company:xxx"
  static Map<String, String> parsePayload(String? payload) {
    if (payload == null || payload.isEmpty) {
      return {};
    }

    final Map<String, String> data = {};
    final parts = payload.split('|');

    for (var part in parts) {
      final keyValue = part.split(':');
      if (keyValue.length >= 2) {
        // Handle phone numbers with colons (edge case)
        data[keyValue[0]] = keyValue.sublist(1).join(':');
      }
    }

    return data;
  }

  /// Handle "Call Now" action - launches phone dialer
  static Future<void> makePhoneCall(String phoneNumber) async {
    if (phoneNumber.isEmpty) {
      debugPrint('❌ No phone number provided');
      _showErrorSnackBar('No phone number available');
      return;
    }

    // Clean phone number - keep only digits and +
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    final Uri phoneUri = Uri(scheme: 'tel', path: cleanNumber);

    try {
      debugPrint('📞 Attempting to call: $cleanNumber');
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
        debugPrint('✅ Phone dialer launched');
      } else {
        debugPrint('❌ Cannot launch phone dialer');
        _showErrorSnackBar('Unable to open phone app');
      }
    } catch (e) {
      debugPrint('❌ Error launching phone dialer: $e');
      _showErrorSnackBar('Error making phone call');
    }
  }

  /// Navigate to lead details screen
  /// Fetches lead from Firestore first since route requires LeadModel
  static Future<void> navigateToLeadDetails({
    required String leadId,
    required String companyId,
  }) async {
    if (leadId.isEmpty) {
      debugPrint('❌ No lead ID provided');
      return;
    }

    if (companyId.isEmpty) {
      debugPrint('❌ No company ID provided');
      _showErrorSnackBar('Unable to open lead - missing company info');
      return;
    }

    // Wait for navigator to be ready (app might be launching from notification)
    BuildContext? context;
    for (int i = 0; i < 10; i++) {
      context = navigatorKey.currentContext;
      if (context != null) break;
      await Future.delayed(const Duration(milliseconds: 200));
      debugPrint('⏳ Waiting for navigator context... attempt ${i + 1}');
    }

    if (context == null) {
      debugPrint('❌ Navigator context not available after waiting');
      return;
    }

    try {
      debugPrint('🔍 Fetching lead: $leadId from company: $companyId');

      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder:
            (ctx) => const Center(
              child: CircularProgressIndicator(color: Color(0xFFFF6D00)),
            ),
      );

      // Fetch lead from Firestore
      final doc =
          await FirebaseFirestore.instance
              .collection('companies')
              .doc(companyId)
              .collection('leads')
              .doc(leadId)
              .get();

      // Close loading indicator
      if (navigatorKey.currentContext != null) {
        Navigator.of(navigatorKey.currentContext!).pop();
      }

      if (!doc.exists) {
        debugPrint('❌ Lead not found in Firestore');
        _showErrorSnackBar('Lead not found or deleted');
        return;
      }

      final lead = LeadModel.fromMap(doc.data()!, doc.id);
      debugPrint('✅ Lead fetched: ${lead.name}');

      // Navigate to lead details
      navigatorKey.currentState?.pushNamed(
        '/lead-detail',
        arguments: {'lead': lead},
      );

      debugPrint('✅ Navigated to lead details');
    } catch (e) {
      debugPrint('❌ Error navigating to lead details: $e');
      // Close loading indicator if still showing
      try {
        if (navigatorKey.currentContext != null) {
          Navigator.of(navigatorKey.currentContext!).pop();
        }
      } catch (_) {}
      _showErrorSnackBar('Error opening lead details');
    }
  }

  /// Show error snackbar
  static void _showErrorSnackBar(String message) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  /// Show success snackbar
  static void showSuccessSnackBar(String message) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Text(message),
            ],
          ),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
