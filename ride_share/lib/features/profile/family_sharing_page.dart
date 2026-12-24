import 'package:flutter/material.dart';
import 'package:ride_share/common/models/safety_models.dart';
import 'package:ride_share/common/services/safety_service.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/profile/add_edit_family_sharing_dialog.dart';

class FamilySharingPage extends StatefulWidget {
  const FamilySharingPage({super.key});

  @override
  State<FamilySharingPage> createState() => _FamilySharingPageState();
}

class _FamilySharingPageState extends State<FamilySharingPage> {
  final SafetyService _safetyService = SafetyService();
  List<FamilySharingContact> _contacts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final contacts = await _safetyService.getFamilySharingContacts();
      setState(() {
        _contacts = contacts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showAddContactDialog() {
    showDialog(
      context: context,
      builder: (context) => AddEditFamilySharingDialog(
        onSave: (name, phone, email, receiveUpdates) async {
          try {
            await _safetyService.addFamilySharingContact(
              name: name,
              phoneNumber: phone,
              email: email,
              receiveRideUpdates: receiveUpdates,
            );

            if (mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Family sharing contact added successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _loadContacts();
            }
          } catch (e) {
            if (mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceAll('Exception: ', '')),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _showEditContactDialog(FamilySharingContact contact) {
    showDialog(
      context: context,
      builder: (context) => AddEditFamilySharingDialog(
        contact: contact,
        onSave: (name, phone, email, receiveUpdates) async {
          try {
            await _safetyService.updateFamilySharingContact(
              sharingId: contact.sharingId,
              name: name,
              phoneNumber: phone,
              email: email,
              receiveRideUpdates: receiveUpdates,
            );

            if (mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Family sharing contact updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _loadContacts();
            }
          } catch (e) {
            if (mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceAll('Exception: ', '')),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _deleteContact(String sharingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Contact'),
        content: const Text(
          'Are you sure you want to delete this family sharing contact?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _safetyService.deleteFamilySharingContact(sharingId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Family sharing contact deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
          _loadContacts();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceAll('Exception: ', '')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Family Sharing',
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
            Text(
              'Share your ride status with trusted family members',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
                color: Colors.black54,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddContactDialog,
            tooltip: 'Add Contact',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2563EB)),
            )
          : RefreshIndicator(
              onRefresh: _loadContacts,
              color: const Color(0xFF2563EB),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AuthCard(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.blue.shade700,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Family Sharing allows you to share your real-time ride status, location, and trip details with trusted family members. They will receive notifications when you start or complete a ride, ensuring your safety.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (_contacts.isEmpty)
                    _buildEmptyState()
                  else
                    ..._contacts.map(
                      (contact) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FamilySharingContactCard(
                          contact: contact,
                          onEdit: () => _showEditContactDialog(contact),
                          onDelete: () => _deleteContact(contact.sharingId),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return AuthCard(
      children: [
        Icon(
          Icons.family_restroom_outlined,
          size: 64,
          color: Colors.grey.shade400,
        ),
        const SizedBox(height: 16),
        Text(
          'No Family Sharing Contacts',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Add family members to share your ride status',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 24),
        AuthButton(
          text: 'Add Family Contact',
          onPressed: _showAddContactDialog,
        ),
      ],
    );
  }
}

class FamilySharingContactCard extends StatelessWidget {
  final FamilySharingContact contact;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const FamilySharingContactCard({
    super.key,
    required this.contact,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.family_restroom,
                color: Colors.blue,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    contact.phoneNumber,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    contact.email,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        contact.receiveRideUpdates
                            ? Icons.notifications_active
                            : Icons.notifications_off,
                        size: 14,
                        color: contact.receiveRideUpdates
                            ? Colors.green
                            : Colors.grey.shade400,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        contact.receiveRideUpdates
                            ? 'Receiving updates'
                            : 'Not receiving updates',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Update'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2563EB),
                  side: const BorderSide(color: Color(0xFF2563EB)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete, size: 18),
                label: const Text('Delete'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
