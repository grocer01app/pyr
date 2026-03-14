import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class ReportsView extends StatelessWidget {
  final String role;
  final bool isClientView;

  const ReportsView({Key? key, required this.role, required this.isClientView}) : super(key: key);

  Color _getHealthColor(String status) {
    if (status == 'Green') return Colors.greenAccent;
    if (status == 'Yellow') return Colors.orangeAccent;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: isMobile ? double.infinity : null,
                child: Text(
                  'Automated AI Status Reports',
                  style: GoogleFonts.outfit(
                    fontSize: isMobile ? 22 : 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (role != 'Guest')
                ElevatedButton.icon(
                  onPressed: () {
                     // Call the Cloud Function generateWeeklyReport here
                  },
                  icon: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                  label: const Text('Generate Report', style: TextStyle(color: Colors.white, fontSize: 13)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigoAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                )
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('reports').orderBy('dateGenerated', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                if (snapshot.data!.docs.isEmpty) return const Center(child: Text('No reports generated yet.'));

                return ListView(
                  children: snapshot.data!.docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final health = data['componentHealth'] as Map<String, dynamic>? ?? {};
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 24),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Report: ${(data['dateGenerated'] as Timestamp?)?.toDate().toString() ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.tealAccent)),
                            const SizedBox(height: 12),
                            Text('AI Risk Statement:', style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.bold)),
                            Text(data['aiRiskStatement'] ?? 'N/A', style: const TextStyle(fontStyle: FontStyle.italic)),
                            const SizedBox(height: 12),
                            Text('Component Health:', style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.bold)),
                            Row(
                              children: [
                                Chip(label: const Text('Scope'), backgroundColor: _getHealthColor(health['Scope'] ?? 'Green').withOpacity(0.3)),
                                const SizedBox(width: 8),
                                Chip(label: const Text('Schedule'), backgroundColor: _getHealthColor(health['Schedule'] ?? 'Green').withOpacity(0.3)),
                                const SizedBox(width: 8),
                                Chip(label: const Text('Quality'), backgroundColor: _getHealthColor(health['Quality'] ?? 'Green').withOpacity(0.3)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                  }).toList(),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}
