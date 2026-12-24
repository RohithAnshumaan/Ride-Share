import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_share/common/models/location_model.dart';
import 'package:ride_share/common/services/maps_service.dart';
import 'package:ride_share/common/services/booking_service.dart';
import 'package:ride_share/common/services/ride_service.dart';

class GPSTrackingPage extends StatefulWidget {
  final String bookingId;
  final LocationData driverStart;
  final LocationData riderPickup;
  final dynamic rideId;

  const GPSTrackingPage({
    super.key,
    required this.rideId,
    required this.bookingId,
    required this.driverStart,
    required this.riderPickup,
  });

  @override
  State<GPSTrackingPage> createState() => _GPSTrackingPageState();
}

class _GPSTrackingPageState extends State<GPSTrackingPage> {
  final MapsService _mapsService = MapsService();
  final BookingService _bookingService = BookingService();
  final RideService _rideService = RideService();

  GoogleMapController? _mapController;
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};
  bool _isLoadingRoute = true;
  bool _isMarkingPickup = false;
  bool _isArriving = false;
  bool _hasArrivedAtPickup = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadRoute() async {
    setState(() {
      _isLoadingRoute = true;
      _error = null;
    });

    try {
      final directions = await _mapsService.getDirections(
        origin: widget.driverStart,
        destination: widget.riderPickup,
      );

      if (directions != null && mounted) {
        setState(() {
          _polylines = {
            Polyline(
              polylineId: const PolylineId('route'),
              points: directions.polylinePoints,
              color: const Color(0xFF2563EB),
              width: 5,
            ),
          };
          _markers = {
            Marker(
              markerId: const MarkerId('driverStart'),
              position: LatLng(
                widget.driverStart.latitude,
                widget.driverStart.longitude,
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen,
              ),
              infoWindow: const InfoWindow(title: 'Driver Start'),
            ),
            Marker(
              markerId: const MarkerId('riderPickup'),
              position: LatLng(
                widget.riderPickup.latitude,
                widget.riderPickup.longitude,
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueOrange,
              ),
              infoWindow: const InfoWindow(title: 'Rider Pickup'),
            ),
          };
          _isLoadingRoute = false;
        });

        if (_mapController != null && directions.polylinePoints.isNotEmpty) {
          _fitMapToRoute(directions.polylinePoints);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoadingRoute = false;
        });
      }
    }
  }

  void _fitMapToRoute(List<LatLng> points) {
    if (points.isEmpty) return;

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

    _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
  }

  Future<void> _handleArrivedAtPickup() async {
    setState(() {
      _isArriving = true;
    });

    try {
      // You need a rideId here; typically it comes from booking or from previous page.
      // Assuming BookingService can give rideId from bookingId or you pass rideId in this page.
      // Replace `rideIdFromBooking` with your actual implementation.

      await _rideService.updateRideStatus(
        widget.rideId,
        status: 'ARRIVED_AT_PICKUP',
      );

      if (!mounted) return;

      setState(() {
        _isArriving = false;
        _hasArrivedAtPickup = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Arrived at pickup.'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isArriving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating ride status: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _handleMarkPickup() async {
    setState(() {
      _isMarkingPickup = true;
    });

    try {
      // Call API and get updated booking
      final updatedBooking = await _bookingService.markPickedUp(
        widget.bookingId,
      );
      // updatedBooking is your RideBookingResponse with status = PICKED_UP

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rider picked up successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // Pop and return updated booking instead of just true
        Navigator.of(context).pop(updatedBooking);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isMarkingPickup = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final markPickupEnabled =
        _hasArrivedAtPickup && !_isMarkingPickup; // locked until arrived

    return Scaffold(
      appBar: AppBar(title: const Text('GPS Tracking')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: _isLoadingRoute
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF2563EB),
                      ),
                    )
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Error loading route',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _loadRoute,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: LatLng(
                          widget.driverStart.latitude,
                          widget.driverStart.longitude,
                        ),
                        zoom: 12,
                      ),
                      onMapCreated: (controller) {
                        _mapController = controller;
                        if (_polylines.isNotEmpty) {
                          _fitMapToRoute(_polylines.first.points);
                        }
                      },
                      polylines: _polylines,
                      markers: _markers,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      mapToolbarEnabled: false,
                      compassEnabled: false,
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isArriving ? null : _handleArrivedAtPickup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: Colors.grey,
                    ),
                    child: _isArriving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Arrived at pickup',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: markPickupEnabled ? _handleMarkPickup : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: Colors.grey,
                    ),
                    child: _isMarkingPickup
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Mark pickup',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
