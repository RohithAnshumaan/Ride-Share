import 'package:flutter/material.dart';
import 'package:ride_share/common/models/wallet_models.dart';
import 'package:ride_share/common/services/wallet_service.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/auth/auth_text_field.dart';

class AutoReloadSettingsPage extends StatefulWidget {
  final WalletResponse wallet;

  const AutoReloadSettingsPage({super.key, required this.wallet});

  @override
  State<AutoReloadSettingsPage> createState() => _AutoReloadSettingsPageState();
}

class _AutoReloadSettingsPageState extends State<AutoReloadSettingsPage> {
  final WalletService _walletService = WalletService();
  final TextEditingController _thresholdController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  bool _isEnabled = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isEnabled = widget.wallet.autoReloadEnabled;
    if (_isEnabled) {
      _thresholdController.text =
          widget.wallet.autoReloadThreshold?.toStringAsFixed(0) ?? '';
      _amountController.text =
          widget.wallet.autoReloadAmount?.toStringAsFixed(0) ?? '';
    }
  }

  @override
  void dispose() {
    _thresholdController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isEnabled) {
      if (_thresholdController.text.trim().isEmpty ||
          _amountController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter both threshold and reload amount'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final threshold = double.tryParse(_thresholdController.text.trim());
      final amount = double.tryParse(_amountController.text.trim());

      if (threshold == null || amount == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter valid amounts'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (threshold <= 0 || amount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Amounts must be greater than zero'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await _walletService.configureAutoReload(
        enabled: _isEnabled,
        threshold: _isEnabled
            ? double.parse(_thresholdController.text.trim())
            : null,
        amount: _isEnabled ? double.parse(_amountController.text.trim()) : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEnabled
                  ? 'Auto-reload enabled successfully'
                  : 'Auto-reload disabled successfully',
            ),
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
          _isSaving = false;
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
          'Auto-Reload Settings',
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
                    color: Colors.green.shade700,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Auto-reload keeps your wallet topped up automatically when your balance gets low. Funds will be added from your primary payment method.',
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
              SwitchListTile(
                title: const Text(
                  'Enable Auto-Reload',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Automatically add funds when balance is low',
                ),
                value: _isEnabled,
                onChanged: (value) {
                  setState(() {
                    _isEnabled = value;
                  });
                },
                activeColor: const Color(0xFF2563EB),
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
          if (_isEnabled) ...[
            const SizedBox(height: 24),
            AuthCard(
              children: [
                const Text(
                  'Configuration',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _thresholdController,
                  label: 'Threshold Amount (₹)',
                  hintText: '50',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                Text(
                  'Auto-reload will trigger when balance falls below this amount',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _amountController,
                  label: 'Reload Amount (₹)',
                  hintText: '100',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                Text(
                  'Amount to add to wallet when auto-reload triggers',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: Colors.blue.shade700,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Example',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _thresholdController.text.trim().isNotEmpty &&
                                _amountController.text.trim().isNotEmpty
                            ? 'When balance < ₹${_thresholdController.text} → Add ₹${_amountController.text} → New balance = ₹${(double.tryParse(_thresholdController.text) ?? 0) < (double.tryParse(_amountController.text) ?? 0) ? (_amountController.text) : (double.tryParse(_thresholdController.text)! - 1 + double.tryParse(_amountController.text)!).toStringAsFixed(0)}'
                            : 'When balance < ₹50 → Add ₹100 → New balance ₹149',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          AuthButton(
            text: 'Save Settings',
            onPressed: _handleSave,
            isLoading: _isSaving,
          ),
        ],
      ),
    );
  }
}
