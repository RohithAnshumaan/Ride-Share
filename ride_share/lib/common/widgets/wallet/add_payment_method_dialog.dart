// lib/common/widgets/wallet/add_payment_method_dialog.dart
import 'package:flutter/material.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/auth/auth_text_field.dart';

class AddPaymentMethodDialog extends StatefulWidget {
  final Function(
    String methodType,
    String identifier,
    bool isPrimary,
    Map<String, String>? metadata,
  )
  onSave;

  const AddPaymentMethodDialog({super.key, required this.onSave});

  @override
  State<AddPaymentMethodDialog> createState() => _AddPaymentMethodDialogState();
}

class _AddPaymentMethodDialogState extends State<AddPaymentMethodDialog> {
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _cardHolderController = TextEditingController();
  final TextEditingController _expiryController = TextEditingController();
  String _selectedMethodType = 'CREDIT_CARD';
  bool _isPrimary = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _identifierController.dispose();
    _cardHolderController.dispose();
    _expiryController.dispose();
    super.dispose();
  }

  void _handleSave() async {
    if (_identifierController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_getIdentifierLabel() + ' is required'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    Map<String, String>? metadata;
    if (_selectedMethodType == 'CREDIT_CARD') {
      metadata = {
        if (_cardHolderController.text.trim().isNotEmpty)
          'cardHolderName': _cardHolderController.text.trim(),
        if (_expiryController.text.trim().isNotEmpty)
          'cardExpiry': _expiryController.text.trim(),
      };
    }

    await widget.onSave(
      _selectedMethodType,
      _identifierController.text.trim(),
      _isPrimary,
      metadata,
    );

    if (mounted) {
      setState(() {
        _isSaving = false;
      });
    }
  }

  String _getIdentifierLabel() {
    switch (_selectedMethodType) {
      case 'CREDIT_CARD':
        return 'Card Number';
      case 'UPI':
        return 'UPI ID';
      case 'BANK_ACCOUNT':
        return 'Account Number';
      default:
        return 'Identifier';
    }
  }

  String _getIdentifierHint() {
    switch (_selectedMethodType) {
      case 'CREDIT_CARD':
        return '4111 1111 1111 1111';
      case 'UPI':
        return 'user@upi';
      case 'BANK_ACCOUNT':
        return '1234567890';
      default:
        return '';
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
              const Text(
                'Add Payment Method',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                value: _selectedMethodType,
                decoration: const InputDecoration(
                  labelText: 'Payment Method Type',
                  prefixIcon: Icon(Icons.payment),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'CREDIT_CARD',
                    child: Text('Credit Card'),
                  ),
                  DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                  DropdownMenuItem(
                    value: 'BANK_ACCOUNT',
                    child: Text('Bank Account'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedMethodType = value!;
                    _identifierController.clear();
                    _cardHolderController.clear();
                    _expiryController.clear();
                  });
                },
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _identifierController,
                label: _getIdentifierLabel(),
                hintText: _getIdentifierHint(),
                keyboardType:
                    _selectedMethodType == 'CREDIT_CARD' ||
                        _selectedMethodType == 'BANK_ACCOUNT'
                    ? TextInputType.number
                    : TextInputType.text,
              ),
              if (_selectedMethodType == 'CREDIT_CARD') ...[
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _cardHolderController,
                  label: 'Card Holder Name',
                  hintText: 'John Doe',
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _expiryController,
                  label: 'Expiry Date',
                  hintText: 'MM/YY',
                  keyboardType: TextInputType.datetime,
                ),
              ],
              const SizedBox(height: 16),
              CheckboxListTile(
                value: _isPrimary,
                onChanged: (value) {
                  setState(() {
                    _isPrimary = value ?? false;
                  });
                },
                title: const Text('Set as primary payment method'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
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
                      text: 'Add',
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
