import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Company ID (you can make this dynamic if needed)
  // For now using getter to fetch from current user if possible, or static string as fallback
  // Ideally this should be passed in or fetched from a provider

  /// Delete a staff member
  ///
  /// This calls the Cloud Function which has admin privileges
  Future<Map<String, dynamic>> deleteStaff({
    required String userId,
    required String companyId,
  }) async {
    try {
      // CRITICAL: Ensure user is authenticated
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        print('❌ No authenticated user found!');
        return {
          'success': false,
          'message': 'You must be logged in to perform this action.',
        };
      }

      // Force token refresh to ensure valid auth context
      try {
        await currentUser.getIdToken(true);
        print('✅ Auth token refreshed for user: ${currentUser.uid}');
      } catch (e) {
        print('⚠️ Token refresh failed: $e');
      }

      print('🔄 Calling Cloud Function deleteStaff for user $userId');
      print('👤 Current user: ${currentUser.email} (${currentUser.uid})');

      // Call the Cloud Function
      final HttpsCallable callable = _functions.httpsCallable('deleteStaff');

      final result = await callable.call({
        'userId': userId,
        'companyId': companyId,
      });

      print('✅ Cloud Function response: ${result.data}');

      return {
        'success': true,
        'message': result.data['message'] ?? 'User deleted successfully',
        'data': result.data,
      };
    } on FirebaseFunctionsException catch (e) {
      print('❌ Firebase Functions Error: ${e.code} - ${e.message}');
      print('Details: ${e.details}');

      return {
        'success': false,
        'message': _getErrorMessage(e.code, e.message),
        'error': e.message,
      };
    } catch (e) {
      print('❌ Error deleting user: $e');
      return {
        'success': false,
        'message': 'Failed to delete user. Please try again.',
        'error': e.toString(),
      };
    }
  }

  /// Reset staff password
  ///
  /// Admin can directly reset password without email link
  Future<Map<String, dynamic>> resetStaffPassword({
    required String userId,
    required String newPassword,
    required String companyId,
  }) async {
    try {
      // CRITICAL: Ensure user is authenticated
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        print('❌ No authenticated user found!');
        return {
          'success': false,
          'message': 'You must be logged in to perform this action.',
        };
      }

      // Force token refresh to ensure valid auth context
      try {
        await currentUser.getIdToken(true);
        print('✅ Auth token refreshed for user: ${currentUser.uid}');
      } catch (e) {
        print('⚠️ Token refresh failed: $e');
      }

      print('🔄 Calling Cloud Function resetUserPassword for user $userId');
      print('👤 Current user: ${currentUser.email} (${currentUser.uid})');

      // Validate password on client side first
      if (newPassword.length < 8) {
        return {
          'success': false,
          'message': 'Password must be at least 8 characters long',
        };
      }

      // Call the Cloud Function
      final HttpsCallable callable = _functions.httpsCallable(
        'resetUserPassword',
      );

      final result = await callable.call({
        'userId': userId,
        'newPassword': newPassword,
        'companyId': companyId,
      });

      print('✅ Password reset successful');

      return {
        'success': true,
        'message': result.data['message'] ?? 'Password reset successfully',
        'data': result.data,
      };
    } on FirebaseFunctionsException catch (e) {
      print('❌ Firebase Functions Error: ${e.code} - ${e.message}');

      return {
        'success': false,
        'message': _getErrorMessage(e.code, e.message),
        'error': e.message,
      };
    } catch (e) {
      print('❌ Error resetting password: $e');
      return {
        'success': false,
        'message': 'Failed to reset password. Please try again.',
        'error': e.toString(),
      };
    }
  }

  /// Helper method to get user-friendly error messages
  String _getErrorMessage(String code, String? message) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to perform this action. Please contact your administrator.';
      case 'unauthenticated':
        return 'You must be logged in to perform this action.';
      case 'not-found':
        return 'User not found.';
      case 'invalid-argument':
        return message ?? 'Invalid input provided.';
      case 'internal':
        return 'An internal error occurred. Please try again later.';
      default:
        return message ?? 'An error occurred. Please try again.';
    }
  }
}
