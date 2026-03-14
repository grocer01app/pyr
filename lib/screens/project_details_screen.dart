import 'dart:ui';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import '../branding/branding_config.dart';
import '../services/audit_service.dart';
import '../services/project_service.dart';
import 'dialogs/add_issue_dialog.dart';
import 'dialogs/add_task_dialog.dart';

class ProjectDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final String projectId;
  final String role;
  final bool isClientView;

  const ProjectDetailsScreen({
    Key? key,
    required this.projectData,
    required this.projectId,
    required this.role,
    required this.isClientView,
  }) : super(key: key);

  @override
  State<ProjectDetailsScreen> createState() => _ProjectDetailsScreenState();
}

class _ProjectDetailsScreenState extends State<ProjectDetailsScreen> {
  List<Map<String, dynamic>> _parentHierarchy = [];
  bool _loadingParents = false;

  @override
  void initState() {
    super.initState();
    _fetchParents();
  }

  Future<void> _fetchParents() async {
    String? currentParentId = widget.projectData['parentProjectId'];
    if (currentParentId == null || currentParentId.isEmpty) return;

    if (mounted) setState(() => _loadingParents = true);
    List<Map<String, dynamic>> parents = [];
    
    while (currentParentId != null && currentParentId.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance.collection('projects').doc(currentParentId).get();
        if (!doc.exists) break;
        
        final data = doc.data() as Map<String, dynamic>;
        parents.insert(0, {
          'id': doc.id,
          'name': data['name'] ?? 'Untitled',
          'data': data,
        });
        
        currentParentId = data['parentProjectId'];
      } catch (e) {
        debugPrint('Error fetching parent project: $e');
        break;
      }
    }

    if (mounted) {
      setState(() {
        _parentHierarchy = parents;
        _loadingParents = false;
      });
    }
  }

  void _showAddSubProjectDialog() {
    showDialog(
      context: context,
      builder: (context) => AddSubProjectDialog(projectId: widget.projectId),
    );
  }

  void _showEditProjectDialog() {
    showDialog(
      context: context,
      builder: (context) => EditProjectDialog(
        projectId: widget.projectId,
        projectData: widget.projectData,
      ),
    );
  }

  void _showAddTaskDialog() {
    showDialog(
      context: context,
      builder: (context) => AddTaskDialog(projectId: widget.projectId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photoUrl = widget.projectData['photoUrl'] as String?;
    final hasPhoto = photoUrl != null && photoUrl.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF0B101E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1117),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
        ),
        title: Text(widget.projectData['name'] ?? 'Project Details'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bool isMobile = constraints.maxWidth < 640;

          if (isMobile) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSidebar(hasPhoto, photoUrl, isMobile),
                  _buildMainContent(isMobile),
                ],
              ),
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSidebar(hasPhoto, photoUrl, isMobile),
              const VerticalDivider(width: 1, thickness: 1, color: Colors.black26),
              Expanded(child: _buildMainContent(isMobile)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSidebar(bool hasPhoto, String? photoUrl, bool isMobile) {
    return Container(
      width: isMobile ? double.infinity : 300,
      decoration: BoxDecoration(
        color: const Color(0xFF111729), // Slightly lighter/raised bg
        border: isMobile ? null : Border(
          right: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
        ),
        boxShadow: isMobile ? [] : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(4, 0),
          )
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasPhoto) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                photoUrl!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 180,
                  color: Colors.white10,
                  child: const Icon(Icons.broken_image, color: Colors.white54, size: 48),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
          Text('Location', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
          Text(widget.projectData['location'] ?? 'Not Specified', style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 16),
          Text('Duration', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
          Builder(builder: (context) {
            final durationStr = widget.projectData['duration']?.toString() ?? '';
            final durationVal = int.tryParse(durationStr);
            String display = durationStr;
            if (durationVal != null) {
              display = "$durationVal ${durationVal == 1 ? 'day' : 'days'}";
            } else if (durationStr.isNotEmpty && !durationStr.toLowerCase().contains('day')) {
              display = "$durationStr days";
            }
            return Text(display.isEmpty ? 'Not Specified' : display, style: const TextStyle(fontSize: 16));
          }),
          const SizedBox(height: 16),
          Text('Status', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
          Row(
            children: [
              Icon(Icons.monitor_heart, color: widget.projectData['overallStatus'] == 'Green' ? Colors.green : Colors.red, size: 16),
              const SizedBox(width: 8),
              Text(widget.projectData['overallStatus'] ?? 'Green'),
            ],
          ),
          const SizedBox(height: 32),
          if (widget.role != 'Guest') ...[
            Text('Quick Actions', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showAddTaskDialog(),
                icon: const Icon(Icons.add_task, color: Colors.white, size: 18),
                label: const Text('Create Task', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigoAccent,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showAddIssueDialog,
                icon: const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
                label: const Text('Raise Issue', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showAddSubProjectDialog,
                icon: const Icon(Icons.add_business, color: Colors.white, size: 18),
                label: const Text('Add Sub-Project', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orangeAccent,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
          Text('Scope', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
          Text(widget.projectData['scopeStatement'] ?? ''),
          if (!isMobile) const Spacer() else const SizedBox(height: 32),
          if (widget.role != 'Guest') ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.edit_outlined, color: BrandingConfig.secondaryColor, size: 18),
                label: const Text('Edit Project', style: TextStyle(color: BrandingConfig.secondaryColor)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: BrandingConfig.secondaryColor, width: 1),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _showEditProjectDialog,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                label: const Text('Delete Project', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red, width: 1),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _handleDeleteProject,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMainContent(bool isMobile) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16.0 : 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBreadcrumbs(),
          _buildSubProjectsSection(isMobile),
          const SizedBox(height: 48),
          _buildTasksSection(isMobile),
          const SizedBox(height: 48),
          _buildIssuesSection(isMobile),
        ],
      ),
    );
  }

  Widget _buildBreadcrumbs() {
    if (_parentHierarchy.isEmpty && !_loadingParents) return const SizedBox.shrink();
    
    return Container(
      margin: const EdgeInsets.only(bottom: 32.0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          InkWell(
            onTap: () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Padding(
              padding: EdgeInsets.all(4.0),
              child: Icon(Icons.home_outlined, color: BrandingConfig.secondaryColor, size: 22),
            ),
          ),
          ..._parentHierarchy.map((parent) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.chevron_right, color: Colors.white.withValues(alpha: 0.4), size: 20),
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProjectDetailsScreen(
                          projectId: parent['id'],
                          projectData: parent['data'],
                          role: widget.role,
                          isClientView: widget.isClientView,
                        ),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    parent['name'],
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
          if (_loadingParents)
            const Padding(
              padding: EdgeInsets.only(left: 12.0),
              child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: BrandingConfig.secondaryColor)),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback? onAdd, String addLabel, bool isMobile) {
    Color buttonColor = Colors.indigoAccent;
    if (addLabel == 'Raise Issue') buttonColor = Colors.redAccent;
    if (addLabel == 'Add Sub-Project') buttonColor = Colors.orangeAccent;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.outfit(
              fontSize: isMobile ? 22 : 26,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (onAdd != null && widget.role != 'Guest')
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, color: Colors.white, size: 16),
            label: Text(
              isMobile ? 'Add' : addLabel,
              style: const TextStyle(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: buttonColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          )
      ],
    );
  }

  Widget _buildSubProjectsSection(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Sub-Projects', _showAddSubProjectDialog, 'Add Sub-Project', isMobile),
        const SizedBox(height: 24),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('projects')
              .where('parentProjectId', isEqualTo: widget.projectId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final milestones = snapshot.data!.docs;
            
            if (milestones.isEmpty) {
              return Text('No sub-projects added yet.', style: TextStyle(color: Colors.grey.shade500));
            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isMobile ? 2 : 6,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.95,
              ),
              itemCount: milestones.length,
              itemBuilder: (context, index) => _buildMiniProjectCard(milestones[index]),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMiniProjectCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final photoUrl = data['photoUrl'] as String?;
    
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProjectDetailsScreen( // recursively open as a full project
              projectId: doc.id,
              projectData: data,
              role: widget.role,
              isClientView: widget.isClientView,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
              ),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Container(
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                          child: photoUrl != null && photoUrl.isNotEmpty
                            ? ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                child: Image.network(
                                  photoUrl, 
                                  fit: BoxFit.cover, 
                                  errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.business, color: Colors.white12, size: 64)),
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Center(child: CircularProgressIndicator(value: loadingProgress.expectedTotalBytes != null ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes! : null, strokeWidth: 2));
                                  },
                                ),
                              )
                            : const Center(child: Icon(Icons.business, color: Colors.white12, size: 64)),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['name'] ?? 'Untitled',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                data['location'] ?? 'No Location',
                                style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (widget.role != 'Guest')
                    Positioned(
                      top: 4, right: 4,
                      child: InkWell(
                        onTap: () => _deleteSubProject(doc.id, data['name'] ?? 'Sub-Project'),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: Colors.black45, shape: BoxShape.circle, border: Border.all(color: Colors.white10)),
                          child: const Icon(Icons.close, color: Colors.redAccent, size: 14),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTasksSection(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Overall Tasks', () => _showAddTaskDialog(), 'Create Task', isMobile),
        const SizedBox(height: 24),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('tasks')
              .where('projectId', isEqualTo: widget.projectId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final tasks = snapshot.data!.docs;
            
            if (tasks.isEmpty) {
              return Text('No tasks created for this project.', style: TextStyle(color: Colors.grey.shade500));
            }

            return Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: tasks.length,
                separatorBuilder: (_, __) => Divider(color: Colors.white.withValues(alpha: 0.05), height: 1),
                itemBuilder: (context, index) {
                  final tDoc = tasks[index];
                  final tData = tDoc.data() as Map<String, dynamic>;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    title: Text(tData['name'] ?? 'Unnamed Task', style: const TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: Text('Assigned To: ${tData['assignedTo'] ?? tData['responsibleParty'] ?? 'Unassigned'} | Due: ${tData['dueDate'] != null ? DateFormat('MMM d, yyyy').format(DateTime.parse(tData['dueDate'])) : 'No Date'} | Status: ${tData['status'] ?? 'Open'}', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.role != 'Guest') ...[
                          TextButton(
                            child: Text(tData['status'] ?? 'Not Started', style: const TextStyle(color: Colors.green, fontSize: 13, fontWeight: FontWeight.bold)),
                            onPressed: () => _showChangeStatusDialog(tDoc.id, tData['status'] ?? 'Not Started'),
                            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12)),
                          ),
                          TextButton(
                            child: Text(tData['priority'] ?? tData['severity'] ?? 'Medium', style: const TextStyle(color: Colors.orange, fontSize: 13, fontWeight: FontWeight.bold)),
                            onPressed: () => _showChangePriorityDialog(tDoc.id, tData['priority'] ?? tData['severity'] ?? 'Medium'),
                            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12)),
                          ),
                          TextButton(
                            child: const Text('Delete', style: TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.bold)),
                            onPressed: () => _deleteTask(tDoc.id),
                            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12)),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _updateTaskStatus(String taskId, String status, int? progress) async {
    final Map<String, dynamic> updates = {'status': status};
    if (progress != null) updates['percentComplete'] = progress;
    if (status == 'Complete') updates['completionDate'] = FieldValue.serverTimestamp();
    
    await FirebaseFirestore.instance.collection('tasks').doc(taskId).update(updates);
    await AuditService.log(
      collection: 'tasks',
      docId: taskId,
      action: AuditAction.update,
      details: {'status': status, if (progress != null) 'percentComplete': progress},
    );
  }

  Future<void> _deleteTask(String taskId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      await FirebaseFirestore.instance.collection('tasks').doc(taskId).delete();
      await AuditService.log(
        collection: 'tasks',
        docId: taskId,
        action: AuditAction.delete,
      );
      await ProjectService.refreshProjectProgress(widget.projectId);
    }
  }

  void _showChangeStatusDialog(String taskId, String currentStatus) {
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
                    await ProjectService.refreshProjectProgress(widget.projectId);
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

  void _showChangePriorityDialog(String taskId, String currentPriority) {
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

  void _showAddIssueDialog() {
    showDialog(
      context: context,
      builder: (_) => AddIssueDialog(
        prefillProjectId: widget.projectId,
        prefillProjectName: widget.projectData['name'],
      ),
    );
  }

  Future<void> _updateIssueStatus(String id, String newStatus) async {
    await FirebaseFirestore.instance.collection('issues').doc(id).update({'status': newStatus});
    await AuditService.log(collection: 'issues', docId: id, action: AuditAction.update, details: {'status': newStatus});
  }

  void _showChangeIssueStatusDialog(String issueId, String currentStatus) {
    showDialog(
      context: context,
      builder: (context) {
        String selected = currentStatus;
        final options = ['Open', 'Closed', 'Resolved', 'In Progress'];
        if (!options.contains(selected)) selected = 'Open';
        
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E1E2E),
              title: const Text('Change Issue Status', style: TextStyle(color: Colors.white)),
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
        backgroundColor: const Color(0xFF1E1E2E),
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

  Future<void> _deleteSubProject(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        title: const Text('Delete Sub-Project', style: TextStyle(color: Colors.white)),
        content: Text('Are you sure you want to delete "$name"? This will not delete associated tasks.', style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance.collection('projects').doc(id).delete();
      await AuditService.log(collection: 'projects', docId: id, action: AuditAction.delete, details: {'name': name});
    }
  }

  void _showChangeIssuePriorityDialog(String issueId, String currentPriority) {
    showDialog(
      context: context,
      builder: (context) {
        String selected = currentPriority;
        if (!['Urgent', 'High', 'Medium', 'Low'].contains(selected)) selected = 'Medium';
        
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E1E2E),
              title: const Text('Change Priority', style: TextStyle(color: Colors.white)),
              content: DropdownButton<String>(
                value: selected,
                dropdownColor: const Color(0xFF1E1E2E),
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
                    await AuditService.log(
                      collection: 'issues',
                      docId: issueId,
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

  Widget _buildIssuesSection(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Issues & Risks', _showAddIssueDialog, 'Raise Issue', isMobile),
        const SizedBox(height: 24),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('issues')
              .where('projectId', isEqualTo: widget.projectId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final issues = snapshot.data!.docs;
            
            if (issues.isEmpty) {
              return Text('No issues logged for this project.', style: TextStyle(color: Colors.grey.shade500));
            }

            return Column(
              children: issues.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final priority = data['priority'] ?? 'Low';
                Color priorityColor = Colors.green;
                if (priority == 'High') priorityColor = Colors.red;
                else if (priority == 'Medium') priorityColor = Colors.orange;

                final isClosed = data['status'] == 'Closed';

                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: priorityColor.withValues(alpha: 0.3), width: 1.5),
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
                                    color: priorityColor.withValues(alpha: 0.15),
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
                                if (data['assignee'] != null && data['assignee'].toString().isNotEmpty)
                                  RichText(text: TextSpan(children: [TextSpan(text: 'Assignee: ', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)), TextSpan(text: data['assignee'], style: TextStyle(color: Colors.grey.shade300, fontSize: 13, fontWeight: FontWeight.w500))])),
                                RichText(text: TextSpan(children: [TextSpan(text: 'Status: ', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)), TextSpan(text: data['status'] ?? 'Open', style: TextStyle(color: Colors.grey.shade300, fontSize: 13, fontWeight: FontWeight.w500))])),
                              ],
                            ),
                            if (widget.role != 'Guest') ...[
                              const SizedBox(height: 24),
                              Wrap(
                                alignment: WrapAlignment.start,
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  TextButton(
                                    onPressed: () => _showChangeIssueStatusDialog(doc.id, data['status'] ?? 'Open'),
                                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                    child: Text(data['status'] ?? 'Open', style: TextStyle(color: isClosed ? Colors.grey : Colors.green, fontWeight: FontWeight.bold)),
                                  ),
                                  TextButton(
                                    onPressed: () => _showChangeIssuePriorityDialog(doc.id, priority),
                                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                    child: Text(priority, style: TextStyle(color: priorityColor, fontWeight: FontWeight.bold)),
                                  ),
                                  TextButton(
                                    onPressed: () => _deleteIssue(doc.id),
                                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                    child: const Text('Delete', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              )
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
      ],
    );
  }

  Future<void> _handleDeleteProject() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Project'),
        content: Text(
          'Are you sure you want to permanently delete "${widget.projectData['name'] ?? 'this project'}"? This cannot be undone.',
          style: TextStyle(color: Colors.grey.shade400),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: TextStyle(color: Colors.grey.shade400)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .delete();
      await AuditService.log(
        collection: 'projects',
        docId: widget.projectId,
        action: AuditAction.delete,
        details: {'name': widget.projectData['name'] ?? ''},
      );
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}

// Dialog to add Sub-Project
class AddSubProjectDialog extends StatefulWidget {
  final String projectId;
  const AddSubProjectDialog({Key? key, required this.projectId}) : super(key: key);
  @override
  State<AddSubProjectDialog> createState() => _AddSubProjectDialogState();
}

class _AddSubProjectDialogState extends State<AddSubProjectDialog> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _durationController = TextEditingController();
  final _scopeController = TextEditingController();
  final _weightController = TextEditingController(text: '1');
  bool _isLoading = false;

  Uint8List? _pickedImageBytes;
  String? _pickedFileName;

  Future<void> _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _pickedImageBytes = result.files.single.bytes;
        _pickedFileName = result.files.single.name;
      });
    }
  }

  Future<String?> _uploadPhoto(String milestoneId) async {
    if (_pickedImageBytes == null) return null;
    final ext = _pickedFileName?.split('.').last ?? 'jpg';
    final ref = FirebaseStorage.instanceFor(bucket: 'gs://pyrr-232c2.firebasestorage.app')
        .ref('projects/$milestoneId/photo.$ext');
    final uploadTask = await ref.putData(_pickedImageBytes!, SettableMetadata(contentType: 'image/$ext'));
    return await uploadTask.ref.getDownloadURL();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final docRef = await FirebaseFirestore.instance.collection('projects').add({
        'parentProjectId': widget.projectId,
        'isSubProject': true,
        'overallStatus': 'Green',
        'budgetKey': 'On Budget',
        'percentComplete': 0,
        'created_by': FirebaseAuth.instance.currentUser?.uid ?? '',
        'assigned_members': [FirebaseAuth.instance.currentUser?.uid ?? ''],
        'name': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'duration': _durationController.text.trim(),
        'scopeStatement': _scopeController.text.trim(),
        'weight': int.tryParse(_weightController.text) ?? 1,
        'photoUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (_pickedImageBytes != null) {
        try {
          final url = await _uploadPhoto(docRef.id);
          if (url != null) await docRef.update({'photoUrl': url});
        } catch (_) {}
      }

      await AuditService.log(
        collection: 'projects',
        docId: docRef.id,
        action: AuditAction.create,
        details: {'name': _nameController.text.trim(), 'parentProjectId': widget.projectId},
      );

      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade400),
      filled: true,
      fillColor: Colors.black.withValues(alpha: 0.3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05), width: 1)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: BrandingConfig.secondaryColor, width: 1.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 1.5)),
      title: Text('Create New Sub-Project', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _nameController, decoration: _inputDecoration('Sub-Project Name')),
              const SizedBox(height: 16),
              TextField(controller: _locationController, decoration: _inputDecoration('Location')),
              const SizedBox(height: 16),
              TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecoration('Duration (Days)'),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _pickPhoto,
                child: Container(
                  height: _pickedImageBytes != null ? 120 : 52,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _pickedImageBytes != null ? BrandingConfig.secondaryColor.withValues(alpha: 0.7) : Colors.white.withValues(alpha: 0.05), width: _pickedImageBytes != null ? 1.5 : 1.0),
                  ),
                  child: _pickedImageBytes != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(borderRadius: BorderRadius.circular(11), child: Image.memory(_pickedImageBytes!, fit: BoxFit.cover)),
                            Positioned(
                              bottom: 6, right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(6)),
                                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.edit, color: Colors.white, size: 12),
                                  SizedBox(width: 4),
                                  Text('Change photo', style: TextStyle(color: Colors.white, fontSize: 11)),
                                ]),
                              ),
                            ),
                          ],
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              Icon(Icons.cloud_upload_outlined, size: 20, color: BrandingConfig.secondaryColor),
                              const SizedBox(width: 10),
                              const Text('Upload Sub-Project Photo', style: TextStyle(color: BrandingConfig.secondaryColor, fontSize: 14, fontWeight: FontWeight.w500)),
                              const Spacer(),
                              Text('Click to browse', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                            ],
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(controller: _scopeController, maxLines: 3, decoration: _inputDecoration('Scope / Description')),
              const SizedBox(height: 16),
              TextField(controller: _weightController, keyboardType: TextInputType.number, decoration: _inputDecoration('Weight (Numeric)')),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.only(right: 24, bottom: 24),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), style: TextButton.styleFrom(foregroundColor: Colors.grey.shade400), child: const Text('Cancel')),
        Container(
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: BrandingConfig.primaryGradient),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: BrandingConfig.primaryGradientShadow, blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _submit,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: _isLoading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text('Create Sub-Project', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}

class EditProjectDialog extends StatefulWidget {
  final String projectId;
  final Map<String, dynamic> projectData;

  const EditProjectDialog({
    Key? key,
    required this.projectId,
    required this.projectData,
  }) : super(key: key);

  @override
  State<EditProjectDialog> createState() => _EditProjectDialogState();
}

class _EditProjectDialogState extends State<EditProjectDialog> {
  late TextEditingController _nameController;
  late TextEditingController _locationController;
  late TextEditingController _durationController;
  late TextEditingController _scopeController;
  late TextEditingController _weightController;
  bool _isLoading = false;

  Uint8List? _pickedImageBytes;
  String? _pickedFileName;
  String? _currentPhotoUrl;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.projectData['name'] ?? '');
    _locationController = TextEditingController(text: widget.projectData['location'] ?? '');
    _durationController = TextEditingController(text: widget.projectData['duration']?.toString() ?? '');
    _scopeController = TextEditingController(text: widget.projectData['scopeStatement'] ?? '');
    _weightController = TextEditingController(text: (widget.projectData['weight'] ?? 1).toString());
    _currentPhotoUrl = widget.projectData['photoUrl'];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _durationController.dispose();
    _scopeController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _pickedImageBytes = result.files.single.bytes;
        _pickedFileName = result.files.single.name;
      });
    }
  }

  Future<String?> _uploadPhoto(String projectId) async {
    if (_pickedImageBytes == null) return null;
    final ext = _pickedFileName?.split('.').last ?? 'jpg';
    final ref = FirebaseStorage.instanceFor(bucket: 'gs://pyrr-232c2.firebasestorage.app')
        .ref('projects/$projectId/photo.$ext');
    final uploadTask = await ref.putData(_pickedImageBytes!, SettableMetadata(contentType: 'image/$ext'));
    return await uploadTask.ref.getDownloadURL();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final updates = {
        'name': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'duration': _durationController.text.trim(),
        'scopeStatement': _scopeController.text.trim(),
        'weight': int.tryParse(_weightController.text) ?? 1,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_pickedImageBytes != null) {
        final url = await _uploadPhoto(widget.projectId);
        if (url != null) updates['photoUrl'] = url;
      }

      await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .update(updates);

      await AuditService.log(
        collection: 'projects',
        docId: widget.projectId,
        action: AuditAction.update,
        details: updates,
      );

      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('Error updating project: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade400),
      filled: true,
      fillColor: Colors.black.withValues(alpha: 0.3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05), width: 1)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: BrandingConfig.secondaryColor, width: 1.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 1.5)),
      title: Text('Edit Project Details', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _nameController, decoration: _inputDecoration('Project Name')),
              const SizedBox(height: 16),
              TextField(controller: _locationController, decoration: _inputDecoration('Location')),
              const SizedBox(height: 16),
              TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecoration('Duration (Days)'),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _pickPhoto,
                child: Container(
                  height: (_pickedImageBytes != null || _currentPhotoUrl != null) ? 120 : 52,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (_pickedImageBytes != null || _currentPhotoUrl != null) 
                        ? BrandingConfig.secondaryColor.withValues(alpha: 0.7) 
                        : Colors.white.withValues(alpha: 0.05), 
                      width: (_pickedImageBytes != null || _currentPhotoUrl != null) ? 1.5 : 1.0
                    ),
                  ),
                  child: (_pickedImageBytes != null)
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(borderRadius: BorderRadius.circular(11), child: Image.memory(_pickedImageBytes!, fit: BoxFit.cover)),
                            Positioned(
                              bottom: 6, right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(6)),
                                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.edit, color: Colors.white, size: 12),
                                  SizedBox(width: 4),
                                  Text('Change photo', style: TextStyle(color: Colors.white, fontSize: 11)),
                                ]),
                              ),
                            ),
                          ],
                        )
                      : (_currentPhotoUrl != null && _currentPhotoUrl!.isNotEmpty)
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(borderRadius: BorderRadius.circular(11), child: Image.network(_currentPhotoUrl!, fit: BoxFit.cover)),
                              Positioned(
                                bottom: 6, right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(6)),
                                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.edit, color: Colors.white, size: 12),
                                    SizedBox(width: 4),
                                    Text('Change photo', style: TextStyle(color: Colors.white, fontSize: 11)),
                                  ]),
                                ),
                              ),
                            ],
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              children: [
                                Icon(Icons.cloud_upload_outlined, size: 20, color: BrandingConfig.secondaryColor),
                                const SizedBox(width: 10),
                                const Text('Upload Project Photo', style: TextStyle(color: BrandingConfig.secondaryColor, fontSize: 14, fontWeight: FontWeight.w500)),
                                const Spacer(),
                                Text('Click to browse', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                              ],
                            ),
                          ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(controller: _scopeController, maxLines: 3, decoration: _inputDecoration('Scope / Description')),
              const SizedBox(height: 16),
              TextField(controller: _weightController, keyboardType: TextInputType.number, decoration: _inputDecoration('Weight (Numeric)')),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.only(right: 24, bottom: 24),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), style: TextButton.styleFrom(foregroundColor: Colors.grey.shade400), child: const Text('Cancel')),
        Container(
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: BrandingConfig.primaryGradient),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: BrandingConfig.primaryGradientShadow, blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _submit,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: _isLoading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text('Save Changes', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}

