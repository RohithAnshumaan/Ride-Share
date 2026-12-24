import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ride_share/common/models/safety_models.dart';

class SafetyService {
  late Dio _dio;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _baseUrl = 'http://172.20.48.94:8080';
  static const String _userIdKey = 'user_id';
  static const String _accessTokenKey = 'access_token';

  SafetyService() {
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
          return handler.next(options);
        },
      ),
    );
  }

  Future<String?> _getUserId() async {
    return await _secureStorage.read(key: _userIdKey);
  }

  // ==================== Emergency Contacts ====================

  // 1. Add Emergency Contact
  Future<EmergencyContact> addEmergencyContact({
    required String name,
    required String phoneNumber,
    required String relationship,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.post(
        '/users/$userId/emergency-contacts',
        data: {
          'name': name,
          'phoneNumber': phoneNumber,
          'relationship': relationship,
        },
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint('Add Emergency Contact Response: ${response.data}');
        return EmergencyContact.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to add emergency contact. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Add Emergency Contact) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint(
        '============================================================\n',
      );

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

  // 2. Get Emergency Contacts
  Future<List<EmergencyContact>> getEmergencyContacts() async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.get('/users/$userId/emergency-contacts');

      if (response.statusCode == 200) {
        debugPrint('Get Emergency Contacts Response: ${response.data}');
        final List<dynamic> data = response.data as List;
        return data.map((json) => EmergencyContact.fromJson(json)).toList();
      } else {
        throw Exception(
          'Failed to get emergency contacts. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('DioException in getEmergencyContacts: ${e.message}');
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint('Error in getEmergencyContacts: $e');
      throw Exception('An error occurred: $e');
    }
  }

  // 3. Update Emergency Contact
  Future<EmergencyContact> updateEmergencyContact({
    required String contactId,
    required String name,
    required String phoneNumber,
    required String relationship,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.put(
        '/users/$userId/emergency-contacts/$contactId',
        data: {
          'name': name,
          'phoneNumber': phoneNumber,
          'relationship': relationship,
        },
      );

      if (response.statusCode == 200) {
        debugPrint('Update Emergency Contact Response: ${response.data}');
        return EmergencyContact.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to update emergency contact. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Update Emergency Contact) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint(
        '============================================================\n',
      );

      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;

        if (errorData['validationErrors'] != null &&
            errorData['validationErrors'] is List &&
            (errorData['validationErrors'] as List).isNotEmpty) {
          final validationError = errorData['validationErrors'][0];
          if (validationError['message'] != null) {
            throw Exception(validationError['message']);
          }
        }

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

  // 4. Delete Emergency Contact
  Future<void> deleteEmergencyContact(String contactId) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.delete(
        '/users/$userId/emergency-contacts/$contactId',
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        debugPrint('Delete Emergency Contact Success');
      } else {
        throw Exception(
          'Failed to delete emergency contact. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('DioException in deleteEmergencyContact: ${e.message}');
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint('Error in deleteEmergencyContact: $e');
      throw Exception('An error occurred: $e');
    }
  }

  // ==================== Family Sharing ====================

  // 5. Add Family Sharing Contact
  Future<FamilySharingContact> addFamilySharingContact({
    required String name,
    required String phoneNumber,
    required String email,
    required bool receiveRideUpdates,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.post(
        '/users/$userId/family-sharing',
        data: {
          'name': name,
          'phoneNumber': phoneNumber,
          'email': email,
          'receiveRideUpdates': receiveRideUpdates,
        },
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint('Add Family Sharing Contact Response: ${response.data}');
        return FamilySharingContact.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to add family sharing contact. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Add Family Sharing) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('=========================================================\n');

      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;

        if (errorData['validationErrors'] != null &&
            errorData['validationErrors'] is List &&
            (errorData['validationErrors'] as List).isNotEmpty) {
          final validationError = errorData['validationErrors'][0];
          if (validationError['message'] != null) {
            throw Exception(validationError['message']);
          }
        }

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

  // 6. Get Family Sharing Contacts
  Future<List<FamilySharingContact>> getFamilySharingContacts() async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.get('/users/$userId/family-sharing');

      if (response.statusCode == 200) {
        debugPrint('Get Family Sharing Contacts Response: ${response.data}');
        final List<dynamic> data = response.data as List;
        return data.map((json) => FamilySharingContact.fromJson(json)).toList();
      } else {
        throw Exception(
          'Failed to get family sharing contacts. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('DioException in getFamilySharingContacts: ${e.message}');
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint('Error in getFamilySharingContacts: $e');
      throw Exception('An error occurred: $e');
    }
  }

  // 7. Update Family Sharing Contact
  Future<FamilySharingContact> updateFamilySharingContact({
    required String sharingId,
    required String name,
    required String phoneNumber,
    required String email,
    required bool receiveRideUpdates,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.put(
        '/users/$userId/family-sharing/$sharingId',
        data: {
          'name': name,
          'phoneNumber': phoneNumber,
          'email': email,
          'receiveRideUpdates': receiveRideUpdates,
        },
      );

      if (response.statusCode == 200) {
        debugPrint('Update Family Sharing Contact Response: ${response.data}');
        return FamilySharingContact.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to update family sharing contact. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Update Family Sharing) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint(
        '============================================================\n',
      );

      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;

        if (errorData['validationErrors'] != null &&
            errorData['validationErrors'] is List &&
            (errorData['validationErrors'] as List).isNotEmpty) {
          final validationError = errorData['validationErrors'][0];
          if (validationError['message'] != null) {
            throw Exception(validationError['message']);
          }
        }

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

  // 8. Delete Family Sharing Contact
  Future<void> deleteFamilySharingContact(String sharingId) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.delete(
        '/users/$userId/family-sharing/$sharingId',
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        debugPrint('Delete Family Sharing Contact Success');
      } else {
        throw Exception(
          'Failed to delete family sharing contact. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('DioException in deleteFamilySharingContact: ${e.message}');
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint('Error in deleteFamilySharingContact: $e');
      throw Exception('An error occurred: $e');
    }
  }

  // ==================== Safety Settings ====================

  // 9. Get Safety Settings
  Future<SafetySettings> getSafetySettings() async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.get('/users/$userId/safety-settings');

      if (response.statusCode == 200) {
        debugPrint('Get Safety Settings Response: ${response.data}');
        return SafetySettings.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to get safety settings. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('DioException in getSafetySettings: ${e.message}');
      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;
        if (errorData['error'] != null &&
            errorData['error']['message'] != null) {
          throw Exception(errorData['error']['message']);
        }
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      debugPrint('Error in getSafetySettings: $e');
      throw Exception('An error occurred: $e');
    }
  }

  // 10. Update Safety Settings
  Future<SafetySettings> updateSafetySettings({
    required bool shareLocationEnabled,
    required bool emergencyAlertsEnabled,
    required bool rideTrackingEnabled,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final response = await _dio.put(
        '/users/$userId/safety-settings',
        data: {
          'shareLocationEnabled': shareLocationEnabled,
          'emergencyAlertsEnabled': emergencyAlertsEnabled,
          'rideTrackingEnabled': rideTrackingEnabled,
        },
      );

      if (response.statusCode == 200) {
        debugPrint('Update Safety Settings Response: ${response.data}');
        return SafetySettings.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to update safety settings. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Update Safety Settings) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint(
        '=============================================================\n',
      );

      if (e.response?.data != null && e.response?.data is Map) {
        final errorData = e.response?.data;

        if (errorData['validationErrors'] != null &&
            errorData['validationErrors'] is List &&
            (errorData['validationErrors'] as List).isNotEmpty) {
          final validationError = errorData['validationErrors'][0];
          if (validationError['message'] != null) {
            throw Exception(validationError['message']);
          }
        }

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
