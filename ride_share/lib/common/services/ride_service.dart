import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class RideService {
  late Dio _dio;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _baseUrl = 'http://172.20.48.94:8080';
  static const String _accessTokenKey = 'access_token';

  RideService() {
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

  /// Create a new ride offer
  /// POST /api/rides/offer
  Future<Map<String, dynamic>> createRideOffer({
    required double startLatitude,
    required double startLongitude,
    required String startAddress,
    required double endLatitude,
    required double endLongitude,
    required String endAddress,
    required String departureTime,
    required int availableSeats,
    required double maxDetourKm,
    String? notes,
    String? routePreferenceId,
  }) async {
    try {
      final data = {
        'startLatitude': startLatitude,
        'startLongitude': startLongitude,
        'startAddress': startAddress,
        'endLatitude': endLatitude,
        'endLongitude': endLongitude,
        'endAddress': endAddress,
        'departureTime': departureTime,
        'availableSeats': availableSeats,
        'maxDetourKm': maxDetourKm,
      };

      // Add optional fields if provided
      if (notes != null && notes.isNotEmpty) {
        data['notes'] = notes;
      }
      if (routePreferenceId != null && routePreferenceId.isNotEmpty) {
        data['routePreferenceId'] = routePreferenceId;
      }

      final response = await _dio.post('/api/rides/offer', data: data);

      if (response.statusCode == 201) {
        debugPrint('Ride offer created: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to create ride offer. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Create Ride Offer) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('========================================================\n');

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

  /// Create a ride from user preference
  /// POST /api/rides/offer/from-preference
  Future<Map<String, dynamic>> createRideFromPreference({
    required String routeType, // HOME_TO_WORK or WORK_TO_HOME
    required String departureTime,
  }) async {
    try {
      final response = await _dio.post(
        '/api/rides/offer/from-preference',
        queryParameters: {
          'routeType': routeType,
          'departureTime': departureTime,
        },
      );

      if (response.statusCode == 201) {
        debugPrint('Ride created from preference: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to create ride from preference. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Create Ride from Preference) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint(
        '================================================================\n',
      );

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

  /// Get detailed information about a specific ride
  /// GET /api/rides/{rideId}
  /// DESCRIPTION: Get detailed information about a specific ride
  /// AUTHORIZATION: Requires DRIVER or RIDER role
  /// PATH PARAMETER: rideId: UUID (Required)
  Future<Map<String, dynamic>> getRideDetails(String rideId) async {
    try {
      final response = await _dio.get('/api/rides/$rideId');

      if (response.statusCode == 200) {
        debugPrint('Ride details retrieved: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to get ride details. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Get Ride Details) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('======================================================\n');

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

  /// Search for available rides
  /// POST /api/rides/search
  Future<List<dynamic>> searchRides({
    required double startLatitude,
    required double startLongitude,
    required String startAddress,
    required double endLatitude,
    required double endLongitude,
    required String endAddress,
    required String departureTime,
    double? maxDetourKm,
  }) async {
    try {
      final response = await _dio.post(
        '/api/rides/search',
        data: {
          'startLatitude': startLatitude,
          'startLongitude': startLongitude,
          'startAddress': startAddress,
          'endLatitude': endLatitude,
          'endLongitude': endLongitude,
          'endAddress': endAddress,
          'departureTime': departureTime,
          if (maxDetourKm != null) 'maxDetourKm': maxDetourKm,
        },
      );

      if (response.statusCode == 200) {
        debugPrint('Rides found: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to search rides. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Search Rides) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('==================================================\n');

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

  /// Search rides using rider's saved route preference
  /// POST /api/rides/search/from-preference
  Future<List<dynamic>> searchRidesFromPreference({
    required String routeType, // HOME_TO_WORK or WORK_TO_HOME
  }) async {
    try {
      final response = await _dio.post(
        '/api/rides/search/from-preference',
        queryParameters: {'routeType': routeType},
      );

      if (response.statusCode == 200) {
        debugPrint('Rides found from preference: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to search rides from preference. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Search Rides from Preference) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint(
        '==================================================================\n',
      );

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

  /// Get all rides created by the authenticated driver
  /// GET /api/rides/my-rides?status={status}
  /// AUTHORIZATION: Requires DRIVER role
  /// QUERY PARAMETERS:
  /// - status: String (Optional) - Filter by ride status
  ///   Values: SCHEDULED, EN_ROUTE_TO_PICKUP, ARRIVED_AT_PICKUP,
  ///           IN_PROGRESS, COMPLETED, CANCELLED
  ///   If omitted, returns active rides only
  Future<List<dynamic>> getMyRides({String? status}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (status != null && status.isNotEmpty) {
        queryParams['status'] = status;
      }

      final response = await _dio.get(
        '/api/rides/my-rides',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (response.statusCode == 200) {
        debugPrint('My rides retrieved: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to get my rides. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Get My Rides) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('==================================================\n');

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

  /// Cancel a ride
  /// PUT /api/rides/{rideId}/cancel
  Future<Map<String, dynamic>> cancelRide(
    String rideId, {
    String? reason,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (reason != null) {
        queryParams['reason'] = reason;
      }

      final response = await _dio.put(
        '/api/rides/$rideId/cancel',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (response.statusCode == 200) {
        debugPrint('Ride cancelled: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to cancel ride. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Cancel Ride) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('=================================================\n');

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

  /// Update ride status during ride lifecycle
  /// PUT /api/rides/{rideId}/status?status={status}
  /// Allowed status values: SCHEDULED, EN_ROUTE_TO_PICKUP, ARRIVED_AT_PICKUP, IN_PROGRESS, COMPLETED
  /// Requires DRIVER role
  /// Returns: RideResponse object with updated status
  Future<Map<String, dynamic>> updateRideStatus(
    String rideId, {
    required String
    status, // SCHEDULED, EN_ROUTE_TO_PICKUP, ARRIVED_AT_PICKUP, IN_PROGRESS, COMPLETED
  }) async {
    const allowedStatuses = [
      'SCHEDULED',
      'EN_ROUTE_TO_PICKUP',
      'ARRIVED_AT_PICKUP',
      'IN_PROGRESS',
      'COMPLETED',
    ];
    if (!allowedStatuses.contains(status)) {
      throw Exception(
        'Invalid status: $status. Allowed: ${allowedStatuses.join(', ')}',
      );
    }
    try {
      final response = await _dio.put(
        '/api/rides/$rideId/status',
        queryParameters: {'status': status},
      );
      if (response.statusCode == 200) {
        debugPrint('Ride status updated: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to update ride status. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Update Ride Status) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('========================================================\n');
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

  /// Get upcoming rides for the current user
  /// GET /api/rides/upcoming
  Future<List<dynamic>> getUpcomingRides() async {
    try {
      final response = await _dio.get('/api/rides/upcoming');

      if (response.statusCode == 200) {
        debugPrint('Upcoming rides retrieved: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to get upcoming rides. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Get Upcoming Rides) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('========================================================\n');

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
}
