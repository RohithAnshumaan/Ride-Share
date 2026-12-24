class EmergencyContact {
  final String contactId;
  final String? userId;
  final String name;
  final String phoneNumber;
  final String relationship; // SPOUSE, PARENT, SIBLING, CHILD, FRIEND, OTHER
  final String createdAt;
  final String? updatedAt;
  final bool? primary;

  EmergencyContact({
    required this.contactId,
    this.userId,
    required this.name,
    required this.phoneNumber,
    required this.relationship,
    required this.createdAt,
    this.updatedAt,
    this.primary,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      contactId: json['contactId'] as String,
      userId: json['userId'] as String?,
      name: json['name'] as String,
      phoneNumber: json['phoneNumber'] as String,
      relationship: json['relationship'] as String,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String?,
      primary: json['primary'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contactId': contactId,
      if (userId != null) 'userId': userId,
      'name': name,
      'phoneNumber': phoneNumber,
      'relationship': relationship,
      'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (primary != null) 'primary': primary,
    };
  }
}

class FamilySharingContact {
  final String sharingId;
  final String? userId;
  final String name;
  final String phoneNumber;
  final String email;
  final bool receiveRideUpdates;
  final String createdAt;
  final String? updatedAt;

  FamilySharingContact({
    required this.sharingId,
    this.userId,
    required this.name,
    required this.phoneNumber,
    required this.email,
    required this.receiveRideUpdates,
    required this.createdAt,
    this.updatedAt,
  });

  factory FamilySharingContact.fromJson(Map<String, dynamic> json) {
    return FamilySharingContact(
      sharingId: json['sharingId'] as String,
      userId: json['userId'] as String?,
      name: json['name'] as String,
      phoneNumber: json['phoneNumber'] as String,
      email: json['email'] as String,
      receiveRideUpdates: json['receiveRideUpdates'] as bool,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sharingId': sharingId,
      if (userId != null) 'userId': userId,
      'name': name,
      'phoneNumber': phoneNumber,
      'email': email,
      'receiveRideUpdates': receiveRideUpdates,
      'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }
}

class SafetySettings {
  final String userId;
  final bool shareLocationEnabled;
  final bool emergencyAlertsEnabled;
  final bool rideTrackingEnabled;
  final String createdAt;
  final String updatedAt;

  SafetySettings({
    required this.userId,
    required this.shareLocationEnabled,
    required this.emergencyAlertsEnabled,
    required this.rideTrackingEnabled,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SafetySettings.fromJson(Map<String, dynamic> json) {
    return SafetySettings(
      userId: json['userId'] as String,
      shareLocationEnabled: json['shareLocationEnabled'] as bool,
      emergencyAlertsEnabled: json['emergencyAlertsEnabled'] as bool,
      rideTrackingEnabled: json['rideTrackingEnabled'] as bool,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'shareLocationEnabled': shareLocationEnabled,
      'emergencyAlertsEnabled': emergencyAlertsEnabled,
      'rideTrackingEnabled': rideTrackingEnabled,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}
