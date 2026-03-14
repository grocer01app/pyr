import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../branding/branding_config.dart';
import '../../services/audit_service.dart';

class AddIssueDialog extends StatefulWidget {
  final String? prefillProjectId;
  final String? prefillProjectName;

  const AddIssueDialog({
    Key? key,
    this.prefillProjectId,
    this.prefillProjectName,
  }) : super(key: key);

  @override
  State<AddIssueDialog> createState() => _AddIssueDialogState();
}

class _AddIssueDialogState extends State<AddIssueDialog> {
  final _companyController = TextEditingController(text: BrandingConfig.companyName);
  final _departmentController = TextEditingController();
  final _projectNameController = TextEditingController();
  final _projectManagerController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();
  final _assigneeController = TextEditingController();
  final _commentsController = TextEditingController();

  String _selectedPriority = 'Medium';
  String _selectedStatus = 'Open';
  bool _isLoading = false;
  late String _issueNo;

  final List<String> _priorityOptions = ['Low', 'Medium', 'High', 'Urgent'];
  final List<String> _statusOptions = ['Open', 'Closed'];

  @override
  void initState() {
    super.initState();
    // Auto-generate an Issue No (e.g. ISS-12345)
    _issueNo = 'ISS-${Random().nextInt(90000) + 10000}';
    
    if (widget.prefillProjectName != null) {
      _projectNameController.text = widget.prefillProjectName!;
    }
  }

  Future<void> _submit() async {
    if (_descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Description is required')));
      return;
    }
    if (_companyController.text.trim().isEmpty || _projectNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Company and Project Name are required')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final raisedBy = user?.displayName ?? user?.email ?? 'Unknown User';
      final uid = user?.uid ?? '';

      final docRef = await FirebaseFirestore.instance.collection('issues').add({
        'company': _companyController.text.trim(),
        'department': _departmentController.text.trim(),
        'projectName': _projectNameController.text.trim(),
        'projectId': widget.prefillProjectId ?? '',
        'projectManager': _projectManagerController.text.trim(),
        'issueNo': _issueNo,
        'status': _selectedStatus,
        'description': _descriptionController.text.trim(),
        'category': _categoryController.text.trim(),
        'priority': _selectedPriority,
        'assignee': _assigneeController.text.trim(),
        'raisedBy': raisedBy,
        'raisedById': uid,
        'comments': _commentsController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await AuditService.log(
        collection: 'issues',
        docId: docRef.id,
        action: AuditAction.create,
        details: {'issueNo': _issueNo, 'projectName': _projectNameController.text.trim(), 'priority': _selectedPriority},
      );

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error creating issue: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
      filled: true,
      fillColor: Colors.black.withOpacity(0.3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
    final user = FirebaseAuth.instance.currentUser;
    final raisedBy = user?.displayName ?? user?.email ?? 'Unknown User';

    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.white.withOpacity(0.1), width: 1.5),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.bug_report, color: Colors.redAccent, size: 24),
          ),
          const SizedBox(width: 12),
          Text('Log New Issue', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Read-only info row
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Issue No: $_issueNo', style: GoogleFonts.inter(color: Colors.grey.shade300, fontSize: 13, fontWeight: FontWeight.bold)),
                    Text('Raised by: $raisedBy', style: GoogleFonts.inter(color: Colors.grey.shade400, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: TextField(controller: _companyController, style: const TextStyle(color: Colors.white), decoration: _inputDecoration('Company'))),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: _departmentController, style: const TextStyle(color: Colors.white), decoration: _inputDecoration('Department'))),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _projectNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDecoration('Project Name'),
                      readOnly: widget.prefillProjectName != null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: _projectManagerController, style: const TextStyle(color: Colors.white), decoration: _inputDecoration('Project Manager'))),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Issue Description (* Required)'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: TextField(controller: _categoryController, style: const TextStyle(color: Colors.white), decoration: _inputDecoration('Category'))),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: _assigneeController, style: const TextStyle(color: Colors.white), decoration: _inputDecoration('Assignee'))),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedPriority,
                      dropdownColor: const Color(0xFF1E1E2E),
                      decoration: _inputDecoration('Priority'),
                      style: const TextStyle(color: Colors.white),
                      items: _priorityOptions.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                      onChanged: (val) { if (val != null) setState(() => _selectedPriority = val); },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedStatus,
                      dropdownColor: const Color(0xFF1E1E2E),
                      decoration: _inputDecoration('Status'),
                      style: const TextStyle(color: Colors.white),
                      items: _statusOptions.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                      onChanged: (val) { if (val != null) setState(() => _selectedStatus = val); },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _commentsController,
                maxLines: 2,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Initial Comments / Actions'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: Colors.grey.shade400)),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: BrandingConfig.secondaryColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: _isLoading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Save Issue', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
