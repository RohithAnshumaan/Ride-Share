class RegisterResponse {
  final String userId;
  final bool otpSent;
  final String expiresAt;

  RegisterResponse({
    required this.userId,
    required this.otpSent,
    required this.expiresAt,
  });

  factory RegisterResponse.fromJson(Map<String, dynamic> json) {
    return RegisterResponse(
      userId: json['userId'] as String,
      otpSent: json['otpSent'] as bool,
      expiresAt: json['expiresAt'] as String,
    );
  }
}

class LoginResponse {
  final String userId;
  final bool otpSent;
  final String expiresAt;
  final String? maskedPhoneNumber;

  LoginResponse({
    required this.userId,
    required this.otpSent,
    required this.expiresAt,
    this.maskedPhoneNumber,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      userId: json['userId'] as String,
      otpSent: json['otpSent'] as bool,
      expiresAt: json['expiresAt'] as String,
      maskedPhoneNumber: json['maskedPhoneNumber'] as String?,
    );
  }
}

class VerifyOTPResponse {
  final String accessToken;
  final String refreshToken;
  final String userId;
  final bool mobileVerified;
  final bool emailVerified;
  final bool profileComplete;

  VerifyOTPResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.mobileVerified,
    required this.emailVerified,
    required this.profileComplete,
  });

  factory VerifyOTPResponse.fromJson(Map<String, dynamic> json) {
    return VerifyOTPResponse(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      userId: json['userId'] as String,
      mobileVerified: json['mobileVerified'] as bool,
      emailVerified: json['emailVerified'] as bool,
      profileComplete: json['profileComplete'] as bool,
    );
  }
}

class RefreshTokenResponse {
  final String accessToken;
  final String refreshToken;
  final String expiresAt;

  RefreshTokenResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  factory RefreshTokenResponse.fromJson(Map<String, dynamic> json) {
    return RefreshTokenResponse(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      expiresAt: json['expiresAt'] as String,
    );
  }
}

class LogoutResponse {
  final String message;

  LogoutResponse({required this.message});

  factory LogoutResponse.fromJson(Map<String, dynamic> json) {
    return LogoutResponse(message: json['message'] as String);
  }
}

class AddCorporateEmailResponse {
  final bool otpSent;
  final String expiresAt;
  final String maskedEmail;
  final bool verified;
  final String userId;
  final String? auditLogId;

  AddCorporateEmailResponse({
    required this.otpSent,
    required this.expiresAt,
    required this.maskedEmail,
    required this.verified,
    required this.userId,
    this.auditLogId,
  });

  factory AddCorporateEmailResponse.fromJson(Map<String, dynamic> json) {
    return AddCorporateEmailResponse(
      otpSent: json['otpSent'] as bool,
      expiresAt: json['expiresAt'] as String,
      maskedEmail: json['maskedEmail'] as String,
      verified: json['verified'] as bool,
      userId: json['userId'] as String,
      auditLogId: json['auditLogId'] as String?,
    );
  }
}

class VerifyEmailOTPResponse {
  final bool otpSent;
  final String? expiresAt;
  final String maskedEmail;
  final bool verified;
  final String userId;
  final String? auditLogId;

  VerifyEmailOTPResponse({
    required this.otpSent,
    this.expiresAt,
    required this.maskedEmail,
    required this.verified,
    required this.userId,
    this.auditLogId,
  });

  factory VerifyEmailOTPResponse.fromJson(Map<String, dynamic> json) {
    return VerifyEmailOTPResponse(
      otpSent: json['otpSent'] as bool,
      expiresAt: json['expiresAt'] as String?,
      maskedEmail: json['maskedEmail'] as String,
      verified: json['verified'] as bool,
      userId: json['userId'] as String,
      auditLogId: json['auditLogId'] as String?,
    );
  }
}

class ResendEmailOTPResponse {
  final String message;
  final bool otpSent;
  final String? expiresAt;

  ResendEmailOTPResponse({
    required this.message,
    required this.otpSent,
    this.expiresAt,
  });

  factory ResendEmailOTPResponse.fromJson(Map<String, dynamic> json) {
    return ResendEmailOTPResponse(
      message: json['message'] as String,
      otpSent: json['otpSent'] as bool,
      expiresAt: json['expiresAt'] as String?,
    );
  }
}

class UpdateCorporateEmailResponse {
  final String message;
  final bool otpSent;
  final String? expiresAt;

  UpdateCorporateEmailResponse({
    required this.message,
    required this.otpSent,
    this.expiresAt,
  });

  factory UpdateCorporateEmailResponse.fromJson(Map<String, dynamic> json) {
    return UpdateCorporateEmailResponse(
      message: json['message'] as String,
      otpSent: json['otpSent'] as bool,
      expiresAt: json['expiresAt'] as String?,
    );
  }
}
