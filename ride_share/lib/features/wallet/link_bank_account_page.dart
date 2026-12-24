import 'package:flutter/material.dart';
import 'package:ride_share/common/services/wallet_service.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/auth/auth_text_field.dart';

class LinkBankAccountPage extends StatefulWidget {
  const LinkBankAccountPage({super.key});

  @override
  State<LinkBankAccountPage> createState() => _LinkBankAccountPageState();
}

class _LinkBankAccountPageState extends State<LinkBankAccountPage> {
  final WalletService _walletService = WalletService();
  final TextEditingController _accountNumberController =
      TextEditingController();
  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _ifscCodeController = TextEditingController();
  bool _isLinking = false;

  @override
  void dispose() {
    _accountNumberController.dispose();
    _bankNameController.dispose();
    _ifscCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleLink() async {
    if (_accountNumberController.text.trim().isEmpty ||
        _bankNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter account number and bank name'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLinking = true;
    });

    try {
      await _walletService.linkBankAccount(
        accountNumber: _accountNumberController.text.trim(),
        bankName: _bankNameController.text.trim(),
        ifscCode: _ifscCodeController.text.trim().isEmpty
            ? null
            : _ifscCodeController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bank account linked successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(true);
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
    } finally {
      if (mounted) {
        setState(() {
          _isLinking = false;
        });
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
        title: const Text(
          'Link Bank Account',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AuthCard(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange.shade700,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Link your bank account to withdraw driver earnings or receive QR code payments. Your account information is securely encrypted.',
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
          AuthCard(
            children: [
              const Text(
                'Bank Account Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 20),
              AuthTextField(
                controller: _bankNameController,
                label: 'Bank Name',
                hintText: 'State Bank of India',
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _accountNumberController,
                label: 'Account Number',
                hintText: '1234567890',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _ifscCodeController,
                label: 'IFSC Code (Optional)',
                hintText: 'SBIN0001234',
              ),
              const SizedBox(height: 8),
              Text(
                'Required for Indian banks. Format: SBIN0001234',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AuthCard(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.verified_user,
                    color: Colors.green.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Your data is encrypted and secure',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.blue.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Enable quick withdrawals',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.qr_code_scanner,
                    color: Colors.purple.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Accept QR code payments',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          AuthButton(
            text: 'Link Bank Account',
            onPressed: _handleLink,
            isLoading: _isLinking,
          ),
        ],
      ),
    );
  }
}
