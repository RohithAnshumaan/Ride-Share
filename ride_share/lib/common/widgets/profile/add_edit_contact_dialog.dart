// lib/common/widgets/profile/add_edit_contact_dialog.dart
import 'package:flutter/material.dart';
import 'package:ride_share/common/models/safety_models.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/auth/auth_text_field.dart';

class AddEditContactDialog extends StatefulWidget {
  final EmergencyContact? contact;
  final Function(String name, String phone, String relationship) onSave;

  const AddEditContactDialog({super.key, this.contact, required this.onSave});

  @override
  State<AddEditContactDialog> createState() => _AddEditContactDialogState();
}

class _AddEditContactDialogState extends State<AddEditContactDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  String? _selectedRelationship;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.contact != null) {
      _nameController.text = widget.contact!.name;
      _phoneController.text = widget.contact!.phoneNumber;
      _selectedRelationship = widget.contact!.relationship;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _handleSave() async {
    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _selectedRelationship == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    await widget.onSave(
      _nameController.text.trim(),
      _phoneController.text.trim(),
      _selectedRelationship!,
    );

    if (mounted) {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.contact == null
                    ? 'Add Emergency Contact'
                    : 'Edit Emergency Contact',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 24),
              AuthTextField(
                controller: _nameController,
                label: 'Name',
                hintText: 'Enter contact name',
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _phoneController,
                label: 'Phone Number',
                hintText: '+1234567890',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedRelationship,
                decoration: const InputDecoration(
                  labelText: 'Relationship',
                  prefixIcon: Icon(Icons.family_restroom),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'SPOUSE', child: Text('Spouse')),
                  DropdownMenuItem(value: 'PARENT', child: Text('Parent')),
                  DropdownMenuItem(value: 'SIBLING', child: Text('Sibling')),
                  DropdownMenuItem(value: 'CHILD', child: Text('Child')),
                  DropdownMenuItem(value: 'FRIEND', child: Text('Friend')),
                  DropdownMenuItem(value: 'OTHER', child: Text('Other')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedRelationship = value;
                  });
                },
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AuthButton(
                      text: widget.contact == null ? 'Add' : 'Update',
                      onPressed: _handleSave,
                      isLoading: _isSaving,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
