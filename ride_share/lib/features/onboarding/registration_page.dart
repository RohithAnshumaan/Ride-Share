import 'package:flutter/material.dart';
import 'package:ride_share/features/onboarding/otp_verification_page.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_text_field.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/services/auth_service.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  late TextEditingController phoneController;
  late TextEditingController firstNameController;
  late TextEditingController lastNameController;
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    phoneController = TextEditingController();
    firstNameController = TextEditingController();
    lastNameController = TextEditingController();
  }

  @override
  void dispose() {
    phoneController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    super.dispose();
  }

  bool _isValidPhoneNumber(String phone) {
    // Basic phone number validation
    final phoneRegex = RegExp(r'^\+?[\d\s\-()]{10,}$');
    return phoneRegex.hasMatch(phone.replaceAll(' ', ''));
  }

  String _extractErrorMessage(String error) {
    // Try to extract the error message from server response
    if (error.contains('Phone number already registered') ||
        error.contains('already exists')) {
      return 'This phone number is already registered. Please login instead.';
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
    final firstName = firstNameController.text.trim();
    final lastName = lastNameController.text.trim();

    if (firstName.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your first name';
      });
      return;
    }

    if (lastName.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your last name';
      });
      return;
    }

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
      final response = await _authService.registerUser(
        phoneNumber,
        firstName,
        lastName,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => OTPVerificationPage(
              userId: response.userId,
              phoneNumber: phoneNumber,
              expiresAt: response.expiresAt,
              flow: OTPFlow.registration,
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset('assets/logo.png', height: 100, width: 100),
                const SizedBox(height: 12),
                const Text(
                  'Create your account',
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                AuthCard(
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
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    AuthTextField(
                      label: 'First Name',
                      hintText: 'Enter your first name',
                      keyboardType: TextInputType.name,
                      controller: firstNameController,
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      label: 'Last Name',
                      hintText: 'Enter your last name',
                      keyboardType: TextInputType.name,
                      controller: lastNameController,
                    ),
                    const SizedBox(height: 16),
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
                              child: CircularProgressIndicator(
                                color: Color(0xFF2563EB),
                              ),
                            )
                          : AuthButton(
                              text: 'Get OTP',
                              onPressed: _handleGetOTP,
                            ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text(
                          'Back to Login',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF2563EB),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
