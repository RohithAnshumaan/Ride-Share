// lib/config/api_config.dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  // API key loaded from .env file
  static String get googleMapsApiKey {
    final key = dotenv.env['GOOGLE_MAPS_API_KEY'];
    if (key == null || key.isEmpty) {
      throw Exception('GOOGLE_MAPS_API_KEY not found in .env file');
    }
    return key;
  }

  // API endpoints - Using New Places API
  // New Places API uses POST requests and different response structure
  static const String placesAutocompleteUrl =
      'https://places.googleapis.com/v1/places:autocomplete';
  static const String placeDetailsUrl =
      'https://places.googleapis.com/v1/places';

  // Legacy endpoints (still in use for geocoding and directions)
  static const String geocodeUrl =
      'https://maps.googleapis.com/maps/api/geocode/json';
  static const String directionsUrl =
      'https://maps.googleapis.com/maps/api/directions/json';

  // Legacy Places API (fallback)
  static const String legacyPlacesAutocompleteUrl =
      'https://maps.googleapis.com/maps/api/place/autocomplete/json';
  static const String legacyPlaceDetailsUrl =
      'https://maps.googleapis.com/maps/api/place/details/json';
}
