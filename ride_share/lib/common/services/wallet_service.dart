import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ride_share/common/models/wallet_models.dart';

class WalletService {
  late Dio _dio;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _baseUrl = 'http://172.20.48.94:8080';
  static const String _userIdKey = 'user_id';
  static const String _accessTokenKey = 'access_token';

  WalletService() {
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

  // ==================== Wallet Management ====================

  /// 1. Get Wallet Status
  /// GET /users/{userId}/wallet
  /// DESCRIPTION: Retrieve wallet balance, payment methods, and configuration
  /// AUTHORIZATION: Requires EMAIL_VERIFIED authority
  Future<WalletResponse> getWalletStatus() async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      debugPrint('\n========== FETCHING WALLET STATUS ==========');
      debugPrint('User ID: $userId');

      final response = await _dio.get('/users/$userId/wallet');

      if (response.statusCode == 200) {
        debugPrint('Wallet Status Response: ${response.data}');
        debugPrint('============================================\n');
        return WalletResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to get wallet status. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Get Wallet Status) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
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
      debugPrint('Error in getWalletStatus: $e');
      throw Exception('An error occurred: $e');
    }
  }

  /// 2. Add Payment Method
  /// POST /users/{userId}/wallet/payment-methods
  /// DESCRIPTION: Add a new payment method to the user's wallet
  /// Supports CREDIT_CARD, BANK_ACCOUNT, and UPI
  /// AUTHORIZATION: Requires EMAIL_VERIFIED authority
  Future<WalletResponse> addPaymentMethod({
    required String methodType,
    required String identifier,
    bool? isPrimary,
    double? autoReloadThreshold,
    double? autoReloadAmount,
    bool? autoReloadEnabled,
    Map<String, String>? metadata,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final requestData = {
        'methodType': methodType,
        'identifier': identifier,
        if (isPrimary != null)
          'primary': isPrimary, // Use 'primary' not 'isPrimary'
        if (autoReloadThreshold != null)
          'autoReloadThreshold': autoReloadThreshold,
        if (autoReloadAmount != null) 'autoReloadAmount': autoReloadAmount,
        if (autoReloadEnabled != null) 'autoReloadEnabled': autoReloadEnabled,
        if (metadata != null && metadata.isNotEmpty)
          'metadata': metadata, // Only include if not empty
      };

      debugPrint('\n========== ADDING PAYMENT METHOD ==========');
      debugPrint('User ID: $userId');
      debugPrint('Method Type: $methodType');
      debugPrint('Request Data: $requestData');

      final response = await _dio.post(
        '/users/$userId/wallet/payment-methods',
        data: requestData,
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint('Add Payment Method Response: ${response.data}');
        debugPrint('===========================================\n');
        return WalletResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to add payment method. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Add Payment Method) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('=========================================================\n');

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

  /// 3. Configure Auto-Reload
  /// PUT /users/{userId}/wallet/auto-reload
  /// DESCRIPTION: Enable or disable auto-reload for the wallet
  /// When enabled, wallet automatically reloads when balance falls below threshold
  /// AUTHORIZATION: Requires EMAIL_VERIFIED authority
  Future<WalletResponse> configureAutoReload({
    required bool enabled,
    double? threshold,
    double? amount,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final requestData = {
        'enabled': enabled,
        if (enabled && threshold != null) 'threshold': threshold,
        if (enabled && amount != null) 'amount': amount,
      };

      // Validate required fields when enabling
      if (enabled && (threshold == null || amount == null)) {
        throw Exception(
          'Threshold and amount are required when enabling auto-reload',
        );
      }

      debugPrint('\n========== CONFIGURING AUTO-RELOAD ==========');
      debugPrint('User ID: $userId');
      debugPrint('Enabled: $enabled');
      debugPrint('Request Data: $requestData');

      final response = await _dio.put(
        '/users/$userId/wallet/auto-reload',
        data: requestData,
      );

      if (response.statusCode == 200) {
        debugPrint('Configure Auto-Reload Response: ${response.data}');
        debugPrint('=============================================\n');
        return WalletResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to configure auto-reload. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint(
        '\n========== BACKEND ERROR (Configure Auto-Reload) ==========',
      );
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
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

  /// 4. Link Bank Account
  /// POST /users/{userId}/wallet/bank-account
  /// DESCRIPTION: Link a bank account to the wallet
  /// Used for driver earnings withdrawal and QR code payments
  /// AUTHORIZATION: Requires EMAIL_VERIFIED authority
  Future<WalletResponse> linkBankAccount({
    required String accountNumber,
    required String bankName,
    String? ifscCode,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final requestData = {
        'accountNumber': accountNumber,
        'bankName': bankName,
        if (ifscCode != null) 'ifscCode': ifscCode,
      };

      debugPrint('\n========== LINKING BANK ACCOUNT ==========');
      debugPrint('User ID: $userId');
      debugPrint('Bank Name: $bankName');
      debugPrint('Request Data: $requestData');

      final response = await _dio.post(
        '/users/$userId/wallet/bank-account',
        data: requestData,
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint('Link Bank Account Response: ${response.data}');
        debugPrint('==========================================\n');
        return WalletResponse.fromJson(response.data);
      } else {
        throw Exception(
          'Failed to link bank account. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Link Bank Account) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('========================================================\n');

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

  /// 5. Deposit Funds
  /// POST /users/{userId}/wallet/deposit
  /// DESCRIPTION: Deposit funds into the wallet
  /// AUTHORIZATION: Requires EMAIL_VERIFIED authority
  Future<Map<String, dynamic>> depositFunds({
    required double amount,
    String? description,
    String? paymentMethodId,
  }) async {
    try {
      final userId = await _getUserId();
      if (userId == null) {
        throw Exception('User ID not found. Please login again.');
      }

      final requestData = {
        'amount': amount,
        if (description != null) 'description': description,
        if (paymentMethodId != null) 'paymentMethodId': paymentMethodId,
      };

      debugPrint('\n========== DEPOSITING FUNDS ==========');
      debugPrint('User ID: $userId');
      debugPrint('Amount: $amount');
      debugPrint('Request Data: $requestData');

      final response = await _dio.post(
        '/users/$userId/wallet/deposit',
        data: requestData,
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint('Deposit Funds Response: ${response.data}');
        debugPrint('======================================\n');
        return response.data as Map<String, dynamic>;
      } else {
        throw Exception(
          'Failed to deposit funds. Status code: ${response.statusCode}',
        );
      }
    } on DioException catch (e) {
      debugPrint('\n========== BACKEND ERROR (Deposit Funds) ==========');
      debugPrint('Status Code: ${e.response?.statusCode}');
      debugPrint('Error Data: ${e.response?.data}');
      debugPrint('Error Message: ${e.message}');
      debugPrint('===================================================\n');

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
