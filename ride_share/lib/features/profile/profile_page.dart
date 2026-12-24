import 'package:flutter/material.dart';
import 'package:ride_share/common/widgets/profile/action_section.dart';
import 'package:ride_share/common/widgets/profile/personal_info_section.dart';
import 'package:ride_share/common/widgets/profile/profile_header.dart';
import 'package:ride_share/features/onboarding/login_page.dart';
import 'package:ride_share/features/profile/safety_emergency_page.dart';
import 'package:ride_share/common/services/auth_service.dart';
import 'package:ride_share/common/services/profile_service.dart';
import 'package:ride_share/common/models/profile_models.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();

  bool _isLoading = true;
  ProfileResponse? _profileData;

  @override
  void initState() {
    super.initState();
    _printAccessToken();
    _loadProfileData();
  }

  Future<void> _printAccessToken() async {
    final accessToken = await _authService.getAccessToken();
    // ignore: avoid_print
    print('PROFILE PAGE ACCESS TOKEN: ' + (accessToken ?? 'null'));
  }

  Future<void> _loadProfileData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      debugPrint('Loading profile data...');
      final profile = await _profileService.getProfile();
      debugPrint(
        'Profile loaded successfully: ${profile.firstName} ${profile.lastName}',
      );
      setState(() {
        _profileData = profile;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading profile: $e');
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

  String _getFullName() {
    if (_profileData == null) return 'User';
    final firstName = _profileData!.firstName ?? '';
    final lastName = _profileData!.lastName ?? '';
    if (firstName.isEmpty && lastName.isEmpty) return 'User';
    return '$firstName $lastName'.trim();
  }

  bool _isVerified() {
    if (_profileData == null) return false;
    return (_profileData!.mobileVerified ?? false) &&
        (_profileData!.emailVerified ?? false);
  }

  String _getMemberSince() {
    if (_profileData?.createdAt == null) return 'Unknown';
    try {
      final date = DateTime.parse(_profileData!.createdAt);
      final months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];
      return '${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return 'Unknown';
    }
  }

  void _handleEditProfile() {
    // TODO: Implement edit profile functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Edit profile feature coming soon'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  void _handleSafetyEmergency() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const SafetyEmergencyPage()),
    );
  }

  void _handleLogout() async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF2563EB)),
      ),
    );

    try {
      await _authService.logoutUser();

      if (mounted) {
        // Close loading dialog - use root navigator
        Navigator.of(context, rootNavigator: true).pop();

        // Navigate to login and clear stack - use root navigator
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        // Close loading dialog - use root navigator
        Navigator.of(context, rootNavigator: true).pop();

        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Logout failed: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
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
          'Profile',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProfileData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2563EB)),
            )
          : RefreshIndicator(
              onRefresh: _loadProfileData,
              color: const Color(0xFF2563EB),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Profile Header Section
                      ProfileHeader(
                        name: _getFullName(),
                        isVerified: _isVerified(),
                        profileImageUrl: _profileData?.profileImageUrl,
                      ),

                      const SizedBox(height: 16),

                      // Personal Information Section
                      PersonalInfoSection(
                        phone: _profileData?.phoneNumber ?? 'Not set',
                        email: _profileData?.corporateEmail ?? 'Not set',
                        memberSince: _getMemberSince(),
                      ),

                      const SizedBox(height: 16),

                      // Action Items Section
                      ActionSection.rider(
                        onEditProfile: _handleEditProfile,
                        onSafetyEmergency: _handleSafetyEmergency,
                        onLogout: _handleLogout,
                        onNotifications: () {
                          // TODO: Implement notifications action
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Notifications feature coming soon',
                              ),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
