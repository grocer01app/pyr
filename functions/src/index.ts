import * as admin from 'firebase-admin';

admin.initializeApp();

export * from './auth/customClaims';
export * from './projects/rollUpProgress';
export * from './ai/generateWeeklyReport';
