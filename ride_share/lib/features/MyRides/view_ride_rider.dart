import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_share/common/models/location_model.dart';
import 'package:ride_share/common/services/booking_service.dart';
import 'package:ride_share/common/services/maps_service.dart';
import 'package:ride_share/features/home/main_navigation.dart';

class ViewRideRiderPage extends StatefulWidget {
  final Map<String, dynamic> rideDetails;
  final LocationData riderPickupLocation;
  final LocationData riderDropoffLocation;

  const ViewRideRiderPage({
    super.key,
    required this.rideDetails,
    required this.riderPickupLocation,
    required this.riderDropoffLocation,
  });

  @override
  State<ViewRideRiderPage> createState() => _ViewRideRiderPageState();
}

class _ViewRideRiderPageState extends State<ViewRideRiderPage> {
  final BookingService _bookingService = BookingService();
  final MapsService _mapsService = MapsService();
  bool _isCheckingEligibility = false;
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
    final startLat = widget.rideDetails['startLatitude'];
    final startLng = widget.rideDetails['startLongitude'];
    final endLat = widget.rideDetails['endLatitude'];
    final endLng = widget.rideDetails['endLongitude'];
    final startAddress = widget.rideDetails['startAddress']?.toString() ?? '';
    final endAddress = widget.rideDetails['endAddress']?.toString() ?? '';

    if (startLat == null ||
        startLng == null ||
        endLat == null ||
        endLng == null) {
      setState(() {
        _isLoadingRoute = false;
      });
      return;
    }

    try {
      final directions = await _mapsService.getDirections(
        origin: LocationData(
          address: startAddress,
          latitude: double.parse(startLat.toString()),
          longitude: double.parse(startLng.toString()),
        ),
        destination: LocationData(
          address: endAddress,
          latitude: double.parse(endLat.toString()),
          longitude: double.parse(endLng.toString()),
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
              markerId: const MarkerId('start'),
              position: LatLng(
                double.parse(startLat.toString()),
                double.parse(startLng.toString()),
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen,
              ),
              infoWindow: InfoWindow(title: 'Start', snippet: startAddress),
            ),
            Marker(
              markerId: const MarkerId('end'),
              position: LatLng(
                double.parse(endLat.toString()),
                double.parse(endLng.toString()),
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueRed,
              ),
              infoWindow: InfoWindow(title: 'End', snippet: endAddress),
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

  Widget _buildMapView() {
    final startLat = widget.rideDetails['startLatitude'];
    final startLng = widget.rideDetails['startLongitude'];

    if (startLat == null || startLng == null) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 200,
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
              child: CircularProgressIndicator(color: Color(0xFF2563EB)),
            )
          : GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(
                  double.parse(startLat.toString()),
                  double.parse(startLng.toString()),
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
    );
  }

  Future<void> _handleBookRide() async {
    final rideId = widget.rideDetails['rideId']?.toString();

    if (rideId == null) {
      _showErrorDialog('Unable to book ride. Ride ID is missing.');
      return;
    }

    setState(() {
      _isCheckingEligibility = true;
    });

    try {
      // First check if user is eligible
      final canBook = await _bookingService.canBookRide(rideId);

      if (!canBook) {
        setState(() {
          _isCheckingEligibility = false;
        });
        _showIneligibleDialog();
        return;
      }

      // Create the booking using the correct parameters
      await _bookingService.createBooking(
        rideId: rideId,
        pickupLatitude: widget.riderPickupLocation.latitude,
        pickupLongitude: widget.riderPickupLocation.longitude,
        pickupAddress: widget.riderPickupLocation.address,
        dropoffLatitude: widget.riderDropoffLocation.latitude,
        dropoffLongitude: widget.riderDropoffLocation.longitude,
        dropoffAddress: widget.riderDropoffLocation.address,
      );

      setState(() {
        _isCheckingEligibility = false;
      });

      // Show success screen
      _showSuccessScreen();
    } catch (e) {
      setState(() {
        _isCheckingEligibility = false;
      });

      final errorMessage = e.toString().replaceAll('Exception: ', '');

      // Check if it's an insufficient balance error
      if (errorMessage.contains('Insufficient wallet balance') ||
          errorMessage.contains('INSUFFICIENT_BALANCE')) {
        // Extract amounts if available
        final requiredMatch = RegExp(
          r'Required: ([\d.]+)',
        ).firstMatch(errorMessage);
        final availableMatch = RegExp(
          r'Available: ([\d.]+)',
        ).firstMatch(errorMessage);

        final required = requiredMatch?.group(1) ?? 'unknown';
        final available = availableMatch?.group(1) ?? '0.00';

        _showInsufficientBalanceDialog(required, available);
      } else {
        _showErrorDialog(errorMessage);
      }
    }
  }

  void _showSuccessScreen() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle,
                  color: Colors.green.shade600,
                  size: 50,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Ride Booked Successfully!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Go to the My Rides page to view further details regarding this ride.',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade700,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    // Close dialog using root navigator
                    Navigator.of(context, rootNavigator: true).pop();
                    // Navigate to My Rides page
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => MainNavigation(initialTab: 0),
                      ),
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'OK',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showIneligibleDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.orange.shade600, size: 28),
            const SizedBox(width: 12),
            const Text('Not Eligible'),
          ],
        ),
        content: const Text(
          "Sorry, your preferences don't match the driver's requirements.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showInsufficientBalanceDialog(String required, String available) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.account_balance_wallet,
              color: Colors.orange.shade600,
              size: 28,
            ),
            const SizedBox(width: 12),
            const Expanded(child: Text('Insufficient Balance')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You don\'t have enough balance in your wallet to book this ride.',
              style: TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Required:',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      Text(
                        '₹$required',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Available:',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      Text(
                        '₹$available',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Colors.red.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet,
                    color: Colors.orange.shade700,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Please add money in your wallet and try again.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.orange.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red.shade600, size: 28),
            const SizedBox(width: 12),
            const Text('Error'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateTimeStr) {
    if (dateTimeStr == null || dateTimeStr.isEmpty) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateTimeStr);
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year}';
    } catch (e) {
      return dateTimeStr;
    }
  }

  String _formatTime(String? dateTimeStr) {
    if (dateTimeStr == null || dateTimeStr.isEmpty) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateTimeStr);
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateTimeStr;
    }
  }

  Color _getStatusColor(String? status) {
    switch (status?.toUpperCase()) {
      case 'SCHEDULED':
        return Colors.blue;
      case 'EN_ROUTE_TO_PICKUP':
        return Colors.orange;
      case 'ARRIVED_AT_PICKUP':
        return Colors.purple;
      case 'IN_PROGRESS':
        return Colors.green;
      case 'COMPLETED':
        return Colors.grey;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  String _getStatusText(String? status) {
    if (status == null) return 'Scheduled';
    return status
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) {
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final rideId = widget.rideDetails['rideId']?.toString() ?? 'N/A';
    final driverName =
        widget.rideDetails['driverName']?.toString() ?? 'Unknown Driver';
    final driverRating = widget.rideDetails['driverRating']?.toString();
    final startAddress =
        widget.rideDetails['startAddress']?.toString() ?? 'Unknown';
    final endAddress =
        widget.rideDetails['endAddress']?.toString() ?? 'Unknown';
    final departureTime = widget.rideDetails['departureTime']?.toString() ?? '';
    final availableSeats =
        widget.rideDetails['availableSeats']?.toString() ?? '0';
    final totalSeats =
        widget.rideDetails['totalSeats']?.toString() ?? availableSeats;
    final baseFare = widget.rideDetails['baseFare']?.toString() ?? 'N/A';
    final estimatedDistanceKm =
        widget.rideDetails['estimatedDistanceKm']?.toString() ?? 'N/A';
    final estimatedDurationMinutes =
        widget.rideDetails['estimatedDurationMinutes']?.toString() ?? 'N/A';
    final vehicleType = widget.rideDetails['vehicleType']?.toString();
    final vehicleModel = widget.rideDetails['vehicleModel']?.toString();
    final vehicleNumber = widget.rideDetails['vehicleNumber']?.toString();
    final vehicleColor = widget.rideDetails['vehicleColor']?.toString();
    final status = widget.rideDetails['status']?.toString();
    final driverPhone = widget.rideDetails['driverPhone']?.toString();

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
          'Ride Details',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Map View
            _buildMapView(),
            const SizedBox(height: 16),

            // Status banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: _getStatusColor(status).withOpacity(0.1),
                border: Border(
                  bottom: BorderSide(
                    color: _getStatusColor(status).withOpacity(0.3),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _getStatusColor(status),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getStatusText(status),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _getStatusColor(status),
                    ),
                  ),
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
                  Column(
                    children: [
                      // Driver Start
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const SizedBox(height: 6),
                              Container(
                                width: 12,
                                height: 12,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2563EB),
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
                                Text(
                                  'Driver Start',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  startAddress,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      // Connecting line
                      Row(
                        children: [
                          const SizedBox(width: 5),
                          Container(
                            width: 2,
                            height: 30,
                            color: Colors.grey.shade300,
                          ),
                        ],
                      ),
                      // Rider Pickup
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const SizedBox(height: 6),
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade400,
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
                                Text(
                                  'Rider Pickup',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.riderPickupLocation.address,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      // Connecting line
                      Row(
                        children: [
                          const SizedBox(width: 5),
                          Container(
                            width: 2,
                            height: 30,
                            color: Colors.grey.shade300,
                          ),
                        ],
                      ),
                      // Dropoff
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const SizedBox(height: 6),
                              Container(
                                width: 12,
                                height: 12,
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
                                Text(
                                  'Dropoff',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  endAddress,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoItem(
                        Icons.straighten,
                        '$estimatedDistanceKm km',
                        'Distance',
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey.shade300,
                      ),
                      _buildInfoItem(
                        Icons.access_time,
                        '$estimatedDurationMinutes min',
                        'Duration',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Timing Information
            _buildSection(
              context,
              title: 'Timing',
              icon: Icons.schedule,
              child: Column(
                children: [
                  _buildDetailRow(
                    'Departure Date',
                    _formatDate(departureTime),
                    Icons.calendar_today,
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    'Departure Time',
                    _formatTime(departureTime),
                    Icons.access_time,
                  ),
                ],
              ),
            ),

            // Driver Information
            _buildSection(
              context,
              title: 'Driver Information',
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
                            driverName.isNotEmpty
                                ? driverName[0].toUpperCase()
                                : 'D',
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
                              driverName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            if (driverRating != null) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    size: 16,
                                    color: Colors.amber,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    driverRating,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'rating',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (driverPhone != null) ...[
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    _buildDetailRow('Phone', driverPhone, Icons.phone),
                  ],
                ],
              ),
            ),

            // Vehicle Information
            if (vehicleType != null || vehicleModel != null)
              _buildSection(
                context,
                title: 'Vehicle Information',
                icon: Icons.directions_car,
                child: Column(
                  children: [
                    if (vehicleType != null || vehicleModel != null)
                      _buildDetailRow(
                        'Vehicle',
                        '${vehicleType ?? ''} ${vehicleModel ?? ''}'.trim(),
                        Icons.directions_car,
                      ),
                    if (vehicleNumber != null) ...[
                      const SizedBox(height: 12),
                      _buildDetailRow('Number Plate', vehicleNumber, Icons.pin),
                    ],
                    if (vehicleColor != null) ...[
                      const SizedBox(height: 12),
                      _buildDetailRow('Color', vehicleColor, Icons.palette),
                    ],
                  ],
                ),
              ),

            // Capacity & Fare
            _buildSection(
              context,
              title: 'Capacity & Fare',
              icon: Icons.payments,
              child: Column(
                children: [
                  _buildDetailRow(
                    'Available Seats',
                    '$availableSeats / $totalSeats',
                    Icons.event_seat,
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    'Base Fare',
                    '₹$baseFare',
                    Icons.currency_rupee,
                    valueColor: const Color(0xFF2563EB),
                  ),
                ],
              ),
            ),

            // Ride ID
            _buildSection(
              context,
              title: 'Additional Details',
              icon: Icons.info_outline,
              child: _buildDetailRow('Ride ID', rideId, Icons.tag),
            ),

            const SizedBox(height: 16),

            // Book Ride Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isCheckingEligibility ? null : _handleBookRide,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: _isCheckingEligibility
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'Book This Ride',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 24),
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
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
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
          ),
          const Divider(height: 1),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
    IconData icon, {
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 24, color: const Color(0xFF2563EB)),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
