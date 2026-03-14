import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class DashboardView extends StatelessWidget {
  final String role;
  final bool isClientView;

  const DashboardView({Key? key, required this.role, required this.isClientView}) : super(key: key);

  Color _getHealthColor(String status) {
    if (status == 'Green') return Colors.greenAccent;
    if (status == 'Yellow') return Colors.orangeAccent;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Dashboard', 
                    style: GoogleFonts.outfit(
                      fontSize: MediaQuery.of(context).size.width < 640 ? 20 : 28, 
                      fontWeight: FontWeight.bold
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('projects').where('isSubProject', isEqualTo: false).snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Card(child: Padding(padding: EdgeInsets.all(24.0), child: Text('Loading Projects...')));
                      final projects = snapshot.data!.docs;
                      
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('${projects.length}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.indigoAccent)),
                                Text('Active Projects', style: TextStyle(color: Colors.grey.shade400, fontSize: 12), textAlign: TextAlign.center),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('issues').where('status', isEqualTo: 'Open').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Card(child: Padding(padding: EdgeInsets.all(24.0), child: Text('Loading Issues...')));
                      final issues = snapshot.data!.docs;
                      int highPriority = issues.where((doc) => (doc.data() as Map)['priority'] == 'High').length;

                      return ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.redAccent.withOpacity(0.25), width: 1.5),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('$highPriority', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                                Text('High Priority Issues', style: TextStyle(color: Colors.grey.shade400, fontSize: 12), textAlign: TextAlign.center),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('tasks').where('status', isNotEqualTo: 'Complete').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Card(child: Padding(padding: EdgeInsets.all(24.0), child: Text('Loading Tasks...')));
                      final count = snapshot.data!.docs.length;

                      return ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.tealAccent.withOpacity(0.2), width: 1.5),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('$count', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.tealAccent)),
                                Text('Incomplete Tasks', style: TextStyle(color: Colors.grey.shade400, fontSize: 12), textAlign: TextAlign.center),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          Text('Project Health Summary', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('projects').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              final screenWidth = MediaQuery.of(context).size.width;
              final isMobile = screenWidth < 640;
              final gridCols = isMobile ? 3 : 6;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: gridCols,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: isMobile ? 0.6 : 0.85,
                ),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                  final pct = (data['percentComplete'] ?? 0).toDouble() / 100;
                  final healthColor = _getHealthColor(data['overallStatus'] ?? 'Green');
                  
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(isMobile ? 8.0 : 16.0),
                          child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: isMobile ? 50 : 70,
                            height: isMobile ? 50 : 70,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: isMobile ? 50 : 70,
                                  height: isMobile ? 50 : 70,
                                  child: CircularProgressIndicator(
                                    value: pct,
                                    color: Colors.tealAccent,
                                    backgroundColor: Colors.white12,
                                    strokeWidth: isMobile ? 5 : 8,
                                  ),
                                ),
                                Text('${(pct * 100).toInt()}%', style: TextStyle(fontWeight: FontWeight.bold, fontSize: isMobile ? 12 : 16, color: Colors.white)),
                              ],
                            ),
                          ),
                          SizedBox(height: isMobile ? 8 : 16),
                          Text(
                            data['name'] ?? 'Untitled', 
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: isMobile ? 12 : 16), 
                            maxLines: isMobile ? 2 : 1, 
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: isMobile ? 4 : 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: healthColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.monitor_heart, color: healthColor, size: isMobile ? 10 : 14),
                                const SizedBox(width: 2),
                                Flexible(
                                  child: Text(
                                    data['overallStatus'] ?? 'Healthy', 
                                    style: TextStyle(color: healthColor, fontSize: isMobile ? 9 : 12, fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
                  );
                },
              );
            },
          )
        ],
      ),
    ),
  );
  }
}
