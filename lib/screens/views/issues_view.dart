import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import '../dialogs/add_issue_dialog.dart';
import '../../services/audit_service.dart';

class IssuesView extends StatefulWidget {
  final String role;
  final bool isClientView;

  const IssuesView({Key? key, required this.role, required this.isClientView}) : super(key: key);

  @override
  State<IssuesView> createState() => _IssuesViewState();
}

class _IssuesViewState extends State<IssuesView> {

  Color _getPriorityColor(String priority) {
    if (priority == 'High') return Colors.redAccent;
    if (priority == 'Medium') return Colors.orangeAccent;
    return Colors.greenAccent;
  }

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
                  'Issue & Risk Log',
                  style: GoogleFonts.outfit(
                    fontSize: MediaQuery.of(context).size.width < 640 ? 20 : 28,
                    fontWeight: FontWeight.bold
                  ),
                ),
                if (widget.role != 'Guest')
                  ElevatedButton.icon(
                    onPressed: () {
                      showDialog(context: context, builder: (_) => const AddIssueDialog());
                    },
                    icon: const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
                    label: const Text('Log Issue', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  )
              ],
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('issues').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                if (snapshot.data!.docs.isEmpty) return const Center(child: Text('No active issues.', style: TextStyle(color: Colors.grey)));

                return ListView(
                  children: snapshot.data!.docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;

                    if (widget.isClientView && data['category'] == 'Financial Roadblock') {
                      return const SizedBox.shrink();
                    }

                    final priorityColor = _getPriorityColor(data['priority'] ?? 'Low');
                    final isClosed = data['status'] == 'Closed';

                    return ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: priorityColor.withOpacity(0.3), width: 1.5),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: priorityColor.withOpacity(0.15),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.bug_report, color: priorityColor, size: 20),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 4.0),
                                        child: RichText(
                                          text: TextSpan(
                                            children: [
                                              if (data['issueNo'] != null)
                                                TextSpan(text: '[${data['issueNo']}] ', style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold, fontSize: 16)),
                                              TextSpan(
                                                text: data['description'] ?? 'Untitled Issue',
                                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isClosed ? Colors.grey.shade400 : Colors.white, decoration: isClosed ? TextDecoration.lineThrough : null, height: 1.4),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Wrap(
                                  spacing: 16,
                                  runSpacing: 12,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                      decoration: BoxDecoration(
                                        border: Border.all(color: priorityColor),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(data['priority'] ?? 'Low', style: TextStyle(color: priorityColor, fontWeight: FontWeight.bold, fontSize: 12)),
                                    ),
                                    _buildMetaText('Project', data['projectName']),
                                    _buildMetaText('Assignee', data['assignee']),
                                    _buildMetaText('Category', data['category']),
                                    _buildMetaText('Status', data['status']),
                                    _buildMetaText('Manager', data['projectManager']),
                                    _buildMetaText('Raised By', data['raisedBy']),
                                  ],
                                ),
                                if (data['comments'] != null && data['comments'].toString().isNotEmpty) ...[
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: Divider(height: 1, color: Colors.white10),
                                  ),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.comment_outlined, size: 16, color: Colors.grey.shade500),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Comments: ${data['comments']}',
                                          style: TextStyle(color: Colors.grey.shade400, fontStyle: FontStyle.italic, fontSize: 13, height: 1.4),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (widget.role != 'Guest') ...[
                                  const SizedBox(height: 24),
                                  Wrap(
                                    alignment: WrapAlignment.start,
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: [
                                      TextButton(
                                        onPressed: () => _showChangeStatusDialog(doc.id, data['status'] ?? 'Open'),
                                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                        child: Text(data['status'] ?? 'Open', style: TextStyle(color: isClosed ? Colors.grey : Colors.green, fontWeight: FontWeight.bold)),
                                      ),
                                      TextButton(
                                        onPressed: () => _showChangePriorityDialog(doc.id, data['priority'] ?? 'Low'),
                                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                        child: Text(data['priority'] ?? 'Low', style: TextStyle(color: priorityColor, fontWeight: FontWeight.bold)),
                                      ),
                                      TextButton(
                                        onPressed: () => _showAddCommentDialog(doc.id, data['comments'] ?? ''),
                                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                        child: const Text('Edit Comments', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                                      ),
                                      TextButton(
                                        onPressed: () => _deleteIssue(doc.id),
                                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                        child: const Text('Delete', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ),
                                ],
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

  Widget _buildMetaText(String label, dynamic value) {
    if (value == null || value.toString().isEmpty) return const SizedBox.shrink();
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(text: '$label: ', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
          TextSpan(text: value.toString(), style: TextStyle(color: Colors.grey.shade300, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Future<void> _updateIssueStatus(String id, String newStatus) async {
    await FirebaseFirestore.instance.collection('issues').doc(id).update({'status': newStatus});
    await AuditService.log(collection: 'issues', docId: id, action: AuditAction.update, details: {'status': newStatus});
  }

  void _showChangeStatusDialog(String issueId, String currentStatus) {
    showDialog(
      context: context,
      builder: (context) {
        String selected = currentStatus;
        if (!['Open', 'Closed', 'Resolved', 'In Progress'].contains(selected)) selected = 'Open';

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0B101E),
              title: const Text('Change Issue Status', style: TextStyle(color: Colors.white)),
              content: DropdownButton<String>(
                value: selected,
                dropdownColor: const Color(0xFF0B101E),
                items: ['Open', 'Closed', 'Resolved', 'In Progress'].map((s) {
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
                    await _updateIssueStatus(issueId, selected);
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

  Future<void> _deleteIssue(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0B101E),
        title: const Text('Delete Issue', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this issue?', style: TextStyle(color: Colors.white)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance.collection('issues').doc(id).delete();
      await AuditService.log(collection: 'issues', docId: id, action: AuditAction.delete, details: {'message': 'Issue deleted'});
    }
  }

  void _showChangePriorityDialog(String issueId, String currentPriority) {
    showDialog(
      context: context,
      builder: (context) {
        String selected = currentPriority;
        if (!['Urgent', 'High', 'Medium', 'Low'].contains(selected)) selected = 'Medium';

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0B101E),
              title: const Text('Change Priority', style: TextStyle(color: Colors.white)),
              content: DropdownButton<String>(
                value: selected,
                dropdownColor: const Color(0xFF0B101E),
                items: ['Urgent', 'High', 'Medium', 'Low'].map((s) {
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
                    await FirebaseFirestore.instance.collection('issues').doc(issueId).update({'priority': selected});
                    await AuditService.log(collection: 'issues', docId: issueId, action: AuditAction.update, details: {'priority': selected});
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

  void _showAddCommentDialog(String issueId, String currentComments) {
    final controller = TextEditingController(text: currentComments);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0B101E),
          title: const Text('Edit Comments', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.black.withOpacity(0.3),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              hintText: 'Add comments or updates here...',
              hintStyle: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                await FirebaseFirestore.instance.collection('issues').doc(issueId).update({'comments': controller.text.trim()});
                await AuditService.log(collection: 'issues', docId: issueId, action: AuditAction.update, details: {'comments_updated': true});
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}
