import 'package:flutter/material.dart';
import 'package:ride_share/features/onboarding/basic_profile_form.dart';
import 'package:ride_share/features/onboarding/corporate_email_registration.dart';
import 'package:ride_share/common/widgets/auth/auth_header.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/verification_code_input.dart';
import 'package:ride_share/common/widgets/auth/resend_code_link.dart';
import 'package:ride_share/common/services/auth_service.dart';

class EmailVerificationPage extends StatefulWidget {
  const EmailVerificationPage({super.key});

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  final AuthService _authService = AuthService();
  String _currentCode = '';
  bool _isLoading = false;

  void _onCodeChanged(String code) {
    setState(() {
      _currentCode = code;
    });
  }

  void _onCodeCompleted(String code) {
    setState(() {
      _currentCode = code;
    });
    _onSubmit();
  }

  void _onResendCode() async {
    try {
      final response = await _authService.resendEmailOTP();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final errorMessage = e.toString().replaceAll('Exception: ', '');

        // If no active verification, redirect to corporate email page
        if (errorMessage.contains('No active email verification')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$errorMessage. Please enter your email again.'),
              backgroundColor: Colors.orange,
            ),
          );

          // Wait a bit for user to read the message, then navigate
          await Future.delayed(const Duration(seconds: 2));

          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => const CorporateEmailRegistrationPage(),
              ),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _onSubmit() async {
    if (_currentCode.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the complete verification code'),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await _authService.verifyEmailOTP(_currentCode);

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.verified
                  ? 'Email verified successfully!'
                  : 'Verification failed',
            ),
            backgroundColor: response.verified ? Colors.green : Colors.red,
          ),
        );

        // Navigate to basic profile form only if verified
        if (response.verified) {
          // Refresh token to get updated JWT with emailVerified: true
          try {
            await _authService.refreshAccessToken();
            debugPrint('Token refreshed successfully after email verification');
          } catch (e) {
            debugPrint('Failed to refresh token: $e');
            // Continue anyway as the backend should handle this
          }

          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const BasicProfileForm()),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        final errorMessage = e.toString().replaceAll('Exception: ', '');

        // If no active verification, redirect to corporate email page
        if (errorMessage.contains('No active email verification')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$errorMessage. Please enter your email again.'),
              backgroundColor: Colors.orange,
            ),
          );

          // Wait a bit for user to read the message, then navigate
          await Future.delayed(const Duration(seconds: 2));

          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => const CorporateEmailRegistrationPage(),
              ),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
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
            const AuthHeader(
              title: 'Verification Code',
              subtitle:
                  'We’ve sent a 6-digit verification code to your corporate email.\n Please enter it below to verify.',
              subtitlePadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 16),
            AuthCard(
              children: [
                ResendCodeLink(onResend: _onResendCode),
                const SizedBox(height: 16),
                VerificationCodeInput(
                  length: 6,
                  onCodeChanged: _onCodeChanged,
                  onCodeCompleted: _onCodeCompleted,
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
                          text: 'Submit',
                          onPressed: _currentCode.length == 6
                              ? _onSubmit
                              : () {},
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
