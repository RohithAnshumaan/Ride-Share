import 'package:flutter/material.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';

class ProfileHeader extends StatelessWidget {
  final String name;
  final bool isVerified;
  final String? profileImageUrl;

  const ProfileHeader({
    super.key,
    required this.name,
    required this.isVerified,
    this.profileImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      padding: const EdgeInsets.all(24),
      children: [
        // Profile Picture
        CircleAvatar(
          radius: 40,
          backgroundColor: Colors.grey.shade200,
          backgroundImage: profileImageUrl != null
              ? NetworkImage(profileImageUrl!)
              : null,
          child: profileImageUrl == null
              ? Icon(Icons.person, size: 40, color: Colors.grey.shade400)
              : null,
        ),
        const SizedBox(height: 16),

        // Name
        Center(
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Verified badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: isVerified ? Colors.green[50] : Colors.red[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isVerified ? Icons.verified : Icons.cancel,
                  size: 16,
                  color: isVerified ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 6),
                Text(
                  isVerified ? 'Verified' : 'Not Verified',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isVerified ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
