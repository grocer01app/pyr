import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:typed_data';

import '../project_details_screen.dart';
import '../../branding/branding_config.dart';
import '../../services/audit_service.dart';

class ProjectsView extends StatefulWidget {
  final String role;
  final bool isClientView;

  const ProjectsView({Key? key, required this.role, required this.isClientView}) : super(key: key);

  @override
  State<ProjectsView> createState() => _ProjectsViewState();
}

class _ProjectsViewState extends State<ProjectsView> {
  bool _isGridView = true;

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final isMobile = sw < 640;
    final padding = isMobile ? 16.0 : 24.0;
    final titleFontSize = isMobile ? 20.0 : 28.0;

    return Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Project Center',
                  style: GoogleFonts.outfit(fontSize: titleFontSize, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view, color: Colors.white),
                    tooltip: _isGridView ? 'List View' : 'Grid View',
                    iconSize: 20,
                    onPressed: () => setState(() => _isGridView = !_isGridView),
                  ),
                  if (widget.role != 'Guest')
                    Container(
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: BrandingConfig.primaryGradient,
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: BrandingConfig.primaryGradientShadow, blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          showDialog(context: context, builder: (context) => const AddProjectDialog());
                        },
                        icon: const Icon(Icons.add, color: Colors.white, size: 18),
                        label: Text(
                          isMobile ? 'New' : 'New Project',
                          style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getProjectsStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 48),
                        const SizedBox(height: 16),
                        Text('Error loading projects', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(snapshot.error.toString(), textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade400)),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.folder_open_outlined, size: 64, color: Colors.grey.shade700),
                        const SizedBox(height: 16),
                        Text('No projects found.', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                      ],
                    ),
                  );
                }

                final docs = snapshot.data!.docs;
                final gridCols = isMobile ? 1 : 6;

                if (_isGridView) {
                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: gridCols,
                      crossAxisSpacing: padding,
                      mainAxisSpacing: padding,
                      mainAxisExtent: isMobile ? 120 : 320,
                    ),
                    itemCount: docs.length,
                    itemBuilder: (context, index) => buildProjectCard(docs[index], isMobile),
                  );
                } else {
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) => buildProjectCard(docs[index], isMobile),
                  );
                }
              },
            ),
          )
        ],
      ),
    );
  }

  Stream<QuerySnapshot> _getProjectsStream() {
    Query query = FirebaseFirestore.instance.collection('projects').where('isSubProject', isEqualTo: false);
    
    // Only apply filters for Guest
    if (widget.role == 'Guest') {
      final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      query = query.where('client_id', isEqualTo: uid);
    }
    
    return query.snapshots();
  }

  Widget buildProjectCard(QueryDocumentSnapshot doc, bool isMobile) {
    final data = doc.data() as Map<String, dynamic>;
    return Container(
      height: _isGridView ? (isMobile ? 120 : null) : (isMobile ? 120 : 320),
      margin: _isGridView ? EdgeInsets.zero : const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProjectDetailsScreen(
                    projectData: data,
                    projectId: doc.id,
                    role: widget.role,
                    isClientView: widget.isClientView,
                  ),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5),
              ),
              child: isMobile && _isGridView
                  ? _buildMobileHorizontalCard(data)
                  : _buildDesktopVerticalCard(data),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileHorizontalCard(Map<String, dynamic> data) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            height: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.horizontal(left: Radius.circular(23)),
            ),
            child: data['photoUrl'] != null && (data['photoUrl'] as String).isNotEmpty
              ? Image.network(data['photoUrl'], fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.business, color: Colors.white10)))
              : const Center(child: Icon(Icons.business, color: Colors.white10)),
          ),
        ),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        data['name'] ?? 'Untitled',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: BrandingConfig.secondaryColor.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                      child: Text('${(data['percentComplete'] ?? 0).toInt()}%', style: const TextStyle(fontSize: 10, color: BrandingConfig.secondaryColor, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 12, color: Colors.grey.shade400),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        data['location'] ?? 'No Location',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                if (!widget.isClientView) ...[
                  const Spacer(),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFF145A32).withOpacity(0.8), borderRadius: BorderRadius.circular(4)),
                        child: Text(data['budgetKey'] ?? 'On Budget', style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.indigo.shade900.withOpacity(0.8), borderRadius: BorderRadius.circular(4)),
                        child: Text(data['overallStatus'] ?? 'Live', style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopVerticalCard(Map<String, dynamic> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Project Image
        Expanded(
          flex: 3,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.vertical(top: Radius.circular(23)),
            ),
            child: data['photoUrl'] != null && (data['photoUrl'] as String).isNotEmpty
              ? Image.network(
                  data['photoUrl'],
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(Icons.business, color: Colors.white10, size: 64),
                  ),
                )
              : const Center(
                  child: Icon(Icons.business, color: Colors.white10, size: 64),
                ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        data['name'] ?? 'Untitled',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold, 
                          fontSize: 20,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: BrandingConfig.secondaryColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${(data['percentComplete'] ?? 0).toInt()}%',
                        style: const TextStyle(
                          fontSize: 11, 
                          color: BrandingConfig.secondaryColor, 
                          fontWeight: FontWeight.bold
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 14, color: Colors.grey.shade400),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        data['location'] ?? 'No Location',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                      ),
                    ),
                  ],
                ),
                if (!widget.isClientView) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF145A32).withOpacity(0.8),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          data['budgetKey'] ?? 'On Budget',
                          style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade900.withOpacity(0.8),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          data['overallStatus'] ?? 'Live',
                          style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class AddProjectDialog extends StatefulWidget {
  const AddProjectDialog({Key? key}) : super(key: key);

  @override
  State<AddProjectDialog> createState() => _AddProjectDialogState();
}

class _AddProjectDialogState extends State<AddProjectDialog> {
  final _nameController = TextEditingController();
  final _scopeController = TextEditingController();
  final _locationController = TextEditingController();
  final _durationController = TextEditingController();
  bool _isLoading = false;

  // Photo upload state
  Uint8List? _pickedImageBytes;
  String? _pickedFileName;

  Future<void> _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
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
    final uploadTask = await ref.putData(
      _pickedImageBytes!,
      SettableMetadata(contentType: 'image/$ext'),
    );
    return await uploadTask.ref.getDownloadURL();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    try {
      // Step 1: Create the project document first to get its ID
      final docRef = await FirebaseFirestore.instance.collection('projects').add({
        'name': _nameController.text.trim(),
        'scopeStatement': _scopeController.text.trim(),
        'location': _locationController.text.trim(),
        'duration': _durationController.text.trim(),
        'photoUrl': '',
        'overallStatus': 'Green',
        'budgetKey': 'On Budget',
        'percentComplete': 0,
        'created_by': FirebaseAuth.instance.currentUser?.uid ?? '',
        'assigned_members': [FirebaseAuth.instance.currentUser?.uid ?? ''],
        'createdAt': FieldValue.serverTimestamp(),
        'isSubProject': false,
      });

      // Step 2: Upload photo in the background — failure here should NOT block dialog close
      if (_pickedImageBytes != null) {
        try {
          final url = await _uploadPhoto(docRef.id);
          if (url != null) {
            await docRef.update({'photoUrl': url});
          }
        } catch (_) {
          // Photo upload failed — project is still created, photo just stays blank
        }
      }

      await AuditService.log(
        collection: 'projects',
        docId: docRef.id,
        action: AuditAction.create,
        details: {'name': _nameController.text.trim(), 'location': _locationController.text.trim()},
      );

      // Always close the dialog after a successful project creation
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error creating project: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade400),
      filled: true,
      fillColor: Colors.black.withOpacity(0.3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BrandingConfig.secondaryColor, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.white.withOpacity(0.1), width: 1.5),
      ),
      title: Text('Create New Project', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: _inputDecoration('Project Name'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _locationController,
                decoration: _inputDecoration('Location'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecoration('Duration (Days)'),
              ),
              const SizedBox(height: 16),
              // Photo Upload — styled to match other fields
              GestureDetector(
                onTap: _pickPhoto,
                child: Container(
                  height: _pickedImageBytes != null ? 120 : 52,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _pickedImageBytes != null
                          ? BrandingConfig.secondaryColor.withValues(alpha: 0.7)
                          : Colors.white.withValues(alpha: 0.05),
                      width: _pickedImageBytes != null ? 1.5 : 1.0,
                    ),
                  ),
                  child: _pickedImageBytes != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.memory(_pickedImageBytes!, fit: BoxFit.cover),
                            ),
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
                              Text(
                                'Upload Project Photo',
                                style: TextStyle(
                                  color: BrandingConfig.secondaryColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'Click to browse',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _scopeController,
                maxLines: 3,
                decoration: _inputDecoration('Scope Statement / Description'),
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.only(right: 24, bottom: 24),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: Colors.grey.shade400,
          ),
          child: const Text('Cancel'),
        ),
        Container(
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: BrandingConfig.primaryGradient,
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: BrandingConfig.primaryGradientShadow,
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isLoading 
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text('Create Project', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        )
      ],
    );
  }
}

