// lib/common/widgets/profile/add_edit_family_sharing_dialog.dart
import 'package:flutter/material.dart';
import 'package:ride_share/common/models/safety_models.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/auth/auth_text_field.dart';

class AddEditFamilySharingDialog extends StatefulWidget {
  final FamilySharingContact? contact;
  final Function(String name, String phone, String email, bool receiveUpdates)
  onSave;

  const AddEditFamilySharingDialog({
    super.key,
    this.contact,
    required this.onSave,
  });

  @override
  State<AddEditFamilySharingDialog> createState() =>
      _AddEditFamilySharingDialogState();
}

class _AddEditFamilySharingDialogState
    extends State<AddEditFamilySharingDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _receiveRideUpdates = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.contact != null) {
      _nameController.text = widget.contact!.name;
      _phoneController.text = widget.contact!.phoneNumber;
      _emailController.text = widget.contact!.email;
      _receiveRideUpdates = widget.contact!.receiveRideUpdates;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _handleSave() async {
    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty) {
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
      _emailController.text.trim(),
      _receiveRideUpdates,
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
                    ? 'Add Family Sharing Contact'
                    : 'Edit Family Sharing Contact',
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
              AuthTextField(
                controller: _emailController,
                label: 'Email',
                hintText: 'example@email.com',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Receive Ride Updates'),
                subtitle: const Text(
                  'They get notifications when rides start or end',
                ),
                value: _receiveRideUpdates,
                onChanged: (value) {
                  setState(() {
                    _receiveRideUpdates = value;
                  });
                },
                activeColor: const Color(0xFF2563EB),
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
