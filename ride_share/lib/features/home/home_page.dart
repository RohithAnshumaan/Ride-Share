// lib/features/home/home_page.dart
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ride_share/common/widgets/home/persistent_bottom_sheet.dart';
import 'package:ride_share/common/services/maps_service.dart';
import 'package:ride_share/common/models/location_model.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  GoogleMapController? mapController;
  CameraPosition _initialPosition = const CameraPosition(
    target: LatLng(40.7128, -74.0060), // Fallback: New York
    zoom: 14.4746,
  );
  bool _locationReady = false;
  final MapsService _mapsService = MapsService();

  // Loading state
  bool _isLoadingRoute = false;
  String _loadingMessage = 'Finding route...';

  // Store current locations
  LocationData? _startLocation;
  LocationData? _endLocation;

  // Store route info
  String? _routeDistance;
  String? _routeDuration;

  // Key to preserve bottom sheet state
  final GlobalKey _bottomSheetKey = GlobalKey();

  // Polyline and markers
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
    if (_locationReady && mapController != null) {
      mapController!.animateCamera(
        CameraUpdate.newCameraPosition(_initialPosition),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('Location services are disabled');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('Location permissions denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('Location permissions permanently denied');
        return;
      }

      final Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final CameraPosition newPos = CameraPosition(
        target: LatLng(pos.latitude, pos.longitude),
        zoom: 15.0,
      );

      if (mounted) {
        setState(() {
          _initialPosition = newPos;
          _locationReady = true;
        });

        // Animate to user's location
        try {
          mapController?.animateCamera(CameraUpdate.newCameraPosition(newPos));
        } catch (e) {
          debugPrint('Map controller not ready: $e');
        }
      }
    } catch (e) {
      debugPrint('Failed to get location: $e');
    }
  }

  void _onLocationsChanged(LocationData? start, LocationData? end) {
    // Only clear if locations actually changed
    bool locationsChanged = start != _startLocation || end != _endLocation;

    setState(() {
      _startLocation = start;
      _endLocation = end;

      // Clear existing route only if locations changed
      if (locationsChanged) {
        _polylines.clear();
        _markers.clear();
        _routeDistance = null;
        _routeDuration = null;
      }
    });

    // Fetch route if both locations are set
    if (start != null && end != null) {
      _fetchAndDisplayRoute(start, end);
    }
  }

  Future<void> _fetchAndDisplayRoute(
    LocationData startLocation,
    LocationData endLocation,
  ) async {
    if (!mounted) return;

    setState(() {
      _isLoadingRoute = true;
      _loadingMessage = 'Calculating route...';
    });

    try {
      // No geocoding needed! We already have coordinates from LocationData
      final directions = await _mapsService.getDirections(
        origin: startLocation,
        destination: endLocation,
      );

      if (!mounted) return;

      if (directions == null) {
        throw DirectionsException('Unable to calculate route');
      }

      setState(() {
        // Store route info
        _routeDistance = directions.distanceText;
        _routeDuration = directions.durationText;

        // Add polyline
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: directions.polylinePoints,
            color: const Color(0xFF2563EB),
            width: 5,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
          ),
        );

        // Add start marker
        _markers.add(
          Marker(
            markerId: const MarkerId('start'),
            position: LatLng(startLocation.latitude, startLocation.longitude),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
            infoWindow: InfoWindow(
              title: 'Start',
              snippet: startLocation.address,
            ),
          ),
        );

        // Add end marker
        _markers.add(
          Marker(
            markerId: const MarkerId('end'),
            position: LatLng(endLocation.latitude, endLocation.longitude),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
            infoWindow: InfoWindow(
              title: 'Destination',
              snippet:
                  '${directions.distanceText} • ${directions.durationText}',
            ),
          ),
        );
      });

      // Animate camera to show entire route
      if (mapController != null && mounted) {
        _animateCameraToRoute(directions.polylinePoints);
      }
    } on DirectionsException catch (e) {
      debugPrint('Directions error: $e');
      if (mounted) {
        _showErrorSnackBar(e.message);
      }
    } catch (e) {
      debugPrint('Unexpected error: $e');
      if (mounted) {
        _showErrorSnackBar(
          'An unexpected error occurred while calculating the route',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRoute = false;
        });
      }
    }
  }

  void _animateCameraToRoute(List<LatLng> points) {
    if (points.isEmpty) return;

    // Calculate bounds
    double minLat = points[0].latitude;
    double maxLat = points[0].latitude;
    double minLng = points[0].longitude;
    double maxLng = points[0].longitude;

    for (var point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    // Add padding to ensure markers are visible
    mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Retry',
          textColor: Colors.white,
          onPressed: () {
            if (_startLocation != null && _endLocation != null) {
              _fetchAndDisplayRoute(_startLocation!, _endLocation!);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Google Map
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: _initialPosition,
            myLocationButtonEnabled: true,
            myLocationEnabled: true,
            polylines: _polylines,
            markers: _markers,
            padding: const EdgeInsets.only(bottom: 400),
            mapToolbarEnabled: false,
            zoomControlsEnabled: false,
          ),

          // Loading indicator
          if (_isLoadingRoute)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _loadingMessage,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Route info card (when route is displayed)
          if (_polylines.isNotEmpty && !_isLoadingRoute)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.directions_car,
                        color: Color(0xFF2563EB),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Route calculated',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          if (_routeDistance != null && _routeDuration != null)
                            Text(
                              '$_routeDistance • $_routeDuration',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Persistent Bottom Sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: PersistentBottomSheet(
              key: _bottomSheetKey,
              onLocationsChanged: _onLocationsChanged,
              routeDistance: _routeDistance,
              routeDuration: _routeDuration,
              initialStartLocation: _startLocation,
              initialEndLocation: _endLocation,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    try {
      mapController?.dispose();
    } catch (e) {
      debugPrint('Error disposing map controller: $e');
    }
    super.dispose();
  }
}
