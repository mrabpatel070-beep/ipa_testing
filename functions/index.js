const functions = require('firebase-functions');
const { onCall } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

// Initialize Firebase Admin SDK
admin.initializeApp();

// Get Firestore reference
const db = admin.firestore();

/**
 * Cloud Function: Delete Staff/User
 * 
 * This function uses Firebase Admin SDK which bypasses security rules
 * Only callable by authenticated users with admin role
 */
exports.deleteStaff = onCall({region: 'us-central1'}, async (request) => {
  const {data, auth} = request;
  console.log('🔄 deleteStaff function called');
  console.log('📝 Data received:', data);
  console.log('👤 Caller UID:', auth?.uid);

  // STEP 1: Verify the caller is authenticated
  if (!auth) {
    console.error('❌ User not authenticated');
    throw new functions.https.HttpsError(
      'unauthenticated',
      'You must be logged in to perform this action.'
    );
  }

  const callerUid = auth.uid;
  const { userId, companyId } = data;

  // Validate input
  if (!userId) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'User ID is required.'
    );
  }

  const company = companyId || 'woodwin'; // Default to woodwin or get from data

  try {
    // STEP 2: Verify the caller is an admin
    const callerDoc = await db
      .collection('companies')
      .doc(company)
      .collection('users')
      .doc(callerUid)
      .get();

    if (!callerDoc.exists) {
      console.error('❌ Caller document not found');
      throw new functions.https.HttpsError(
        'not-found',
        'Admin user not found.'
      );
    }

    const callerData = callerDoc.data();
    console.log('👤 Caller role:', callerData.role);

    if (callerData.role !== 'admin') {
      console.error('❌ Caller is not an admin');
      throw new functions.https.HttpsError(
        'permission-denied',
        'Only admins can delete users.'
      );
    }

    // STEP 3: Get the user to be deleted
    const userRef = db
      .collection('companies')
      .doc(company)
      .collection('users')
      .doc(userId);

    const userDoc = await userRef.get();

    if (!userDoc.exists) {
      console.error('❌ User to delete not found');
      throw new functions.https.HttpsError(
        'not-found',
        'User not found.'
      );
    }

    const userData = userDoc.data();
    console.log('🗑️ Deleting user:', userData.email);

    // STEP 4: Don't allow deleting other admins (optional safety check)
    if (userData.role === 'admin') {
      console.error('❌ Cannot delete admin users');
      throw new functions.https.HttpsError(
        'permission-denied',
        'Cannot delete admin users.'
      );
    }

    // STEP 5: Start batch delete (delete all associated data)
    const batch = db.batch();

    // Delete user document
    batch.delete(userRef);

    // STEP 6: Delete user's leads
    const leadsSnapshot = await db
      .collection('companies')
      .doc(company)
      .collection('leads')
      .where('userId', '==', userId)
      .get();

    console.log(`📊 Found ${leadsSnapshot.size} leads to delete`);
    leadsSnapshot.forEach(doc => {
      batch.delete(doc.ref);
    });

    // STEP 7: Delete user's activities (if you have this collection)
    const activitiesSnapshot = await db
      .collection('companies')
      .doc(company)
      .collection('activities')
      .where('userId', '==', userId)
      .get();

    console.log(`📊 Found ${activitiesSnapshot.size} activities to delete`);
    activitiesSnapshot.forEach(doc => {
      batch.delete(doc.ref);
    });

    // STEP 8: Commit the batch delete
    await batch.commit();
    console.log('✅ Batch delete completed');

    // STEP 9: Delete from Firebase Authentication
    try {
      await admin.auth().deleteUser(userId);
      console.log('✅ User deleted from Firebase Auth');
    } catch (authError) {
      console.error('⚠️ Error deleting from Auth (user may not exist there):', authError);
      // Continue anyway - Firestore deletion succeeded
    }

    // STEP 10: Log the deletion (create audit trail)
    await db
      .collection('companies')
      .doc(company)
      .collection('audit_logs')
      .add({
        action: 'user_delete',
        adminId: callerUid,
        adminEmail: auth.token.email || 'unknown',
        targetUserId: userId,
        targetUserEmail: userData.email,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        details: `User ${userData.name || userData.email} deleted by admin`
      });

    console.log('✅ User deletion completed successfully');

    return {
      success: true,
      message: `User ${userData.name || userData.email} has been deleted successfully.`,
      deletedUserId: userId
    };

  } catch (error) {
    console.error('❌ Error in deleteStaff function:', error);

    // Re-throw HttpsErrors as-is
    if (error instanceof HttpsError) {
      throw error;
    }

    // Wrap other errors
    throw new functions.https.HttpsError(
      'internal',
      'An error occurred while deleting the user.',
      error.message
    );
  }
});

/**
 * Cloud Function: Reset User Password
 * 
 * Allows admin to directly reset a user's password without email
 */
exports.resetUserPassword = onCall({region: 'us-central1'}, async (request) => {
  const {data, auth} = request;
  console.log('🔄 resetUserPassword function called');
  console.log('📝 Data received:', data);

  // STEP 1: Verify authentication
  if (!auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'You must be logged in to perform this action.'
    );
  }

  const callerUid = auth.uid;
  const { userId, newPassword, companyId } = data;

  // Validate input
  if (!userId || !newPassword) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'User ID and new password are required.'
    );
  }

  // Validate password strength
  if (newPassword.length < 8) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Password must be at least 8 characters long.'
    );
  }

  const company = companyId || 'woodwin';

  try {
    // STEP 2: Verify caller is admin
    const callerDoc = await db
      .collection('companies')
      .doc(company)
      .collection('users')
      .doc(callerUid)
      .get();

    if (!callerDoc.exists || callerDoc.data().role !== 'admin') {
      throw new functions.https.HttpsError(
        'permission-denied',
        'Only admins can reset passwords.'
      );
    }

    // STEP 3: Verify target user exists
    const userDoc = await db
      .collection('companies')
      .doc(company)
      .collection('users')
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      throw new functions.https.HttpsError(
        'not-found',
        'User not found.'
      );
    }

    const userData = userDoc.data();

    // STEP 4: Update password in Firebase Authentication
    await admin.auth().updateUser(userId, {
      password: newPassword
    });

    console.log('✅ Password updated in Firebase Auth');

    // STEP 5: Revoke all refresh tokens (logs user out everywhere)
    await admin.auth().revokeRefreshTokens(userId);
    console.log('✅ All user sessions revoked');

    // STEP 6: Update last password change in Firestore
    await db
      .collection('companies')
      .doc(company)
      .collection('users')
      .doc(userId)
      .update({
        passwordLastChanged: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp()
      });

    // STEP 7: Log the password reset
    await db
      .collection('companies')
      .doc(company)
      .collection('audit_logs')
      .add({
        action: 'password_reset',
        adminId: callerUid,
        adminEmail: auth.token.email || 'unknown',
        targetUserId: userId,
        targetUserEmail: userData.email,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        details: `Password reset for ${userData.name || userData.email}`
      });

    console.log('✅ Password reset completed successfully');

    return {
      success: true,
      message: `Password reset successfully for ${userData.name || userData.email}. User will need to log in again.`
    };

  } catch (error) {
    console.error('❌ Error in resetUserPassword:', error);

    if (error instanceof HttpsError) {
      throw error;
    }

    throw new functions.https.HttpsError(
      'internal',
      'An error occurred while resetting the password.',
      error.message
    );
  }
});

/**
 * Cloud Function: Get User Details
 * 
 * Get complete user information including leads
 */
exports.getUserDetails = onCall({region: 'us-central1'}, async (request) => {
  const {data, auth} = request;
  if (!auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Not authenticated');
  }

  const { userId, companyId } = data;
  const company = companyId || 'woodwin';

  try {
    // Get user data
    const userDoc = await db
      .collection('companies')
      .doc(company)
      .collection('users')
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'User not found');
    }

    const userData = userDoc.data();

    // Get user's leads
    const leadsSnapshot = await db
      .collection('companies')
      .doc(company)
      .collection('leads')
      .where('userId', '==', userId)
      .orderBy('createdAt', 'desc')
      .get();

    const leads = leadsSnapshot.docs.map(doc => ({
      id: doc.id,
      ...doc.data()
    }));

    // Count leads by category
    const leadsByCategory = leads.reduce((acc, lead) => {
      const category = lead.category || 'other';
      acc[category] = (acc[category] || 0) + 1;
      return acc;
    }, {});

    return {
      success: true,
      user: {
        id: userId,
        ...userData
      },
      leads: leads,
      leadsCount: {
        total: leads.length,
        byCategory: leadsByCategory
      }
    };

  } catch (error) {
    console.error('Error getting user details:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

