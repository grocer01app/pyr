import { onCall, HttpsError } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';

export const setCustomClaims = onCall(async (request) => {
    // Only a Super Admin can set claims for others, unless it's initial setup.
    if (!request.auth) {
        throw new HttpsError('unauthenticated', 'User must be logged in.');
    }

    const { targetUid, role } = request.data;
    const validRoles = ['Super Admin', 'Project Manager', 'Team Member', 'Client'];

    if (!validRoles.includes(role)) {
        throw new HttpsError('invalid-argument', 'Invalid role provided.');
    }

    const callerUid = request.auth.uid;
    const callerClaims = request.auth.token;

    // Security Check: Caller must be Super Admin to change others.
    if (callerUid !== targetUid && callerClaims.role !== 'Super Admin') {
        throw new HttpsError('permission-denied', 'Only Admins can change other users roles.');
    }

    try {
        await admin.auth().setCustomUserClaims(targetUid, { role: role });
        // Update the user document as well for easy querying later
        await admin.firestore().collection('users').doc(targetUid).set({
            role: role
        }, { merge: true });

        return { message: 'Success! Role updated to: ' + role };
    } catch (error) {
        console.error('Error setting custom claims:', error);
        throw new HttpsError('internal', 'Internal error occurred while setting custom claims.');
    }
});
