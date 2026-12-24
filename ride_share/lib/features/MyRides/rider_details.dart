import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_share/common/models/location_model.dart';
import 'package:ride_share/common/services/booking_service.dart';
import 'package:ride_share/common/services/maps_service.dart';

class RiderDetailsPage extends StatefulWidget {
  final Map<String, dynamic> bookingDetails;
  final String rideStartAddress;
  final double rideStartLatitude;
  final double rideStartLongitude;

  const RiderDetailsPage({
    super.key,
    required this.bookingDetails,
    required this.rideStartAddress,
    required this.rideStartLatitude,
    required this.rideStartLongitude,
  });

  @override
  State<RiderDetailsPage> createState() => _RiderDetailsPageState();
}

class _RiderDetailsPageState extends State<RiderDetailsPage> {
  final BookingService _bookingService = BookingService();
  final MapsService _mapsService = MapsService();

  GoogleMapController? _mapController;
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};
  bool _isLoadingRoute = true;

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
    final pickupLat = widget.bookingDetails['pickupLatitude'];
    final pickupLng = widget.bookingDetails['pickupLongitude'];
    final pickupAddress =
        widget.bookingDetails['pickupAddress']?.toString() ?? '';

    if (pickupLat == null || pickupLng == null) {
      setState(() {
        _isLoadingRoute = false;
      });
      return;
    }

    try {
      final directions = await _mapsService.getDirections(
        origin: LocationData(
          address: widget.rideStartAddress,
          latitude: widget.rideStartLatitude,
          longitude: widget.rideStartLongitude,
        ),
        destination: LocationData(
          address: pickupAddress,
          latitude: double.parse(pickupLat.toString()),
          longitude: double.parse(pickupLng.toString()),
        ),
      );

      if (directions != null && mounted) {
        setState(() {
          _polylines = {
            Polyline(
              polylineId: const PolylineId('route'),
              points: directions.polylinePoints,
              color: const Color(0xFF2563EB),
              width: 4,
            ),
          };
          _markers = {
            Marker(
              markerId: const MarkerId('driver_start'),
              position: LatLng(
                widget.rideStartLatitude,
                widget.rideStartLongitude,
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen,
              ),
              infoWindow: InfoWindow(
                title: 'Driver Start',
                snippet: widget.rideStartAddress,
              ),
            ),
            Marker(
              markerId: const MarkerId('rider_pickup'),
              position: LatLng(
                double.parse(pickupLat.toString()),
                double.parse(pickupLng.toString()),
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueOrange,
              ),
              infoWindow: InfoWindow(
                title: 'Rider Pickup',
                snippet: pickupAddress,
              ),
            ),
          };
          _isLoadingRoute = false;
        });

        // Fit map to show entire route
        if (_mapController != null && directions.polylinePoints.isNotEmpty) {
          _fitMapToRoute(directions.polylinePoints);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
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

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'PENDING':
        return Colors.orange;
      case 'CONFIRMED':
        return Colors.green;
      case 'REJECTED':
        return Colors.red;
      case 'CANCELLED':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingId = widget.bookingDetails['bookingId']?.toString() ?? 'N/A';
    final riderName =
        widget.bookingDetails['riderName']?.toString() ?? 'Unknown Rider';
    final riderPhone = widget.bookingDetails['riderPhone']?.toString() ?? 'N/A';
    final riderRating = widget.bookingDetails['riderRating']?.toString();
    final pickupAddress =
        widget.bookingDetails['pickupAddress']?.toString() ?? 'N/A';
    final dropoffAddress =
        widget.bookingDetails['dropoffAddress']?.toString() ?? 'N/A';
    final fare =
        widget.bookingDetails['fareAmount']?.toString() ??
        widget.bookingDetails['fare']?.toString() ??
        'N/A';
    final pickupDetour =
        widget.bookingDetails['pickupDetourKm']?.toString() ??
        widget.bookingDetails['pickupDetour']?.toString() ??
        'N/A';
    final riderNotes = widget.bookingDetails['riderNotes']?.toString();
    final preferredSeat = widget.bookingDetails['preferredSeat']?.toString();
    final status = widget.bookingDetails['status']?.toString() ?? 'UNKNOWN';

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Rider Details',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Map View
            Container(
              height: 250,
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
                  : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: LatLng(
                          widget.rideStartLatitude,
                          widget.rideStartLongitude,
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
            const SizedBox(height: 16),

            // Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: _getStatusColor(status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _getStatusColor(status).withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: _getStatusColor(status),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Status: ${status.replaceAll('_', ' ')}',
                    style: TextStyle(
                      color: _getStatusColor(status),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Rider Information
            _buildSection(
              context,
              title: 'Rider Information',
              icon: Icons.person,
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            riderName.isNotEmpty
                                ? riderName[0].toUpperCase()
                                : 'R',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              riderName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (riderRating != null)
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    size: 18,
                                    color: Colors.amber,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    riderRating,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  _buildDetailRow('Phone Number', riderPhone),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Route Information
            _buildSection(
              context,
              title: 'Route',
              icon: Icons.route,
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: Color(0xFF2563EB),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Container(
                            width: 2,
                            height: 40,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: Colors.grey.shade300,
                          ),
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Colors.red.shade400,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pickup',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  pickupAddress,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Dropoff',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dropoffAddress,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Booking Details
            _buildSection(
              context,
              title: 'Booking Details',
              icon: Icons.info_outline,
              child: Column(
                children: [
                  _buildDetailRow('Booking ID', bookingId),
                  const SizedBox(height: 12),
                  _buildDetailRow('Fare Amount', '₹$fare'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Pickup Detour', '$pickupDetour km'),
                  if (preferredSeat != null) ...[
                    const SizedBox(height: 12),
                    _buildDetailRow('Preferred Seat', preferredSeat),
                  ],
                ],
              ),
            ),

            // Rider Notes
            if (riderNotes != null && riderNotes.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSection(
                context,
                title: 'Rider Notes',
                icon: Icons.note,
                child: Text(
                  riderNotes,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: status == 'PENDING'
                        ? () => _confirmBooking(bookingId)
                        : null,
                    icon: const Icon(Icons.check_circle, size: 20),
                    label: const Text('Confirm Booking'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: status == 'PENDING'
                        ? () => _rejectBooking(bookingId)
                        : null,
                    icon: const Icon(Icons.cancel, size: 20),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      disabledForegroundColor: Colors.grey.shade400,
                      side: BorderSide(
                        color: status == 'PENDING'
                            ? Colors.red
                            : Colors.grey.shade300,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF2563EB)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Future<void> _confirmBooking(String bookingId) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF2563EB)),
      ),
    );

    try {
      await _bookingService.confirmBooking(bookingId);

      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context, rootNavigator: true).pop();

      // Go back to previous screen with success result
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context, rootNavigator: true).pop();

      // Show error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _rejectBooking(String bookingId) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF2563EB)),
      ),
    );

    try {
      await _bookingService.rejectBooking(bookingId);

      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context, rootNavigator: true).pop();

      // Go back to previous screen with success result
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context, rootNavigator: true).pop();

      // Show error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
