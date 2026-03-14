import { onCall } from 'firebase-functions/v2/https';
import { VertexAI } from '@google-cloud/vertexai';
import * as admin from 'firebase-admin';

export const generateWeeklyReport = onCall({ timeoutSeconds: 120 }, async (request) => {
    if (!request.auth) {
        throw new Error('User must be authenticated to generate reports.');
    }

    const projectId = request.data.projectId;
    if (!projectId) {
        throw new Error('projectId is missing.');
    }

    const db = admin.firestore();

    // 1. Fetch Project Data
    const projSnap = await db.collection('projects').doc(projectId).get();
    if (!projSnap.exists) throw new Error('Project not found');
    const projData = projSnap.data()!;

    // 2. Fetch Tasks (In Progress or Completed recently)
    const tasksSnap = await db.collection('tasks')
        .where('projectId', '==', projectId)
        .get();
    const tasks = tasksSnap.docs.map(t => t.data());

    // 3. Fetch Issues (Open or recently closed)
    const issuesSnap = await db.collection('issues')
        .where('projectId', '==', projectId)
        .where('status', 'in', ['Open', 'In Progress'])
        .get();
    const issues = issuesSnap.docs.map(i => i.data());

    const gcpProjectId = process.env.GCLOUD_PROJECT || 'pyrr-232c2';
    const location = 'us-central1';
    const vertexai = new VertexAI({ project: gcpProjectId, location: location });
    const generativeModel = vertexai.preview.getGenerativeModel({ model: 'gemini-2.5-flash' });

    const prompt = `
You are the AI Co-pilot for "Abiss Associates", a consulting firm. You need to write a weekly status report for the Project Manager.

Project: ${projData.name}
Scope: ${projData.scopeStatement || 'N/A'}
Overall Status ID: ${projData.overallStatus || 'Unknown'}

Recent Tasks:
${JSON.stringify(tasks, null, 2)}

Active Issues / Roadblocks:
${JSON.stringify(issues, null, 2)}

Calculate and return ONLY valid JSON matching this exact structure:
{
  "keyTakeaways": ["string (max 3 bullet points)"],
  "riskAssessment": "Low" | "Medium" | "High",
  "aiRiskStatement": "One sentence explaining the risk level based on the tasks and issues provided.",
  "componentHealth": {
    "Scope": "Green" | "Yellow" | "Red",
    "Schedule": "Green" | "Yellow" | "Red",
    "Quality": "Green" | "Yellow" | "Red"
  }
}
`;

    try {
        const resp = await generativeModel.generateContent({
            contents: [{ role: 'user', parts: [{ text: prompt }] }],
            generationConfig: { responseMimeType: 'application/json' }
        });

        const responseText = resp.response.candidates?.[0]?.content?.parts?.[0]?.text || '{}';
        const aiData = JSON.parse(responseText);

        // Save report to firestore automatically
        const reportRef = await db.collection('reports').add({
            projectId: projectId,
            dateGenerated: admin.firestore.FieldValue.serverTimestamp(),
            generatedBy: request.auth.uid,
            aiTakeaways: aiData.keyTakeaways,
            aiRiskAssessment: aiData.riskAssessment,
            aiRiskStatement: aiData.aiRiskStatement,
            componentHealth: aiData.componentHealth
        });

        return {
            message: 'Report generated successfully!',
            reportId: reportRef.id,
            data: aiData
        };

    } catch (error) {
        console.error("AI Generation Error", error);
        throw new Error("Failed to generate weekly status report.");
    }
});
