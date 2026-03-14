import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import * as admin from 'firebase-admin';

export const rollUpProgress = onDocumentWritten(
    'tasks/{taskId}',
    async (event) => {
        const snap = event.data;
        if (!snap) return;

        const afterData = snap.after.exists ? snap.after.data() : null;
        const beforeData = snap.before.exists ? snap.before.data() : null;
        const currentData = afterData || beforeData;

        if (!currentData || !currentData.projectId || !currentData.milestoneId) return;

        // Check if percentComplete or taskWeightIndex changed.
        const percentChanged = !beforeData || !afterData || beforeData.percentComplete !== afterData.percentComplete;
        const weightChanged = !beforeData || !afterData || beforeData.taskWeightIndex !== afterData.taskWeightIndex;

        if (!percentChanged && !weightChanged && beforeData && afterData) {
            return; // No relevant change, do nothing.
        }

        const { projectId, milestoneId } = currentData;
        const db = admin.firestore();

        // 1. Roll-up to Milestone
        const tasksSnapshot = await db.collection('tasks').where('milestoneId', '==', milestoneId).get();
        let milestoneTotalWeight = 0;
        let milestoneEarnedValue = 0;

        tasksSnapshot.forEach(doc => {
            const tData = doc.data();
            const weight = tData.taskWeightIndex || 0;
            const pct = (tData.percentComplete || 0) / 100; // Assuming 0-100 scale

            milestoneTotalWeight += weight;
            milestoneEarnedValue += (weight * pct);
        });

        const newMilestonePct = milestoneTotalWeight > 0 ? (milestoneEarnedValue / milestoneTotalWeight) * 100 : 0;
        await db.collection('milestones').doc(milestoneId).set({ percentComplete: newMilestonePct }, { merge: true });

        // 2. Roll-up to Project
        const milestonesSnapshot = await db.collection('milestones').where('projectId', '==', projectId).get();
        let projectTotalWeight = 0;
        let projectEarnedValue = 0;

        milestonesSnapshot.forEach(doc => {
            const mData = doc.data();
            const weight = mData.weight || 1; // Default milestone weight to 1 if not set
            const pct = (mData.percentComplete || 0) / 100;

            projectTotalWeight += weight;
            projectEarnedValue += (weight * pct);
        });

        const newProjectPct = projectTotalWeight > 0 ? (projectEarnedValue / projectTotalWeight) * 100 : 0;
        await db.collection('projects').doc(projectId).set({ percentComplete: newProjectPct }, { merge: true });
    }
);
