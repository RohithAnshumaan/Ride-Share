import 'package:flutter/material.dart';
import 'package:ride_share/common/models/wallet_models.dart';
import 'package:ride_share/common/services/wallet_service.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/common/custom_snackbar.dart';
import 'package:ride_share/common/widgets/common/loading_indicator.dart';
import 'package:ride_share/features/wallet/payment_methods_page.dart';
import 'package:ride_share/features/wallet/auto_reload_settings_page.dart';
import 'package:ride_share/features/wallet/link_bank_account_page.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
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
        CustomSnackbar.showError(
          context,
          e.toString().replaceAll('Exception: ', ''),
        );
      }
    }
  }

  void _navigateToPaymentMethods() async {
    final result = await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const PaymentMethodsPage()));
    if (result == true) {
      _loadWallet();
    }
  }

  void _navigateToAutoReload() async {
    if (_wallet == null) return;
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AutoReloadSettingsPage(wallet: _wallet!),
      ),
    );
    if (result == true) {
      _loadWallet();
    }
  }

  void _navigateToLinkBank() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const LinkBankAccountPage()),
    );
    if (result == true) {
      _loadWallet();
    }
  }

  void _showDepositDialog() {
    final TextEditingController amountController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Deposit Funds'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '₹',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text);
              if (amount == null || amount <= 0) {
                CustomSnackbar.showError(
                  context,
                  'Please enter a valid amount',
                );
                return;
              }

              Navigator.of(dialogContext).pop();

              // Show loading - use root navigator
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (loadingContext) =>
                    const Center(child: LoadingIndicator()),
              );

              try {
                await _walletService.depositFunds(
                  amount: amount,
                  description: descriptionController.text.isEmpty
                      ? null
                      : descriptionController.text,
                );

                if (mounted) {
                  Navigator.of(
                    context,
                    rootNavigator: true,
                  ).pop(); // Close loading
                  CustomSnackbar.showSuccess(
                    context,
                    'Successfully deposited ₹${amount.toStringAsFixed(2)}',
                  );
                  _loadWallet(); // Reload wallet balance
                }
              } catch (e) {
                if (mounted) {
                  Navigator.of(
                    context,
                    rootNavigator: true,
                  ).pop(); // Close loading
                  CustomSnackbar.showError(
                    context,
                    e.toString().replaceAll('Exception: ', ''),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
            ),
            child: const Text('Deposit'),
          ),
        ],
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
          'Wallet',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: LoadingIndicator(color: const Color(0xFF2563EB)),
            )
          : RefreshIndicator(
              onRefresh: _loadWallet,
              color: const Color(0xFF2563EB),
              child: _wallet == null
                  ? _buildErrorState()
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _buildBalanceCard(),
                        const SizedBox(height: 16),
                        _buildQuickActions(),
                        const SizedBox(height: 24),
                        _buildPaymentMethodsSection(),
                        const SizedBox(height: 16),
                        _buildAutoReloadStatus(),
                        if (!_wallet!.bankLinked) ...[
                          const SizedBox(height: 16),
                          _buildBankLinkPrompt(),
                        ],
                      ],
                    ),
            ),
    );
  }

  Widget _buildBalanceCard() {
    return AuthCard(
      children: [
        const Icon(
          Icons.account_balance_wallet,
          size: 48,
          color: Color(0xFF2563EB),
        ),
        const SizedBox(height: 16),
        Text(
          '₹${_wallet!.balance.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Available Balance',
          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                icon: Icons.add_circle,
                label: 'Deposit\nFunds',
                color: const Color(0xFF2563EB),
                onTap: _showDepositDialog,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                icon: Icons.payment,
                label: 'Payment\nMethods',
                color: Colors.blue,
                onTap: _navigateToPaymentMethods,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                icon: Icons.autorenew,
                label: 'Auto-Reload\nSettings',
                color: Colors.green,
                onTap: _navigateToAutoReload,
              ),
            ),
          ],
        ),
        if (!_wallet!.bankLinked) ...[
          const SizedBox(height: 12),
          _buildActionButton(
            icon: Icons.account_balance,
            label: 'Link Bank Account',
            color: Colors.orange,
            onTap: _navigateToLinkBank,
          ),
        ],
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Payment Methods',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            TextButton(
              onPressed: _navigateToPaymentMethods,
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_wallet!.paymentMethods.isEmpty)
          AuthCard(
            children: [
              Icon(
                Icons.credit_card_outlined,
                size: 48,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              Text(
                'No payment methods added',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
            ],
          )
        else
          ...(_wallet!.paymentMethods
              .take(2)
              .map(
                (method) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PaymentMethodCard(method: method),
                ),
              )),
      ],
    );
  }

  Widget _buildAutoReloadStatus() {
    return AuthCard(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _wallet!.autoReloadEnabled
                    ? Colors.green.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.autorenew,
                color: _wallet!.autoReloadEnabled ? Colors.green : Colors.grey,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Auto-Reload',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _wallet!.autoReloadEnabled
                        ? 'Active - Reloads ₹${_wallet!.autoReloadAmount?.toStringAsFixed(0)} when below ₹${_wallet!.autoReloadThreshold?.toStringAsFixed(0)}'
                        : 'Not configured',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBankLinkPrompt() {
    return AuthCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: Colors.orange.shade700, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Link Your Bank Account',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Enable withdrawals and QR payments',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _navigateToLinkBank,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                      ),
                      child: const Text('Link Now'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AuthCard(
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'Unable to load wallet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please try again',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
          ],
        ),
      ],
    );
  }
}

class PaymentMethodCard extends StatelessWidget {
  final PaymentMethod method;

  const PaymentMethodCard({super.key, required this.method});

  IconData _getMethodIcon() {
    switch (method.methodType) {
      case 'CREDIT_CARD':
        return Icons.credit_card;
      case 'UPI':
        return Icons.qr_code;
      case 'BANK_ACCOUNT':
        return Icons.account_balance;
      default:
        return Icons.payment;
    }
  }

  String _getMethodLabel() {
    switch (method.methodType) {
      case 'CREDIT_CARD':
        return 'Credit Card';
      case 'UPI':
        return 'UPI';
      case 'BANK_ACCOUNT':
        return 'Bank Account';
      default:
        return method.methodType;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _getMethodIcon(),
                color: const Color(0xFF2563EB),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        _getMethodLabel(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      if (method.isPrimary) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'PRIMARY',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    method.maskedIdentifier,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
