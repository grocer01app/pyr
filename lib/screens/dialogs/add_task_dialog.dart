import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../branding/branding_config.dart';
import '../../services/audit_service.dart';
import '../../services/project_service.dart';

class AddTaskDialog extends StatefulWidget {
  final String projectId;
  
  const AddTaskDialog({
    Key? key,
    required this.projectId,
  }) : super(key: key);

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _nameController = TextEditingController();
  final _assignedToController = TextEditingController();
  final _deliverableController = TextEditingController();
  
  String _selectedPriority = 'Medium';
  String _selectedStatus = 'Not Started';
  DateTime? _dueDate;
  bool _isLoading = false;

  final List<String> _priorityOptions = ['High', 'Medium', 'Low'];
  final List<String> _statusOptions = ['Not Started', 'In Progress', 'Complete', 'On Hold', 'Overdue'];

  @override
  void initState() {
    super.initState();
  }

  Future<void> _selectDueDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: BrandingConfig.secondaryColor,
              onPrimary: Colors.black,
              surface: Color(0xFF1E1E2E),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF1E1E2E),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _dueDate) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a task name')));
      return;
    }
    
    setState(() => _isLoading = true);
    try {
      final docRef = await FirebaseFirestore.instance.collection('tasks').add({
        'projectId': widget.projectId,
        'name': _nameController.text.trim(),
        'assignedTo': _assignedToController.text.trim(),
        'priority': _selectedPriority,
        'status': _selectedStatus,
        'dueDate': _dueDate != null ? _dueDate!.toIso8601String() : null,
        'deliverable': _deliverableController.text.trim(),
        'percentComplete': _selectedStatus == 'Complete' ? 100 : 0,
        'created_by': FirebaseAuth.instance.currentUser?.uid ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      await AuditService.log(
        collection: 'tasks',
        docId: docRef.id,
        action: AuditAction.create,
        details: {
          'name': _nameController.text.trim(),
          'priority': _selectedPriority,
          'projectId': widget.projectId
        },
      );

      await ProjectService.refreshProjectProgress(widget.projectId);
      
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error creating task: $e')));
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
              color: Colors.indigoAccent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.check_box_outline_blank, color: Colors.indigoAccent, size: 24),
          ),
          const SizedBox(width: 12),
          Text('Add Task', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
        ],
      ),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController, 
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Task Name*')
              ),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedStatus,
                      dropdownColor: const Color(0xFF1E1E2E),
                      decoration: _inputDecoration('Status'),
                      style: const TextStyle(color: Colors.white),
                      items: _statusOptions.map((s) => DropdownMenuItem(
                        value: s, 
                        child: Text(s)
                      )).toList(),
                      onChanged: (val) => setState(() => _selectedStatus = val!),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedPriority,
                      dropdownColor: const Color(0xFF1E1E2E),
                      decoration: _inputDecoration('Priority'),
                      style: const TextStyle(color: Colors.white),
                      items: _priorityOptions.map((p) => DropdownMenuItem(
                        value: p, 
                        child: Text(p)
                      )).toList(),
                      onChanged: (val) => setState(() => _selectedPriority = val!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectDueDate(context),
                      child: InputDecorator(
                        decoration: _inputDecoration('Due Date'),
                        child: Text(
                          _dueDate == null 
                              ? 'Select Date' 
                              : DateFormat('MMM d, yyyy').format(_dueDate!),
                          style: TextStyle(
                            color: _dueDate == null ? Colors.grey.shade400 : Colors.white,
                            fontSize: 14
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _assignedToController, 
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDecoration('Assigned To')
                    )
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              TextField(
                controller: _deliverableController, 
                style: const TextStyle(color: Colors.white),
                maxLines: 2,
                decoration: _inputDecoration('Deliverable (Optional)')
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.only(right: 24, bottom: 24, top: 8),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context), 
          style: TextButton.styleFrom(foregroundColor: Colors.grey.shade400),
          child: const Text('Cancel')
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: BrandingConfig.secondaryColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: _isLoading 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)) 
              : const Text('Save Task', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
