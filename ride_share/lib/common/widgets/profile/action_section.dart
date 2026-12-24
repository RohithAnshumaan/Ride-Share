import 'package:flutter/material.dart';
import 'package:ride_share/common/widgets/profile/action_item.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';

class ActionSection extends StatelessWidget {
  final VoidCallback onEditProfile;
  final VoidCallback onSafetyEmergency;
  final VoidCallback onVehicleDetails;
  final VoidCallback onNotifications;
  final VoidCallback onLogout;
  final bool showSafetyEmergency;
  final bool showVehicleDetails;

  const ActionSection({
    super.key,
    required this.onEditProfile,
    required this.onSafetyEmergency,
    required this.onVehicleDetails,
    required this.onNotifications,
    required this.onLogout,
    this.showSafetyEmergency = true,
    this.showVehicleDetails = true,
  });

  // Convenience constructor for Rider profile (shows safety & emergency, hides vehicle details)
  factory ActionSection.rider({
    required VoidCallback onEditProfile,
    required VoidCallback onSafetyEmergency,
    required VoidCallback onNotifications,
    required VoidCallback onLogout,
  }) {
    return ActionSection(
      onEditProfile: onEditProfile,
      onSafetyEmergency: onSafetyEmergency,
      onVehicleDetails: () {}, // Empty callback since it won't be shown
      onNotifications: onNotifications,
      onLogout: onLogout,
      showSafetyEmergency: true,
      showVehicleDetails: false,
    );
  }

  // Convenience constructor for Driver profile (shows vehicle details, hides safety & emergency)
  factory ActionSection.driver({
    required VoidCallback onEditProfile,
    required VoidCallback onVehicleDetails,
    required VoidCallback onNotifications,
    required VoidCallback onLogout,
  }) {
    return ActionSection(
      onEditProfile: onEditProfile,
      onSafetyEmergency: () {}, // Empty callback since it won't be shown
      onVehicleDetails: onVehicleDetails,
      onNotifications: onNotifications,
      onLogout: onLogout,
      showSafetyEmergency: false,
      showVehicleDetails: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Use the same color as AuthButton's default primary color
    const authButtonPrimaryColor = Color(0xFF2563EB);
    final List<Widget> actionItems = [];

    // Always show Edit Profile
    actionItems.addAll([
      ActionItem(
        icon: Icons.edit,
        title: 'Edit Profile',
        onTap: onEditProfile,
        iconColor: authButtonPrimaryColor,
      ),
      const SizedBox(height: 12),
    ]);

    // Conditionally show Safety & Emergency
    if (showSafetyEmergency) {
      actionItems.addAll([
        ActionItem(
          icon: Icons.shield,
          title: 'Safety & Emergency',
          onTap: onSafetyEmergency,
          iconColor: authButtonPrimaryColor,
        ),
        const SizedBox(height: 12),
      ]);
    }

    // Conditionally show Vehicle Details
    if (showVehicleDetails) {
      actionItems.addAll([
        ActionItem(
          icon: Icons.drive_eta,
          title: 'Vehicle Details',
          onTap: onVehicleDetails,
          iconColor: authButtonPrimaryColor,
        ),
        const SizedBox(height: 12),
      ]);
    }

    // Always show Notifications and Logout
    actionItems.addAll([
      ActionItem(
        icon: Icons.notifications,
        title: 'Notifications',
        onTap: onNotifications,
        iconColor: authButtonPrimaryColor,
      ),
      const SizedBox(height: 12),
      ActionItem(
        icon: Icons.logout,
        title: 'Log Out',
        onTap: onLogout,
        isLogout: true,
      ),
    ]);

    return AuthCard(children: actionItems);
  }
}
