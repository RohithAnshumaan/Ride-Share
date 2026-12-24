class ProfileResponse {
  final String userId;
  final String? firstName;
  final String? lastName;
  final String phoneNumber;
  final String? corporateEmail;
  final String? profileImageUrl;
  final String? dateOfBirth; // Format: YYYY-MM-DD
  final String? gender; // MALE, FEMALE, OTHER
  final bool? mobileVerified;
  final bool? emailVerified;
  final String accountStatus; // PENDING_EMAIL, ACTIVE, SUSPENDED, etc.
  final bool isDriver;
  final bool isRider;
  final bool canAccessRideFeatures;
  final bool hasWallet;
  final String? walletId;
  final double? walletBalance;
  final String createdAt; // ISO 8601 format
  final String updatedAt; // ISO 8601 format
  final RiderProfileResponse? riderProfile;
  final DriverProfileResponse? driverProfile;

  ProfileResponse({
    required this.userId,
    this.firstName,
    this.lastName,
    required this.phoneNumber,
    this.corporateEmail,
    this.profileImageUrl,
    this.dateOfBirth,
    this.gender,
    this.mobileVerified,
    this.emailVerified,
    required this.accountStatus,
    required this.isDriver,
    required this.isRider,
    required this.canAccessRideFeatures,
    required this.hasWallet,
    this.walletId,
    this.walletBalance,
    required this.createdAt,
    required this.updatedAt,
    this.riderProfile,
    this.driverProfile,
  });

  factory ProfileResponse.fromJson(Map<String, dynamic> json) {
    return ProfileResponse(
      userId: json['userId'] as String,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      phoneNumber: json['phoneNumber'] as String,
      corporateEmail: json['corporateEmail'] as String?,
      profileImageUrl: json['profileImageUrl'] as String?,
      dateOfBirth: json['dateOfBirth'] as String?,
      gender: json['gender'] as String?,
      mobileVerified: json['mobileVerified'] as bool?,
      emailVerified: json['emailVerified'] as bool?,
      accountStatus: json['accountStatus'] as String,
      isDriver: json['driver'] as bool? ?? json['isDriver'] as bool? ?? false,
      isRider: json['rider'] as bool? ?? json['isRider'] as bool? ?? false,
      canAccessRideFeatures: json['canAccessRideFeatures'] as bool,
      hasWallet: json['hasWallet'] as bool,
      walletId: json['walletId'] as String?,
      walletBalance: json['walletBalance'] != null
          ? (json['walletBalance'] as num).toDouble()
          : null,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
      riderProfile: json['riderProfile'] != null
          ? RiderProfileResponse.fromJson(
              json['riderProfile'] as Map<String, dynamic>,
            )
          : null,
      driverProfile: json['driverProfile'] != null
          ? DriverProfileResponse.fromJson(
              json['driverProfile'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'phoneNumber': phoneNumber,
      'corporateEmail': corporateEmail,
      'profileImageUrl': profileImageUrl,
      'dateOfBirth': dateOfBirth,
      'gender': gender,
      'mobileVerified': mobileVerified,
      'emailVerified': emailVerified,
      'accountStatus': accountStatus,
      'driver': isDriver,
      'rider': isRider,
      'canAccessRideFeatures': canAccessRideFeatures,
      'hasWallet': hasWallet,
      'walletId': walletId,
      'walletBalance': walletBalance,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'riderProfile': riderProfile?.toJson(),
      'driverProfile': driverProfile?.toJson(),
    };
  }
}

class UserProfileResponse {
  final String userId;
  final String firstName;
  final String lastName;
  final String dateOfBirth;
  final String gender;
  final String? phoneNumber;
  final String? email;

  UserProfileResponse({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.gender,
    this.phoneNumber,
    this.email,
  });

  factory UserProfileResponse.fromJson(Map<String, dynamic> json) {
    return UserProfileResponse(
      userId: json['userId'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      dateOfBirth: json['dateOfBirth'] as String,
      gender: json['gender'] as String,
      phoneNumber: json['phoneNumber'] as String?,
      email: json['email'] as String?,
    );
  }
}

class RiderProfileResponse {
  final String riderId;
  final String genderPreference;
  final List<String> vehicleTypePreferences;
  final List<String> favoriteDrivers;
  final RoutePreferences? routePreferences;
  final bool hasGenderPreference;
  final String createdAt;
  final String updatedAt;

  RiderProfileResponse({
    required this.riderId,
    required this.genderPreference,
    required this.vehicleTypePreferences,
    required this.favoriteDrivers,
    this.routePreferences,
    required this.hasGenderPreference,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RiderProfileResponse.fromJson(Map<String, dynamic> json) {
    return RiderProfileResponse(
      riderId: json['riderId'] as String,
      genderPreference: json['genderPreference'] as String,
      vehicleTypePreferences: List<String>.from(
        json['vehicleTypePreferences'] as List,
      ),
      favoriteDrivers: List<String>.from(json['favoriteDrivers'] as List),
      routePreferences: json['routePreferences'] != null
          ? RoutePreferences.fromJson(
              json['routePreferences'] as Map<String, dynamic>,
            )
          : null,
      hasGenderPreference: json['hasGenderPreference'] as bool,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'riderId': riderId,
      'genderPreference': genderPreference,
      'vehicleTypePreferences': vehicleTypePreferences,
      'favoriteDrivers': favoriteDrivers,
      'routePreferences': routePreferences?.toJson(),
      'hasGenderPreference': hasGenderPreference,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}

class RoutePreferences {
  final double startLatitude;
  final double startLongitude;
  final String startAddress;
  final double endLatitude;
  final double endLongitude;
  final String endAddress;
  final List<String> preferredStartTimes;
  final bool active;

  RoutePreferences({
    required this.startLatitude,
    required this.startLongitude,
    required this.startAddress,
    required this.endLatitude,
    required this.endLongitude,
    required this.endAddress,
    required this.preferredStartTimes,
    required this.active,
  });

  factory RoutePreferences.fromJson(Map<String, dynamic> json) {
    return RoutePreferences(
      startLatitude: (json['startLatitude'] as num).toDouble(),
      startLongitude: (json['startLongitude'] as num).toDouble(),
      startAddress: json['startAddress'] as String,
      endLatitude: (json['endLatitude'] as num).toDouble(),
      endLongitude: (json['endLongitude'] as num).toDouble(),
      endAddress: json['endAddress'] as String,
      preferredStartTimes: List<String>.from(
        json['preferredStartTimes'] as List,
      ),
      active: json['active'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startLatitude': startLatitude,
      'startLongitude': startLongitude,
      'startAddress': startAddress,
      'endLatitude': endLatitude,
      'endLongitude': endLongitude,
      'endAddress': endAddress,
      'preferredStartTimes': preferredStartTimes,
      'active': active,
    };
  }
}

class DriverProfileResponse {
  final String driverId;
  final String licenseNumber;
  final String licenseExpiry;
  final bool licenseVerified;
  final int maxDetourDistance;
  final String vehicleType;
  final String vehicleMake;
  final String vehicleModel;
  final int vehicleYear;
  final String licensePlate;
  final int vehicleCapacity;
  final String fuelType;
  final RoutePreferences? routePreferences;
  final String createdAt;
  final String updatedAt;

  DriverProfileResponse({
    required this.driverId,
    required this.licenseNumber,
    required this.licenseExpiry,
    required this.licenseVerified,
    required this.maxDetourDistance,
    required this.vehicleType,
    required this.vehicleMake,
    required this.vehicleModel,
    required this.vehicleYear,
    required this.licensePlate,
    required this.vehicleCapacity,
    required this.fuelType,
    this.routePreferences,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DriverProfileResponse.fromJson(Map<String, dynamic> json) {
    return DriverProfileResponse(
      driverId: json['driverId'] as String,
      licenseNumber: json['licenseNumber'] as String,
      licenseExpiry: json['licenseExpiry'] as String,
      licenseVerified: json['licenseVerified'] as bool,
      maxDetourDistance: json['maxDetourDistance'] as int,
      vehicleType: json['vehicleType'] as String,
      vehicleMake: json['vehicleMake'] as String,
      vehicleModel: json['vehicleModel'] as String,
      vehicleYear: json['vehicleYear'] as int,
      licensePlate: json['licensePlate'] as String,
      vehicleCapacity: json['vehicleCapacity'] as int,
      fuelType: json['fuelType'] as String,
      routePreferences: json['routePreferences'] != null
          ? RoutePreferences.fromJson(
              json['routePreferences'] as Map<String, dynamic>,
            )
          : null,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'driverId': driverId,
      'licenseNumber': licenseNumber,
      'licenseExpiry': licenseExpiry,
      'licenseVerified': licenseVerified,
      'maxDetourDistance': maxDetourDistance,
      'vehicleType': vehicleType,
      'vehicleMake': vehicleMake,
      'vehicleModel': vehicleModel,
      'vehicleYear': vehicleYear,
      'licensePlate': licensePlate,
      'vehicleCapacity': vehicleCapacity,
      'fuelType': fuelType,
      'routePreferences': routePreferences?.toJson(),
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}
