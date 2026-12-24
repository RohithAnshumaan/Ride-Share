import 'package:flutter/material.dart';
import 'package:ride_share/features/onboarding/corporate_email_registration.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/auth/verification_code_input.dart';
import 'package:ride_share/common/services/auth_service.dart';
import 'package:ride_share/features/home/main_navigation.dart';

enum OTPFlow { login, registration }

class OTPVerificationPage extends StatefulWidget {
  final String userId;
  final String phoneNumber;
  final String expiresAt;
  final OTPFlow flow;

  const OTPVerificationPage({
    super.key,
    required this.userId,
    required this.phoneNumber,
    required this.expiresAt,
    this.flow = OTPFlow.registration,
  });

  @override
  State<OTPVerificationPage> createState() => _OTPVerificationPageState();
}

class _OTPVerificationPageState extends State<OTPVerificationPage> {
  final AuthService _authService = AuthService();
  String _otpCode = '';
  bool _isLoading = false;
  String? _errorMessage;

  String _extractErrorMessage(String error) {
    // Try to extract the error message from server response
    if (error.contains('Invalid OTP') || error.contains('incorrect')) {
      return 'Invalid verification code. Please try again.';
    }
    if (error.contains('expired') || error.contains('OTP has expired')) {
      return 'Verification code has expired. Please request a new one.';
    }
    if (error.contains('INVALID_INPUT')) {
      return 'Invalid verification code format';
    }
    if (error.contains('Network error')) {
      return 'Network error. Please check your connection.';
    }
    // Generic fallback for other errors
    final cleanError = error.replaceAll('Exception: ', '');
    if (cleanError.length > 100) {
      return 'Verification failed. Please try again.';
    }
    return cleanError;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth < 400 ? 12.0 : 16.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height - 150,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/logo.png',
                      height: 180,
                      width: 300,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const Text(
                    'Enter Verification Code',
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      'We sent a 6-digit code to ${widget.phoneNumber}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black45,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AuthCard(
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
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.red.shade700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      const Text(
                        'Verification Code',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),
                      VerificationCodeInput(
                        length: 6,
                        onCodeChanged: (code) {
                          setState(() {
                            _otpCode = code;
                          });
                        },
                        onCodeCompleted: (code) {
                          setState(() {
                            _otpCode = code;
                          });
                          _verifyOTP();
                        },
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 56,
                        child: _isLoading
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF2563EB),
                                ),
                              )
                            : AuthButton(
                                text: 'Verify',
                                onPressed: _otpCode.length == 6
                                    ? _verifyOTP
                                    : () {},
                              ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            debugPrint('Resend OTP to ${widget.phoneNumber}');
                            // TODO: Implement resend OTP logic
                          },
                          child: const Text(
                            'Resend Code',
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
      ),
    );
  }

  void _verifyOTP() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = widget.flow == OTPFlow.registration
          ? await _authService.verifyMobileOTP(widget.phoneNumber, _otpCode)
          : await _authService.verifyLoginOTP(widget.phoneNumber, _otpCode);

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        debugPrint('OTP Verified - Access Token stored');
        debugPrint('Profile Complete: ${response.profileComplete}');

        // Navigate based on profile completion status
        if (response.profileComplete) {
          // User has completed profile, go to main app
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const MainNavigation()),
            (route) => false,
          );
        } else {
          // New user or incomplete profile, continue onboarding
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const CorporateEmailRegistrationPage(),
            ),
          );
        }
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
}
