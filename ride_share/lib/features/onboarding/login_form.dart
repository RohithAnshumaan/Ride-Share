import 'package:flutter/material.dart';
import 'package:ride_share/features/onboarding/registration_page.dart';
import 'package:ride_share/features/onboarding/otp_verification_page.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_text_field.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/services/auth_service.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  late TextEditingController phoneController;
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    phoneController = TextEditingController();
  }

  @override
  void dispose() {
    phoneController.dispose();
    super.dispose();
  }

  bool _isValidPhoneNumber(String phone) {
    // Basic phone number validation
    final phoneRegex = RegExp(r'^\+?[\d\s\-()]{10,}$');
    return phoneRegex.hasMatch(phone.replaceAll(' ', ''));
  }

  String _extractErrorMessage(String error) {
    // Try to extract the error message from server response
    if (error.contains('Phone number not registered')) {
      return 'This phone number is not registered. Please sign up first.';
    }
    if (error.contains('INVALID_INPUT')) {
      return 'Invalid phone number format';
    }
    if (error.contains('Network error')) {
      return 'Network error. Please check your connection.';
    }
    // Generic fallback for other errors
    final cleanError = error.replaceAll('Exception: ', '');
    if (cleanError.length > 100) {
      return 'An error occurred. Please try again.';
    }
    return cleanError;
  }

  void _handleGetOTP() async {
    setState(() {
      _errorMessage = null;
    });

    final phoneNumber = phoneController.text.trim();

    if (phoneNumber.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your phone number';
      });
      return;
    }

    if (!_isValidPhoneNumber(phoneNumber)) {
      setState(() {
        _errorMessage = 'Please enter a valid phone number';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await _authService.loginUser(phoneNumber);

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => OTPVerificationPage(
              userId: response.userId,
              phoneNumber: phoneNumber,
              expiresAt: response.expiresAt,
              flow: OTPFlow.login,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = _extractErrorMessage(e.toString());
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      maxWidth: 500,
      children: [
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(
              _errorMessage!,
              style: TextStyle(fontSize: 14, color: Colors.red.shade700),
            ),
          ),
          const SizedBox(height: 16),
        ],
        AuthTextField(
          label: 'Phone Number',
          hintText: '+1234567890',
          keyboardType: TextInputType.phone,
          controller: phoneController,
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 56,
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF2563EB)),
                )
              : AuthButton(text: 'Get OTP', onPressed: _handleGetOTP),
        ),
        const SizedBox(height: 24),
        const Center(
          child: Text(
            "Don't have an account?",
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const RegistrationPage(),
                ),
              );
            },
            child: const Text(
              'Register',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF2563EB),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
