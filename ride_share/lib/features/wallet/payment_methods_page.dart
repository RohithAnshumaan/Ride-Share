import 'package:flutter/material.dart';
import 'package:ride_share/common/models/wallet_models.dart';
import 'package:ride_share/common/services/wallet_service.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/wallet/add_payment_method_dialog.dart';
import 'package:ride_share/features/wallet/wallet_page.dart';

class PaymentMethodsPage extends StatefulWidget {
  const PaymentMethodsPage({super.key});

  @override
  State<PaymentMethodsPage> createState() => _PaymentMethodsPageState();
}

class _PaymentMethodsPageState extends State<PaymentMethodsPage> {
  final WalletService _walletService = WalletService();
  WalletResponse? _wallet;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final wallet = await _walletService.getWalletStatus();
      setState(() {
        _wallet = wallet;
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

  void _showAddPaymentMethodDialog() {
    showDialog(
      context: context,
      builder: (context) => AddPaymentMethodDialog(
        onSave: (methodType, identifier, isPrimary, metadata) async {
          try {
            await _walletService.addPaymentMethod(
              methodType: methodType,
              identifier: identifier,
              isPrimary: isPrimary,
              metadata: metadata,
            );

            if (mounted) {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Payment method added successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _loadWallet();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text(
          'Payment Methods',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddPaymentMethodDialog,
            tooltip: 'Add Payment Method',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2563EB)),
            )
          : RefreshIndicator(
              onRefresh: _loadWallet,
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
                              'Add and manage your payment methods. You can use credit cards, UPI, or bank accounts for wallet transactions.',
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
                  if (_wallet?.paymentMethods.isEmpty ?? true)
                    _buildEmptyState()
                  else
                    ...(_wallet!.paymentMethods.map(
                      (method) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PaymentMethodCard(method: method),
                      ),
                    )),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return AuthCard(
      children: [
        Icon(Icons.credit_card_outlined, size: 64, color: Colors.grey.shade400),
        const SizedBox(height: 16),
        Text(
          'No Payment Methods',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Add a payment method to start using your wallet',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 24),
        AuthButton(
          text: 'Add Payment Method',
          onPressed: _showAddPaymentMethodDialog,
        ),
      ],
    );
  }
}
