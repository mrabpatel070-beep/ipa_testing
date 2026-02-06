const fs = require('fs');

// Read the file
let content = fs.readFileSync('index.js', 'utf-8');

// Convert deleteStaff
content = content.replace(
    /exports\.deleteStaff = functions\.https\.onCall\(async \(data, context\) => \{[\s\S]*?const callerUid = context\.auth\.uid;/,
    `exports.deleteStaff = onCall({region: 'us-central1'}, async (request) => {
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

  const callerUid = auth.uid;`
);

// Convert resetUserPassword
content = content.replace(
    /exports\.resetUserPassword = functions\.https\.onCall\(async \(data, context\) => \{[\s\S]*?const callerUid = context\.auth\.uid;/,
    `exports.resetUserPassword = onCall({region: 'us-central1'}, async (request) => {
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

  const callerUid = auth.uid;`
);

// Convert getUserDetails
content = content.replace(
    /exports\.getUserDetails = functions\.https\.onCall\(async \(data, context\) => \{[\s\S]*?if \(!context\.auth\)/,
    `exports.getUserDetails = onCall({region: 'us-central1'}, async (request) => {
  const {data, auth} = request;
  if (!auth)`
);

// Replace all remaining context.auth with auth
content = content.replace(/context\.auth/g, 'auth');

// Write back
fs.writeFileSync('index.js', content);
console.log('✅ Converted to v2 syntax successfully');
