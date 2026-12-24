import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BookingService {
  late Dio _dio;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _baseUrl = 'http://172.20.48.94:8080';
  static const String _accessTokenKey = 'access_token';

  BookingService() {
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

  /// Create a new booking
  /// POST /api/rides/bookings
  /// DESCRIPTION: Rider creates a booking request for a ride
  /// AUTHORIZATION: Authenticated rider
  /// RESPONSE: 201 Created - Returns RideBookingResponse with status = PENDING
  Future<Map<String, dynamic>> createBooking({
    required String rideId,
    required double pickupLatitude,
    required double pickupLongitude,
    required String pickupAddress,
    required double dropoffLatitude,
    required double dropoffLongitude,
    required String dropoffAddress,
    String? riderNotes,
    String? preferredSeat,
    String? routePreferenceId,
  }) async {
    try {
      final response = await _dio.post(
        '/api/rides/bookings',
        data: {
          'rideId': rideId,
          'pickupLatitude': pickupLatitude,
          'pickupLongitude': pickupLongitude,
          'pickupAddress': pickupAddress,
          'dropoffLatitude': dropoffLatitude,
          'dropoffLongitude': dropoffLongitude,
          'dropoffAddress': dropoffAddress,
          if (riderNotes != null) 'riderNotes': riderNotes,
          if (preferredSeat != null) 'preferredSeat': preferredSeat,
          if (routePreferenceId != null) 'routePreferenceId': routePreferenceId,
        },
      );

      if (response.statusCode == 201) {
        debugPrint('Booking created: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to create booking. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Create Booking) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('====================================================\n');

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

  /// Create a booking from user preference
  /// POST /api/rides/bookings/from-preference
  Future<Map<String, dynamic>> createBookingFromPreference({
    required String rideId,
  }) async {
    try {
      final response = await _dio.post(
        '/api/rides/bookings/from-preference',
        queryParameters: {'rideId': rideId},
      );

      if (response.statusCode == 201) {
        debugPrint('Booking created from preference: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to create booking from preference. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Create Booking from Preference) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint(
        '====================================================================\n',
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

  /// Confirm a booking (Driver action)
  /// PUT /api/rides/bookings/{bookingId}/confirm
  Future<Map<String, dynamic>> confirmBooking(String bookingId) async {
    try {
      final response = await _dio.put('/api/rides/bookings/$bookingId/confirm');

      if (response.statusCode == 200) {
        debugPrint('Booking confirmed: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to confirm booking. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Confirm Booking) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('=====================================================\n');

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

  /// Reject a booking (Driver action)
  /// PUT /api/rides/bookings/{bookingId}/reject
  Future<Map<String, dynamic>> rejectBooking(
    String bookingId, {
    String? reason,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (reason != null) {
        queryParams['reason'] = reason;
      }

      final response = await _dio.put(
        '/api/rides/bookings/$bookingId/reject',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (response.statusCode == 200) {
        debugPrint('Booking rejected: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to reject booking. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Reject Booking) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('====================================================\n');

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

  /// Cancel a booking (Rider action)
  /// PUT /api/rides/bookings/{bookingId}/cancel
  Future<Map<String, dynamic>> cancelBooking(
    String bookingId, {
    String? reason,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (reason != null) {
        queryParams['reason'] = reason;
      }

      final response = await _dio.put(
        '/api/rides/bookings/$bookingId/cancel',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (response.statusCode == 200) {
        debugPrint('Booking cancelled: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to cancel booking. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Cancel Booking) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('====================================================\n');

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

  /// Mark booking as picked up (Driver action)
  /// PUT /api/rides/bookings/{bookingId}/pickup
  Future<Map<String, dynamic>> markPickedUp(String bookingId) async {
    try {
      final response = await _dio.put('/api/rides/bookings/$bookingId/pickup');

      if (response.statusCode == 200) {
        debugPrint('Booking marked as picked up: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to mark as picked up. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Mark Picked Up) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('====================================================\n');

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

  /// Mark booking as dropped off (Driver action)
  /// PUT /api/rides/bookings/{bookingId}/dropoff
  Future<Map<String, dynamic>> markDroppedOff(String bookingId) async {
    try {
      final response = await _dio.put('/api/rides/bookings/$bookingId/dropoff');

      if (response.statusCode == 200) {
        debugPrint('Booking marked as dropped off: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to mark as dropped off. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Mark Dropped Off) ==========');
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

  /// Mark booking as no show (Driver action)
  /// PUT /api/rides/bookings/{bookingId}/no-show
  Future<Map<String, dynamic>> markNoShow(String bookingId) async {
    try {
      final response = await _dio.put('/api/rides/bookings/$bookingId/no-show');

      if (response.statusCode == 200) {
        debugPrint('Booking marked as no show: ${response.data}');
        return response.data;
      } else {
        throw Exception(
          'Failed to mark as no show. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Mark No Show) ==========');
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

  /// Get all bookings for a specific ride (Driver view)
  /// Get all bookings for a specific ride (driver's view)
  /// GET /api/rides/bookings/ride/{rideId}
  /// DESCRIPTION: Get all bookings for a specific ride (driver's view)
  /// AUTHORIZATION: Authenticated driver
  /// PATH PARAMETER: rideId: UUID (Required)
  Future<List<dynamic>> getRideBookings(String rideId) async {
    try {
      final response = await _dio.get('/api/rides/bookings/ride/$rideId');

      if (response.statusCode == 200) {
        debugPrint('Ride bookings retrieved: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to get ride bookings. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Get Ride Bookings) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('=======================================================\n');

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

  /// Get all bookings made by the authenticated rider
  /// GET /api/rides/bookings/my-bookings
  /// DESCRIPTION: Get all bookings made by the authenticated rider
  /// AUTHORIZATION: Authenticated rider
  Future<List<dynamic>> getMyBookings() async {
    try {
      final response = await _dio.get('/api/rides/bookings/my-bookings');

      if (response.statusCode == 200) {
        debugPrint('My bookings retrieved: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to get my bookings. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Get My Bookings) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('=====================================================\n');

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

  /// Get rider's active bookings (CONFIRMED or PICKED_UP status only)
  /// GET /api/rides/bookings/active-bookings
  /// DESCRIPTION: Get rider's active bookings (CONFIRMED or PICKED_UP status only)
  /// AUTHORIZATION: Authenticated rider
  Future<List<dynamic>> getActiveBookings() async {
    try {
      final response = await _dio.get('/api/rides/bookings/active-bookings');

      if (response.statusCode == 200) {
        debugPrint('Active bookings retrieved: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to get active bookings. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Get Active Bookings) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('=========================================================\n');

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

  /// Get booking history for the current user (Rider)
  /// GET /api/rides/bookings/history
  Future<List<dynamic>> getBookingHistory({
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/api/rides/bookings/history',
        queryParameters: {'limit': limit, 'offset': offset},
      );

      if (response.statusCode == 200) {
        debugPrint('Booking history retrieved: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to get booking history. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Get Booking History) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('=========================================================\n');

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

  /// Get pending bookings for the driver
  /// GET /api/rides/bookings/pending
  Future<List<dynamic>> getPendingBookings() async {
    try {
      final response = await _dio.get('/api/rides/bookings/pending');

      if (response.statusCode == 200) {
        debugPrint('Pending bookings retrieved: ${response.data}');
        return response.data as List<dynamic>;
      } else {
        throw Exception(
          'Failed to get pending bookings. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Get Pending Bookings) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint(
        '==========================================================\n',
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

  /// Check if the current user can book a specific ride
  /// GET /api/rides/bookings/can-book/{rideId}
  /// Returns true if the rider is eligible to book the ride, false otherwise
  Future<bool> canBookRide(String rideId) async {
    try {
      final response = await _dio.get('/api/rides/bookings/can-book/$rideId');

      if (response.statusCode == 200) {
        debugPrint('Can book ride check for $rideId: ${response.data}');
        // The API returns a boolean value
        if (response.data is bool) {
          return response.data as bool;
        }
        // Fallback in case the response is wrapped in an object
        return response.data == true || response.data['canBook'] == true;
      } else {
        throw Exception(
          'Failed to check if can book ride. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Can Book Ride) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('Request Path: ${e.requestOptions.path}');
      debugPrint('===================================================\n');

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
