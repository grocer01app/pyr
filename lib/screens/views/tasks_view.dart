import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../services/audit_service.dart';
import '../../services/project_service.dart';
import '../dialogs/add_issue_dialog.dart';
import '../dialogs/add_task_dialog.dart';

class TasksView extends StatelessWidget {
  final String role;
  final bool isClientView;

  const TasksView({Key? key, required this.role, required this.isClientView}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
              Text(
                'Unified Action & Task Tracker', 
                style: GoogleFonts.outfit(
                  fontSize: MediaQuery.of(context).size.width < 640 ? 20 : 28, 
                  fontWeight: FontWeight.bold
                ),
              ),
              if (role != 'Guest')
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        showDialog(context: context, builder: (_) => const AddIssueDialog());
                      },
                      icon: const Icon(Icons.warning_amber_rounded, color: Colors.white),
                      label: const Text('Raise Issue', style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        // For the general TasksView, we don't have a pre-filled projectId.
                        // However, AddTaskDialog requires it. I'll need a way for user to select Project.
                        // I'll check how Projects are handled in AddTaskDialog.
                        showDialog(context: context, builder: (_) => const _GlobalAddTaskDialog());
                      },
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text('Add Task', style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.indigoAccent),
                    ),
                  ],
                )
            ],
          ),
        ),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('tasks').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                if (snapshot.data!.docs.isEmpty) return const Center(child: Text('No active tasks.'));

                final isMobile = MediaQuery.of(context).size.width < 640;

                if (isMobile) {
                  return ListView.builder(
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      final doc = snapshot.data!.docs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      String priority = data['priority'] ?? data['severity'] ?? 'Medium';
                      Color pColor = priority == 'High' ? Colors.redAccent : priority == 'Medium' ? Colors.orangeAccent : Colors.green;

                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: pColor.withOpacity(0.25), width: 1.5),
                            ),
                            child: IntrinsicHeight(
                              child: Row(
                            children: [
                              Container(
                                width: 8,
                                decoration: BoxDecoration(
                                  color: pColor,
                                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                                ),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(data['name'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(child: Text('To: ${data['assignedTo'] ?? data['responsibleParty'] ?? 'Unassigned'}', style: TextStyle(color: Colors.grey.shade400, fontSize: 12), overflow: TextOverflow.ellipsis)),
                                          Text('Due: ${data['dueDate'] != null ? DateFormat('MMM d, yy').format(DateTime.parse(data['dueDate'])) : '-'}', style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(4)),
                                            child: Text(data['status'] ?? 'Not Started', style: const TextStyle(fontSize: 10)),
                                          ),
                                          if (role != 'Guest')
                                            Row(
                                              children: [
                                                InkWell(
                                                  onTap: () => _showChangeStatusDialog(context, doc.id, data['status'] ?? 'Not Started', data['projectId'] ?? ''),
                                                  child: const Icon(Icons.change_circle_outlined, color: Colors.green, size: 20),
                                                ),
                                                const SizedBox(width: 12),
                                                InkWell(
                                                  onTap: () => _showChangePriorityDialog(context, doc.id, priority),
                                                  child: const Icon(Icons.flag_outlined, color: Colors.orange, size: 20),
                                                ),
                                                const SizedBox(width: 12),
                                                InkWell(
                                                  onTap: () async {
                                                    final confirmed = await showDialog<bool>(
                                                      context: context,
                                                      builder: (ctx) => AlertDialog(
                                                        backgroundColor: const Color(0xFF1E1E2E),
                                                        title: const Text('Delete Task', style: TextStyle(color: Colors.white)),
                                                        content: const Text('Are you sure you want to delete this task?', style: TextStyle(color: Colors.white)),
                                                        actions: [
                                                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                                        ],
                                                      ),
                                                    );
                                                    if (confirmed == true) {
                                                      await FirebaseFirestore.instance.collection('tasks').doc(doc.id).delete();
                                                      await AuditService.log(collection: 'tasks', docId: doc.id, action: AuditAction.delete, details: {'name': data['name'] ?? ''});
                                                    }
                                                  },
                                                  child: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                         ),
                        ),
                       ),
                      );
                    },
                  );
                }

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('TASK')),
                      DataColumn(label: Text('STATUS')),
                      DataColumn(label: Text('PRIORITY')),
                      DataColumn(label: Text('DUE DATE')),
                      DataColumn(label: Text('ASSIGNED TO')),
                      DataColumn(label: Text('DELIVERABLE')),
                      DataColumn(label: Text('ACTIONS')),
                    ],
                    rows: snapshot.data!.docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return DataRow(cells: [
                        DataCell(Text(data['name'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Chip(label: Text(data['status'] ?? 'Not Started', style: const TextStyle(fontSize: 10)))),
                        DataCell(Text(data['priority'] ?? data['severity'] ?? 'Medium')),
                        DataCell(Text(data['dueDate'] != null ? DateFormat('MMM d, yyyy').format(DateTime.parse(data['dueDate'])) : '-')),
                        DataCell(Text(data['assignedTo'] ?? data['responsibleParty'] ?? 'Unassigned')),
                        DataCell(Text(data['deliverable'] ?? '-')),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (role != 'Guest') ...[
                                TextButton(
                                  child: Text(data['status'] ?? 'Not Started', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                  onPressed: () => _showChangeStatusDialog(context, doc.id, data['status'] ?? 'Not Started', data['projectId'] ?? ''),
                                ),
                                TextButton(
                                  child: Text(data['priority'] ?? data['severity'] ?? 'Medium', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                                  onPressed: () => _showChangePriorityDialog(context, doc.id, data['priority'] ?? data['severity'] ?? 'Medium'),
                                ),
                                TextButton(
                                  child: const Text('Delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                                  onPressed: () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        backgroundColor: const Color(0xFF1E1E2E),
                                        title: const Text('Delete Task', style: TextStyle(color: Colors.white)),
                                        content: const Text('Are you sure you want to delete this task?', style: TextStyle(color: Colors.white)),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                        ],
                                      ),
                                    );

                                    if (confirmed == true) {
                                      await FirebaseFirestore.instance.collection('tasks').doc(doc.id).delete();
                                      await AuditService.log(
                                        collection: 'tasks',
                                        docId: doc.id,
                                        action: AuditAction.delete,
                                        details: {'name': data['name'] ?? ''},
                                      );
                                      if (data['projectId'] != null) {
                                        await ProjectService.refreshProjectProgress(data['projectId']);
                                      }
                                    }
                                  },
                                ),
                              ]
                            ],
                          ),
                        ),
                      ]);
                    }).toList(),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  void _showChangeStatusDialog(BuildContext context, String taskId, String currentStatus, String projectId) {
    showDialog(
      context: context,
      builder: (context) {
        String selected = currentStatus;
        final options = ['Not Started', 'In Progress', 'Complete', 'On Hold', 'Overdue'];
        if (!options.contains(selected)) selected = 'Not Started';
        
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E1E2E),
              title: const Text('Change Status', style: TextStyle(color: Colors.white)),
              content: DropdownButton<String>(
                value: selected,
                dropdownColor: const Color(0xFF1E1E2E),
                items: options.map((s) {
                  return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(color: Colors.white)));
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => selected = val);
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    int percentComplete = selected == 'Complete' ? 100 : 0;
                    if (selected == 'In Progress') percentComplete = 50;

                    await FirebaseFirestore.instance.collection('tasks').doc(taskId).update({
                      'status': selected,
                      'percentComplete': percentComplete,
                      if (selected == 'Complete') 'completionDate': FieldValue.serverTimestamp()
                    });
                    await AuditService.log(
                      collection: 'tasks',
                      docId: taskId,
                      action: AuditAction.update,
                      details: {'status': selected},
                    );
                    if (projectId.isNotEmpty) {
                      await ProjectService.refreshProjectProgress(projectId);
                    }
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showChangePriorityDialog(BuildContext context, String taskId, String currentPriority) {
    showDialog(
      context: context,
      builder: (context) {
        String selected = currentPriority;
        if (!['High', 'Medium', 'Low'].contains(selected)) selected = 'Medium';
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E1E2E),
              title: const Text('Change Priority', style: TextStyle(color: Colors.white)),
              content: DropdownButton<String>(
                value: selected,
                dropdownColor: const Color(0xFF1E1E2E),
                items: ['High', 'Medium', 'Low'].map((s) {
                  return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(color: Colors.white)));
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => selected = val);
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await FirebaseFirestore.instance.collection('tasks').doc(taskId).update({'priority': selected});
                    await AuditService.log(
                      collection: 'tasks',
                      docId: taskId,
                      action: AuditAction.update,
                      details: {'priority': selected},
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// Internal widget to handle Add Task when no Project is active
class _GlobalAddTaskDialog extends StatefulWidget {
  const _GlobalAddTaskDialog({Key? key}) : super(key: key);
  @override
  State<_GlobalAddTaskDialog> createState() => _GlobalAddTaskDialogState();
}

class _GlobalAddTaskDialogState extends State<_GlobalAddTaskDialog> {
  String? _selectedProjectId;

  @override
  Widget build(BuildContext context) {
    if (_selectedProjectId == null) {
      return AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        title: const Text('Select Project for Task'),
        content: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('projects').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final projects = snapshot.data!.docs;
            return DropdownButtonFormField<String>(
              dropdownColor: const Color(0xFF1E1E2E),
              decoration: const InputDecoration(labelText: 'Project'),
              items: projects.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return DropdownMenuItem(value: doc.id, child: Text(data['name'] ?? 'Untitled', style: const TextStyle(color: Colors.white)));
              }).toList(),
              onChanged: (val) => setState(() => _selectedProjectId = val),
            );
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ],
      );
    }

    return AddTaskDialog(projectId: _selectedProjectId!);
  }
}
