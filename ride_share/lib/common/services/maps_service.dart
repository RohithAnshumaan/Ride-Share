// lib/common/services/maps_service.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_share/config/api_config.dart';
import 'package:ride_share/common/models/location_model.dart';

class MapsService {
  // Singleton pattern
  static final MapsService _instance = MapsService._internal();
  factory MapsService() => _instance;

  late final Dio _dio;

  MapsService._internal() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
  }

  /// Get directions between two LocationData points (no geocoding needed!)
  Future<DirectionsResult?> getDirections({
    required LocationData origin,
    required LocationData destination,
    String travelMode = 'driving',
  }) async {
    try {
      final res = await _dio.get(
        ApiConfig.directionsUrl,
        queryParameters: {
          'origin': '${origin.latitude},${origin.longitude}',
          'destination': '${destination.latitude},${destination.longitude}',
          'mode': travelMode,
          'key': ApiConfig.googleMapsApiKey,
        },
      );

      final status = res.data['status'] as String;
      if (status != 'OK') {
        debugPrint('Directions API error: $status');
        if (status == 'ZERO_RESULTS') {
          throw DirectionsException('No route found between these locations');
        } else if (status == 'OVER_QUERY_LIMIT') {
          throw DirectionsException(
            'API quota exceeded. Please try again later',
          );
        } else {
          throw DirectionsException('Failed to get directions: $status');
        }
      }

      final routes = res.data['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) {
        throw DirectionsException('No route found');
      }

      final route = routes[0] as Map<String, dynamic>;
      final legs = route['legs'] as List<dynamic>;
      if (legs.isEmpty) {
        throw DirectionsException('Invalid route data');
      }

      final leg = legs[0] as Map<String, dynamic>;

      // Decode polyline
      final overviewPolyline =
          route['overview_polyline'] as Map<String, dynamic>;
      final encodedPolyline = overviewPolyline['points'] as String;
      final polylinePoints = _decodePolyline(encodedPolyline);

      // Extract distance and duration
      final distance = leg['distance'] as Map<String, dynamic>;
      final duration = leg['duration'] as Map<String, dynamic>;

      return DirectionsResult(
        polylinePoints: polylinePoints,
        distanceText: distance['text'] as String,
        distanceMeters: distance['value'] as int,
        durationText: duration['text'] as String,
        durationSeconds: duration['value'] as int,
        startAddress: leg['start_address'] as String,
        endAddress: leg['end_address'] as String,
      );
    } on DioException catch (e) {
      debugPrint('Directions network error: $e');
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw DirectionsException(
          'Connection timeout. Please check your internet',
        );
      }
      throw DirectionsException('Network error. Please try again');
    } catch (e) {
      if (e is DirectionsException) rethrow;
      debugPrint('Directions error: $e');
      throw DirectionsException('An unexpected error occurred');
    }
  }

  /// Autocomplete places using New Places API
  /// Returns list of place predictions based on input text
  Future<List<PlaceAutocompletePrediction>> getPlaceAutocomplete({
    required String input,
    String? sessionToken,
    LatLng? location,
    int? radius,
    List<String>? includedTypes,
  }) async {
    try {
      final requestBody = <String, dynamic>{
        'input': input,
        'languageCode': 'en',
      };

      // Add optional parameters
      if (location != null) {
        requestBody['locationBias'] = {
          'circle': {
            'center': {
              'latitude': location.latitude,
              'longitude': location.longitude,
            },
            'radius': radius ?? 5000.0,
          },
        };
      }

      if (includedTypes != null && includedTypes.isNotEmpty) {
        requestBody['includedPrimaryTypes'] = includedTypes;
      }

      final res = await _dio.post(
        ApiConfig.placesAutocompleteUrl,
        data: requestBody,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': ApiConfig.googleMapsApiKey,
            'X-Goog-FieldMask':
                'suggestions.placePrediction.placeId,suggestions.placePrediction.text,suggestions.placePrediction.structuredFormat',
          },
        ),
      );

      debugPrint('Autocomplete response: ${res.data}');

      final suggestions = res.data['suggestions'] as List<dynamic>? ?? [];
      return suggestions
          .map((s) => PlaceAutocompletePrediction.fromNewApi(s))
          .toList();
    } on DioException catch (e) {
      debugPrint('Autocomplete error: $e');
      // Fallback to legacy API if new API fails
      return _getLegacyPlaceAutocomplete(input, location, radius);
    } catch (e) {
      debugPrint('Autocomplete error: $e');
      return [];
    }
  }

  /// Fallback to legacy Places API for autocomplete
  Future<List<PlaceAutocompletePrediction>> _getLegacyPlaceAutocomplete(
    String input,
    LatLng? location,
    int? radius,
  ) async {
    try {
      debugPrint('Using legacy autocomplete API');
      final queryParams = {
        'input': input,
        'key': ApiConfig.googleMapsApiKey,
        'language': 'en',
      };

      if (location != null) {
        queryParams['location'] = '${location.latitude},${location.longitude}';
        queryParams['radius'] = (radius ?? 50000).toString();
        queryParams['strictbounds'] = 'false';
      }

      final res = await _dio.get(
        ApiConfig.legacyPlacesAutocompleteUrl,
        queryParameters: queryParams,
      );

      debugPrint('Legacy autocomplete status: ${res.data['status']}');

      final predictions = res.data['predictions'] as List<dynamic>? ?? [];
      return predictions
          .map((p) => PlaceAutocompletePrediction.fromLegacyApi(p))
          .toList();
    } catch (e) {
      debugPrint('Legacy autocomplete error: $e');
      return [];
    }
  }

  /// Get place details using New Places API
  Future<PlaceDetails?> getPlaceDetails(String placeId) async {
    try {
      final res = await _dio.get(
        '${ApiConfig.placeDetailsUrl}/$placeId',
        options: Options(
          headers: {
            'X-Goog-Api-Key': ApiConfig.googleMapsApiKey,
            'X-Goog-FieldMask':
                'id,displayName,formattedAddress,location,addressComponents',
          },
        ),
      );

      return PlaceDetails.fromNewApi(res.data);
    } on DioException catch (e) {
      debugPrint('Place details error: $e');
      // Fallback to legacy API
      return _getLegacyPlaceDetails(placeId);
    } catch (e) {
      debugPrint('Place details error: $e');
      return null;
    }
  }

  /// Fallback to legacy Places API for place details
  Future<PlaceDetails?> _getLegacyPlaceDetails(String placeId) async {
    try {
      final res = await _dio.get(
        ApiConfig.legacyPlaceDetailsUrl,
        queryParameters: {
          'place_id': placeId,
          'key': ApiConfig.googleMapsApiKey,
          'fields': 'geometry,formatted_address,name,address_components',
        },
      );

      final result = res.data['result'] as Map<String, dynamic>?;
      if (result == null) return null;

      return PlaceDetails.fromLegacyApi(result);
    } catch (e) {
      debugPrint('Legacy place details error: $e');
      return null;
    }
  }

  /// Reverse geocode coordinates to address
  Future<String?> reverseGeocode(double latitude, double longitude) async {
    try {
      final res = await _dio.get(
        ApiConfig.geocodeUrl,
        queryParameters: {
          'latlng': '$latitude,$longitude',
          'key': ApiConfig.googleMapsApiKey,
        },
      );

      final results = res.data['results'] as List<dynamic>?;
      if (results != null && results.isNotEmpty) {
        return results[0]['formatted_address'] as String;
      }
      return null;
    } catch (e) {
      debugPrint('Reverse geocoding error: $e');
      return null;
    }
  }

  /// Geocode an address (kept for backward compatibility if needed)
  Future<LatLng?> geocodeAddress(String address) async {
    try {
      final res = await _dio.get(
        ApiConfig.geocodeUrl,
        queryParameters: {
          'address': address,
          'key': ApiConfig.googleMapsApiKey,
        },
      );

      final results = res.data['results'] as List<dynamic>?;
      if (results != null && results.isNotEmpty) {
        final location = results[0]['geometry']['location'];
        final lat = (location['lat'] as num).toDouble();
        final lng = (location['lng'] as num).toDouble();
        return LatLng(lat, lng);
      }
      return null;
    } catch (e) {
      debugPrint('Geocoding error: $e');
      return null;
    }
  }

  /// Decode Google Maps polyline encoding
  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0;
    int len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }

    return points;
  }

  void dispose() {
    _dio.close();
  }
}

/// Result from directions API
class DirectionsResult {
  final List<LatLng> polylinePoints;
  final String distanceText;
  final int distanceMeters;
  final String durationText;
  final int durationSeconds;
  final String startAddress;
  final String endAddress;

  DirectionsResult({
    required this.polylinePoints,
    required this.distanceText,
    required this.distanceMeters,
    required this.durationText,
    required this.durationSeconds,
    required this.startAddress,
    required this.endAddress,
  });
}

/// Custom exception for directions errors
class DirectionsException implements Exception {
  final String message;
  DirectionsException(this.message);

  @override
  String toString() => message;
}

/// Place autocomplete prediction
class PlaceAutocompletePrediction {
  final String placeId;
  final String description;
  final String mainText;
  final String? secondaryText;

  PlaceAutocompletePrediction({
    required this.placeId,
    required this.description,
    required this.mainText,
    this.secondaryText,
  });

  /// Create from New Places API response
  factory PlaceAutocompletePrediction.fromNewApi(Map<String, dynamic> json) {
    final prediction = json['placePrediction'] as Map<String, dynamic>;
    final text = prediction['text'] as Map<String, dynamic>?;
    final structuredFormat =
        prediction['structuredFormat'] as Map<String, dynamic>?;

    // Extract main and secondary text from structuredFormat
    final mainTextObj = structuredFormat?['mainText'] as Map<String, dynamic>?;
    final secondaryTextObj =
        structuredFormat?['secondaryText'] as Map<String, dynamic>?;

    final mainText =
        mainTextObj?['text'] as String? ?? text?['text'] as String? ?? '';
    final secondaryText = secondaryTextObj?['text'] as String?;
    final fullDescription = text?['text'] as String? ?? '';

    return PlaceAutocompletePrediction(
      placeId: prediction['placeId'] as String? ?? '',
      description: fullDescription,
      mainText: mainText,
      secondaryText: secondaryText,
    );
  }

  /// Create from Legacy Places API response
  factory PlaceAutocompletePrediction.fromLegacyApi(Map<String, dynamic> json) {
    final structuredFormatting =
        json['structured_formatting'] as Map<String, dynamic>?;

    return PlaceAutocompletePrediction(
      placeId: json['place_id'] as String? ?? '',
      description: json['description'] as String? ?? '',
      mainText:
          structuredFormatting?['main_text'] as String? ??
          json['description'] as String? ??
          '',
      secondaryText: structuredFormatting?['secondary_text'] as String?,
    );
  }
}

/// Place details
class PlaceDetails {
  final String placeId;
  final String name;
  final String formattedAddress;
  final double latitude;
  final double longitude;
  final List<AddressComponent>? addressComponents;

  PlaceDetails({
    required this.placeId,
    required this.name,
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    this.addressComponents,
  });

  /// Create from New Places API response
  factory PlaceDetails.fromNewApi(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>;
    final addressComponents = json['addressComponents'] as List<dynamic>?;

    return PlaceDetails(
      placeId: json['id'] as String? ?? '',
      name: json['displayName']?['text'] as String? ?? '',
      formattedAddress: json['formattedAddress'] as String? ?? '',
      latitude: (location['latitude'] as num).toDouble(),
      longitude: (location['longitude'] as num).toDouble(),
      addressComponents: addressComponents
          ?.map((c) => AddressComponent.fromNewApi(c as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Create from Legacy Places API response
  factory PlaceDetails.fromLegacyApi(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>;
    final location = geometry['location'] as Map<String, dynamic>;
    final addressComponents = json['address_components'] as List<dynamic>?;

    return PlaceDetails(
      placeId: json['place_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      formattedAddress: json['formatted_address'] as String? ?? '',
      latitude: (location['lat'] as num).toDouble(),
      longitude: (location['lng'] as num).toDouble(),
      addressComponents: addressComponents
          ?.map(
            (c) => AddressComponent.fromLegacyApi(c as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  /// Convert to LocationData model
  LocationData toLocationData() {
    return LocationData(
      address: formattedAddress,
      latitude: latitude,
      longitude: longitude,
    );
  }
}

/// Address component
class AddressComponent {
  final String longName;
  final String shortName;
  final List<String> types;

  AddressComponent({
    required this.longName,
    required this.shortName,
    required this.types,
  });

  factory AddressComponent.fromNewApi(Map<String, dynamic> json) {
    return AddressComponent(
      longName: json['longText'] as String? ?? '',
      shortName: json['shortText'] as String? ?? '',
      types: (json['types'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  factory AddressComponent.fromLegacyApi(Map<String, dynamic> json) {
    return AddressComponent(
      longName: json['long_name'] as String? ?? '',
      shortName: json['short_name'] as String? ?? '',
      types: (json['types'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }
}
