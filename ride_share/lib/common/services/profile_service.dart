import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ride_share/common/models/profile_models.dart';

class ProfileService {
  late Dio _dio;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _baseUrl = 'http://172.20.48.94:8080';
  static const String _userIdKey = 'user_id';
  static const String _accessTokenKey = 'access_token';

  ProfileService() {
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
          final token = await _secureStorage.read(key: _accessTokenKey);
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          // Log the actual request being sent
          print('========== INTERCEPTOR REQUEST ==========');
          print('Path: ${options.path}');
          print('Method: ${options.method}');
          print('Headers: ${options.headers}');
          print('Data Type: ${options.data.runtimeType}');
          print('Data: ${options.data}');
          print('=========================================');
          return handler.next(options);
        },
      ),
    );
  }

  Future<String?> _getUserId() async {
    return await _secureStorage.read(key: _userIdKey);
  }

  // Upload Profile Image to cloud storage
  Future<String> uploadProfileImage(File imageFile) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      // Create multipart form data
      final formData = FormData.fromMap({
        'profileImage': await MultipartFile.fromFile(
          imageFile.path,
          filename: 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      });

      print('\n========== UPLOADING PROFILE IMAGE ==========');
      print('File path: ${imageFile.path}');
      print('User ID: $userId');
      print('=============================================\n');

      final response = await _dio.post(
        '/users/$userId/profile/upload-image',
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          headers: {'Content-Type': 'multipart/form-data'},
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('Upload Profile Image Response: ${response.data}');

        // Extract the URL from the response
        if (response.data is Map && response.data['profileImageUrl'] != null) {
          final imageUrl = response.data['profileImageUrl'] as String;
          print('\n========== IMAGE UPLOADED SUCCESSFULLY ==========');
          print('Image URL: $imageUrl');
          print('=================================================\n');
          return imageUrl;
        } else {
          throw Exception('Invalid response format: profileImageUrl not found');
        }
      } else {
        throw Exception(
          'Failed to upload profile image. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Upload Profile Image) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('===========================================================\n');

      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint('Error uploading image: $e');
      throw Exception('An error occurred: $e');
    }
  }

  // 1. Get User Profile
  Future<ProfileResponse> getProfile() async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.get('/users/$userId/profile');

      if (response.statusCode == 200) {
        debugPrint('Get Profile Response: ${response.data}');
        return ProfileResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to get profile. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('DioException in getProfile: ${e.message}');
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint('Error in getProfile: $e');
      throw Exception('An error occurred: $e');
    }
  }

  // 2. Create/Update User Profile
  Future<UserProfileResponse> createOrUpdateUserProfile({
    String? firstName,
    String? lastName,
    required String dateOfBirth,
    required String gender,
    String? profileImageUrl,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final Map<String, dynamic> data = {
        'dateOfBirth': dateOfBirth,
        'gender': gender,
      };

      // Only include firstName and lastName if provided
      if (firstName != null && firstName.isNotEmpty) {
        data['firstName'] = firstName;
      }
      if (lastName != null && lastName.isNotEmpty) {
        data['lastName'] = lastName;
      }
      if (profileImageUrl != null && profileImageUrl.isNotEmpty) {
        data['profileImageUrl'] = profileImageUrl;
      }

      final response = await _dio.put('/users/$userId/profile', data: data);

      if (response.statusCode == 200) {
        debugPrint('Create/Update User Profile Response: ${response.data}');
        return UserProfileResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to update user profile. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Update User Profile) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('=========================================================\n');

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

  // 3. Create Rider Profile (POST)
  Future<RiderProfileResponse> createRiderProfile({
    required String genderPreference,
    required List<String> vehicleTypePreferences,
    required double startLatitude,
    required double startLongitude,
    required String startAddress,
    required double endLatitude,
    required double endLongitude,
    required String endAddress,
    List<String> preferredStartTimes = const [],
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final requestData = {
        'routePreferences': {
          'startLatitude': startLatitude,
          'startLongitude': startLongitude,
          'startAddress': startAddress,
          'endLatitude': endLatitude,
          'endLongitude': endLongitude,
          'endAddress': endAddress,
          'preferredStartTimes': preferredStartTimes.isNotEmpty
              ? preferredStartTimes
              : ['08:30', '17:00'], // Default times if none provided
          'active': true,
        },
        'genderPreference': genderPreference,
        'vehicleTypePreferences': vehicleTypePreferences,
        'favoriteDrivers': [],
      };

      print('\n========== CREATE RIDER PROFILE REQUEST ==========');
      print('Request Data: $requestData');
      print('JSON String: ${requestData.toString()}');
      print('===================================================\n');

      final response = await _dio.post(
        '/users/$userId/profile/rider-profile',
        data: requestData,
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint('Create Rider Profile Response: ${response.data}');
        return RiderProfileResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to create rider profile. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Create Rider Profile) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('===========================================================\n');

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

  // 4. Update Rider Profile (PUT)
  Future<RiderProfileResponse> updateRiderProfile({
    required String genderPreference,
    required List<String> vehicleTypePreferences,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.put(
        '/users/$userId/profile/rider-profile',
        data: {
          'genderPreference': genderPreference,
          'vehicleTypePreferences': vehicleTypePreferences,
        },
      );

      if (response.statusCode == 200) {
        debugPrint('Update Rider Profile Response: ${response.data}');
        return RiderProfileResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to update rider profile. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Update Rider Profile) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('===========================================================\n');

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

  // 5. Create Driver Profile (POST)
  Future<DriverProfileResponse> createDriverProfile({
    required String licenseNumber,
    required String licenseExpiryDate, // YYYY-MM-DD format
    required int maxDetourDistance, // 0-500 meters
    required String vehicleType, // CAR, MOTORCYCLE, SCOOTER, BICYCLE
    required String fuelType, // PETROL, DIESEL, ELECTRIC, HYBRID, CNG
    required String vehicleMake,
    required String vehicleModel,
    required int vehicleYear,
    required String vehiclePlateNumber,
    required int vehicleCapacity, // 1-7 passengers
    double? startLatitude,
    double? startLongitude,
    String? startAddress,
    double? endLatitude,
    double? endLongitude,
    String? endAddress,
    List<String>? preferredStartTimes,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final requestData = {
        'licenseNumber': licenseNumber,
        'licenseExpiry': licenseExpiryDate,
        'maxDetourDistance': maxDetourDistance,
        'vehicle': {
          'vehicleType': vehicleType,
          'fuelType': fuelType,
          'make': vehicleMake,
          'model': vehicleModel,
          'year': vehicleYear,
          'licensePlate': vehiclePlateNumber,
          'capacity': vehicleCapacity,
        },
      };

      // Add route preferences if provided
      if (startLatitude != null &&
          startLongitude != null &&
          startAddress != null &&
          endLatitude != null &&
          endLongitude != null &&
          endAddress != null) {
        requestData['routePreferences'] = {
          'startLatitude': startLatitude,
          'startLongitude': startLongitude,
          'startAddress': startAddress,
          'endLatitude': endLatitude,
          'endLongitude': endLongitude,
          'endAddress': endAddress,
          'preferredStartTimes': preferredStartTimes ?? ['08:30', '17:00'],
          'active': true,
        };
      }

      final response = await _dio.post(
        '/users/$userId/profile/driver-profile',
        data: requestData,
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint('Create Driver Profile Response: ${response.data}');
        return DriverProfileResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to create driver profile. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Create Driver Profile) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('============================================================\n');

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

  // 6. Update Driver Profile (PUT)
  Future<DriverProfileResponse> updateDriverProfile({
    required String licenseNumber,
    required String licenseExpiryDate, // YYYY-MM-DD format
    required int maxDetourDistance, // 0-500 meters
    required String vehicleType, // CAR, MOTORCYCLE, SCOOTER, BICYCLE
    required String fuelType, // PETROL, DIESEL, ELECTRIC, HYBRID, CNG
    required String vehicleMake,
    required String vehicleModel,
    required int vehicleYear,
    required String vehiclePlateNumber,
    required int vehicleCapacity, // 1-7 passengers
    double? startLatitude,
    double? startLongitude,
    String? startAddress,
    double? endLatitude,
    double? endLongitude,
    String? endAddress,
    List<String>? preferredStartTimes,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final requestData = {
        'licenseNumber': licenseNumber,
        'licenseExpiry': licenseExpiryDate,
        'maxDetourDistance': maxDetourDistance,
        'vehicle': {
          'vehicleType': vehicleType,
          'fuelType': fuelType,
          'make': vehicleMake,
          'model': vehicleModel,
          'year': vehicleYear,
          'licensePlate': vehiclePlateNumber,
          'capacity': vehicleCapacity,
        },
      };

      // Add route preferences if provided
      if (startLatitude != null &&
          startLongitude != null &&
          startAddress != null &&
          endLatitude != null &&
          endLongitude != null &&
          endAddress != null) {
        requestData['routePreferences'] = {
          'startLatitude': startLatitude,
          'startLongitude': startLongitude,
          'startAddress': startAddress,
          'endLatitude': endLatitude,
          'endLongitude': endLongitude,
          'endAddress': endAddress,
          'preferredStartTimes': preferredStartTimes ?? ['08:30', '17:00'],
          'active': true,
        };
      }

      final response = await _dio.put(
        '/users/$userId/profile/driver-profile',
        data: requestData,
      );

      if (response.statusCode == 200) {
        debugPrint('Update Driver Profile Response: ${response.data}');
        return DriverProfileResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to update driver profile. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      print('\n========== BACKEND ERROR (Update Driver Profile) ==========');
      print('Status Code: ${e.response?.statusCode}');
      print('Error Data: ${e.response?.data}');
      print('Error Message: ${e.message}');
      print('Request Path: ${e.requestOptions.path}');
      print('============================================================\n');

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
