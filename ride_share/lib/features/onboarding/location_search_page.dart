// lib/features/onboarding/location_search_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_share/common/models/location_model.dart';
import 'package:ride_share/common/services/maps_service.dart';

class LocationSearchPage extends StatefulWidget {
  final bool isStart;
  final String initialQuery;

  const LocationSearchPage({
    super.key,
    this.isStart = false,
    this.initialQuery = '',
  });

  @override
  State<LocationSearchPage> createState() => _LocationSearchPageState();
}

class _LocationSearchPageState extends State<LocationSearchPage> {
  final TextEditingController _controller = TextEditingController();
  final MapsService _mapsService = MapsService();
  String? _sessionToken;

  Timer? _debounce;
  List<PlaceAutocompletePrediction> _suggestions = [];
  String? _errorMessage;
  bool _loading = false;
  bool _isSelectingPlace = false;

  @override
  void initState() {
    super.initState();
    // Generate a session token for billing optimization
    _sessionToken = DateTime.now().millisecondsSinceEpoch.toString();
    _controller.text = widget.initialQuery;
    if (_controller.text.isNotEmpty) {
      _doAutocomplete(_controller.text);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (v.trim().isNotEmpty) {
        _doAutocomplete(v.trim());
      } else {
        setState(() {
          _suggestions = [];
          _errorMessage = null;
        });
      }
    });
  }

  Future<void> _doAutocomplete(String input) async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      // Get user's current location for location biasing (optional)
      Position? userPosition;
      try {
        if (await Geolocator.isLocationServiceEnabled()) {
          final permission = await Geolocator.checkPermission();
          if (permission == LocationPermission.whileInUse ||
              permission == LocationPermission.always) {
            userPosition = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.low,
            ).timeout(const Duration(seconds: 2));
          }
        }
      } catch (e) {
        // Continue without location bias if we can't get position
        debugPrint('Could not get position for bias: $e');
      }

      final predictions = await _mapsService.getPlaceAutocomplete(
        input: input,
        sessionToken: _sessionToken,
        location: userPosition != null
            ? LatLng(userPosition.latitude, userPosition.longitude)
            : null,
        radius: 50000, // 50km radius
      );

      if (!mounted) return;

      setState(() {
        _suggestions = predictions;
        _errorMessage = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      debugPrint('Autocomplete error: $e');
      setState(() {
        _suggestions = [];
        _errorMessage = 'Failed to search locations. Please try again.';
        _loading = false;
      });
      _showError('Failed to search locations. Please try again.');
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_isSelectingPlace) return;

    setState(() => _isSelectingPlace = true);

    try {
      // Check location permissions
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied');
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Reverse geocode using new API
      final address = await _mapsService.reverseGeocode(
        pos.latitude,
        pos.longitude,
      );

      if (!mounted) return;

      final formatted = address ?? '${pos.latitude}, ${pos.longitude}';

      Navigator.of(context).pop(
        LocationData(
          address: formatted,
          latitude: pos.latitude,
          longitude: pos.longitude,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSelectingPlace = false);

      String message = 'Failed to get current location';
      if (e is Exception) {
        message = e.toString().replaceAll('Exception: ', '');
      }

      _showError(message);
    }
  }

  Future<void> _selectPlace(String placeId, String description) async {
    if (_isSelectingPlace) return;

    setState(() => _isSelectingPlace = true);

    try {
      final placeDetails = await _mapsService.getPlaceDetails(placeId);

      if (!mounted) return;

      if (placeDetails == null) {
        throw Exception('No place details found');
      }

      // Generate new session token for next search
      _sessionToken = DateTime.now().millisecondsSinceEpoch.toString();

      Navigator.of(context).pop(placeDetails.toLocationData());
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSelectingPlace = false);

      debugPrint('Place details error: $e');
      _showError('Failed to get location details. Please try again.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isStart ? 'Choose start location' : 'Choose destination',
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        titleTextStyle: const TextStyle(
          color: Colors.black87,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search field
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  hintText: 'Search for a place',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                    borderSide: const BorderSide(
                      color: Color(0xFF2563EB),
                      width: 2,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _controller.clear();
                            setState(() {
                              _suggestions = [];
                              _errorMessage = null;
                            });
                          },
                        )
                      : null,
                ),
              ),
            ),

            // Current location button (only for start location)
            if (widget.isStart)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16.0),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.my_location,
                      color: Color(0xFF2563EB),
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Use current location',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  trailing: _isSelectingPlace
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: _isSelectingPlace ? null : _useCurrentLocation,
                ),
              ),

            const SizedBox(height: 8),

            // Error message
            if (_errorMessage != null && !_loading)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Colors.red.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Results list
            Expanded(
              child: _isSelectingPlace
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Getting location details...'),
                        ],
                      ),
                    )
                  : _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _suggestions.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.location_searching,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _controller.text.isEmpty
                                  ? 'Start typing to search for a location'
                                  : 'No results found',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _suggestions.length,
                      separatorBuilder: (ctx, i) =>
                          Divider(height: 1, color: Colors.grey.shade200),
                      itemBuilder: (ctx, i) {
                        final prediction = _suggestions[i];

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.location_on,
                              color: Colors.grey.shade700,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            prediction.mainText,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 15,
                            ),
                          ),
                          subtitle:
                              prediction.secondaryText != null &&
                                  prediction.secondaryText!.isNotEmpty
                              ? Text(
                                  prediction.secondaryText!,
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13,
                                  ),
                                )
                              : null,
                          onTap: () => _selectPlace(
                            prediction.placeId,
                            prediction.description,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
