import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ride_share/common/models/auth_models.dart';

class AuthService {
  late Dio _dio;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _baseUrl = 'http://172.20.48.94:8080';

  // Storage keys
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';

  AuthService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        contentType: Headers.jsonContentType,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

    // Add interceptor to automatically add access token to requests
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await getAccessToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (error, handler) async {
          // Clear tokens on 401/403 errors (invalid/expired token)
          if (error.response?.statusCode == 401 ||
              error.response?.statusCode == 403) {
            await clearAuthTokens();
            debugPrint('Token invalid - cleared stored authentication');
          }
          return handler.next(error);
        },
      ),
    );
  }

  Future<RegisterResponse> registerUser(
    String phoneNumber,
    String firstName,
    String lastName,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/register',
        data: {
          'phoneNumber': phoneNumber,
          'firstName': firstName,
          'lastName': lastName,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return RegisterResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to register. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Register) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('==============================================\n');

      // Extract error message from server response
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      throw Exception('An error occurred: $e');
    }
  }

  Future<LoginResponse> loginUser(String phoneNumber) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {'phoneNumber': phoneNumber},
      );

      if (response.statusCode == 200) {
        debugPrint('Login Response: ${response.data}');
        return LoginResponse.fromJson(response.data);
      } else {
        throw Exception('Failed to login. Status code: ${response.statusCode}');
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Login) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('===========================================\n');

      // Extract error message from server response
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }

  Future<VerifyOTPResponse> verifyLoginOTP(
    String phoneNumber,
    String otp,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/verify-login-otp',
        data: {'phoneNumber': phoneNumber, 'otp': otp},
      );

      if (response.statusCode == 200) {
        debugPrint('Login OTP Verification Response: ${response.data}');
        final verifyResponse = VerifyOTPResponse.fromJson(response.data);

        // Store tokens securely
        await _saveAuthTokens(verifyResponse);

        return verifyResponse;
      } else {
        throw Exception(
          'Failed to verify OTP. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Verify Login OTP) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('======================================================\n');

      // Extract error message from server response
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }

  Future<VerifyOTPResponse> verifyMobileOTP(
    String phoneNumber,
    String otp,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/verify-mobile-otp',
        data: {'phoneNumber': phoneNumber, 'otp': otp},
      );

      if (response.statusCode == 200) {
        debugPrint('Mobile OTP Verification Response: ${response.data}');
        final verifyResponse = VerifyOTPResponse.fromJson(response.data);

        // Store tokens securely
        await _saveAuthTokens(verifyResponse);

        return verifyResponse;
      } else {
        throw Exception(
          'Failed to verify OTP. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Verify Mobile OTP) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('=======================================================\n');

      // Extract error message from server response
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }

  Future<RefreshTokenResponse> refreshAccessToken() async {
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken == null) {
        throw Exception('No refresh token found');
      }

      final response = await _dio.post(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200) {
        debugPrint('Token Refresh Response: ${response.data}');
        final refreshResponse = RefreshTokenResponse.fromJson(response.data);

        // Update stored tokens
        await _secureStorage.write(
          key: _accessTokenKey,
          value: refreshResponse.accessToken,
        );
        await _secureStorage.write(
          key: _refreshTokenKey,
          value: refreshResponse.refreshToken,
        );

        return refreshResponse;
      } else {
        throw Exception(
          'Failed to refresh token. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint("Server says → ${e.response?.data}");
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }

  Future<LogoutResponse> logoutUser() async {
    try {
      final response = await _dio.post('/auth/logout');

      // Clear all stored tokens regardless of response
      await clearAuthTokens();

      if (response.statusCode == 200) {
        debugPrint('Logout Response: ${response.data}');
        return LogoutResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to logout. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      // Clear tokens even on error (server might be down)
      await clearAuthTokens();
      debugPrint("Server says → ${e.response?.data}");
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      // Clear tokens even on error
      await clearAuthTokens();
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }

  // Token Management Methods
  Future<void> _saveAuthTokens(VerifyOTPResponse response) async {
    await _secureStorage.write(
      key: _accessTokenKey,
      value: response.accessToken,
    );
    await _secureStorage.write(
      key: _refreshTokenKey,
      value: response.refreshToken,
    );
    await _secureStorage.write(key: _userIdKey, value: response.userId);
  }

  Future<String?> getAccessToken() async {
    return await _secureStorage.read(key: _accessTokenKey);
  }

  Future<String?> getRefreshToken() async {
    return await _secureStorage.read(key: _refreshTokenKey);
  }

  Future<String?> getUserId() async {
    return await _secureStorage.read(key: _userIdKey);
  }

  Future<bool> isAuthenticated() async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) {
      return false;
    }

    // Validate token with backend
    try {
      final response = await _dio.get('/auth/validate-token');
      return response.statusCode == 200;
    } on DioException catch (e) {
      // If token is invalid (401, 403), clear stored tokens
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        await clearAuthTokens();
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> clearAuthTokens() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    await _secureStorage.delete(key: _userIdKey);
  }

  // Corporate Email APIs
  Future<AddCorporateEmailResponse> addCorporateEmail(
    String corporateEmail,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/add-corporate-email',
        data: {'corporateEmail': corporateEmail},
      );

      if (response.statusCode == 200) {
        debugPrint('Add Corporate Email Response: ${response.data}');
        return AddCorporateEmailResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to add corporate email. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Add Corporate Email) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('=========================================================\n');

      // Extract error message from server response
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;

        // Check for validation errors first
        if (errorData['validationErrors'] != null &&
            errorData['validationErrors'] is List &&
            (errorData['validationErrors'] as List).isNotEmpty) {
          final validationError = errorData['validationErrors'][0];
          if (validationError['message'] != null) {
            throw Exception(validationError['message']);
          }
        }

        // Fall back to general error message
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }

  Future<VerifyEmailOTPResponse> verifyEmailOTP(String otp) async {
    try {
      final response = await _dio.post(
        '/auth/verify-email-otp',
        data: {'otp': otp},
      );

      if (response.statusCode == 200) {
        debugPrint('Verify Email OTP Response: ${response.data}');
        return VerifyEmailOTPResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to verify email OTP. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Verify Email OTP) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('======================================================\n');

      // Extract error message from server response
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;

        // Check for validation errors first
        if (errorData['validationErrors'] != null &&
            errorData['validationErrors'] is List &&
            (errorData['validationErrors'] as List).isNotEmpty) {
          final validationError = errorData['validationErrors'][0];
          if (validationError['message'] != null) {
            throw Exception(validationError['message']);
          }
        }

        // Fall back to general error message
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }

  Future<ResendEmailOTPResponse> resendEmailOTP() async {
    try {
      final response = await _dio.post('/auth/resend-email-otp');

      if (response.statusCode == 200) {
        debugPrint('Resend Email OTP Response: ${response.data}');
        return ResendEmailOTPResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to resend email OTP. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Resend Email OTP) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('======================================================\n');

      // Extract error message from server response
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;

        // Check for validation errors first
        if (errorData['validationErrors'] != null &&
            errorData['validationErrors'] is List &&
            (errorData['validationErrors'] as List).isNotEmpty) {
          final validationError = errorData['validationErrors'][0];
          if (validationError['message'] != null) {
            throw Exception(validationError['message']);
          }
        }

        // Fall back to general error message
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }

  Future<UpdateCorporateEmailResponse> updateCorporateEmail(
    String newEmail,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/update-corporate-email',
        data: {'newEmail': newEmail},
      );

      if (response.statusCode == 200) {
        debugPrint('Update Corporate Email Response: ${response.data}');
        return UpdateCorporateEmailResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to update corporate email. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Update Corporate Email) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('============================================================\n');

      // Extract error message from server response
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;

        // Check for validation errors first
        if (errorData['validationErrors'] != null &&
            errorData['validationErrors'] is List &&
            (errorData['validationErrors'] as List).isNotEmpty) {
          final validationError = errorData['validationErrors'][0];
          if (validationError['message'] != null) {
            throw Exception(validationError['message']);
          }
        }

        // Fall back to general error message
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint(e.toString());
      throw Exception('An error occurred: $e');
    }
  }
}
