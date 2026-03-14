import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectService {
  static Future<void> refreshProjectProgress(String projectId) async {
    try {
      final tasksSnapshot = await FirebaseFirestore.instance
          .collection('tasks')
          .where('projectId', isEqualTo: projectId)
          .get();

      if (tasksSnapshot.docs.isEmpty) {
        await FirebaseFirestore.instance
            .collection('projects')
            .doc(projectId)
            .update({'percentComplete': 0});
        return;
      }

      double totalProgress = 0;
      for (var doc in tasksSnapshot.docs) {
        final data = doc.data();
        final status = data['status'] ?? 'Not Started';
        
        // Progress weight logic: Complete=100, In Progress=50, Others=0
        if (status == 'Complete') {
          totalProgress += 100;
        } else if (status == 'In Progress') {
          totalProgress += 50;
        }
      }

      int averageProgress = (totalProgress / tasksSnapshot.docs.length).round();

      await FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .update({'percentComplete': averageProgress});
          
    } catch (e) {
      print('Error refreshing project progress: $e');
    }
  }
}
