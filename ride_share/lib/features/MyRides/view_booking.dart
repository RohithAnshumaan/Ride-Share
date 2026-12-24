import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_share/common/models/location_model.dart';
import 'package:ride_share/common/services/booking_service.dart';
import 'package:ride_share/common/services/maps_service.dart';
import 'package:ride_share/common/services/ride_service.dart';

class ViewBookingPage extends StatefulWidget {
  final String rideId;

  const ViewBookingPage({super.key, required this.rideId});

  @override
  State<ViewBookingPage> createState() => _ViewBookingPageState();
}

class _ViewBookingPageState extends State<ViewBookingPage> {
  final RideService _rideService = RideService();
  final BookingService _bookingService = BookingService();
  final MapsService _mapsService = MapsService();

  Map<String, dynamic>? _rideDetails;
  List<dynamic> _coRiders = [];
  bool _isLoading = true;
  String? _error;

  // Map-related state
  GoogleMapController? _mapController;
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    _loadRideDetails();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadRideDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final details = await _rideService.getRideDetails(widget.rideId);

      setState(() {
        _rideDetails = details;
        _isLoading = false;
      });

      // Load route on map
      _loadRoute();

      // Load co-riders
      _loadCoRiders();
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCoRiders() async {
    try {
      final bookings = await _bookingService.getRideBookings(widget.rideId);

      // Filter only confirmed bookings
      final confirmedBookings = bookings
          .where(
            (b) =>
                b['status'] == 'CONFIRMED' ||
                b['status'] == 'PICKED_UP' ||
                b['status'] == 'DROPPED_OFF',
          )
          .toList();

      setState(() {
        _coRiders = confirmedBookings;
      });
    } catch (e) {
      // Don't show error for co-riders, just leave list empty
    }
  }

  Future<void> _loadRoute() async {
    if (_rideDetails == null) return;

    final startLat = _rideDetails!['startLatitude'];
    final startLng = _rideDetails!['startLongitude'];
    final endLat = _rideDetails!['endLatitude'];
    final endLng = _rideDetails!['endLongitude'];
    final startAddress = _rideDetails!['startAddress']?.toString() ?? '';
    final endAddress = _rideDetails!['endAddress']?.toString() ?? '';

    if (startLat == null ||
        startLng == null ||
        endLat == null ||
        endLng == null) {
      return;
    }

    setState(() {
      _isLoadingRoute = true;
    });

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

  String _formatDate(String? dateTimeStr) {
    if (dateTimeStr == null || dateTimeStr.isEmpty) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateTimeStr);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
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

  @override
  Widget build(BuildContext context) {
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
          'Booking Details',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2563EB)),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 60, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadRideDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    if (_rideDetails == null) {
      return const Center(child: Text('No ride details available'));
    }

    final startAddress = _rideDetails!['startAddress']?.toString() ?? 'Unknown';
    final endAddress = _rideDetails!['endAddress']?.toString() ?? 'Unknown';
    final departureDate = _formatDate(
      _rideDetails!['departureTime']?.toString(),
    );
    final departureTime = _formatTime(
      _rideDetails!['departureTime']?.toString(),
    );
    final status = _rideDetails!['status']?.toString() ?? 'UNKNOWN';
    final availableSeats = _rideDetails!['availableSeats']?.toString() ?? 'N/A';
    final totalSeats =
        _rideDetails!['totalSeats']?.toString() ?? availableSeats;
    final baseFare = _rideDetails!['baseFare']?.toString() ?? 'N/A';
    final estimatedDistanceKm =
        _rideDetails!['estimatedDistanceKm']?.toString() ?? 'N/A';
    final estimatedDurationMinutes =
        _rideDetails!['estimatedDurationMinutes']?.toString() ?? 'N/A';
    final driverName =
        _rideDetails!['driverName']?.toString() ?? 'Unknown Driver';
    final driverRating = _rideDetails!['driverRating']?.toString();
    final vehicleType = _rideDetails!['vehicleType']?.toString();
    final vehicleModel = _rideDetails!['vehicleModel']?.toString();
    final vehicleColor = _rideDetails!['vehicleColor']?.toString();
    final vehicleNumber = _rideDetails!['vehicleNumber']?.toString();

    return RefreshIndicator(
      onRefresh: _loadRideDetails,
      color: const Color(0xFF2563EB),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Map View
            _buildMapView(),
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
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Color(0xFF2563EB),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Container(
                            width: 2,
                            height: 50,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: Colors.grey.shade300,
                          ),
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
                                  startAddress,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),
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
                                  endAddress,
                                  style: const TextStyle(
                                    fontSize: 15,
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
            const SizedBox(height: 16),
            _buildSection(
              context,
              title: 'Timing',
              icon: Icons.schedule,
              child: Column(
                children: [
                  _buildDetailRow('Date', departureDate),
                  const SizedBox(height: 12),
                  _buildDetailRow('Time', departureTime),
                ],
              ),
            ),

            // Driver Information
            const SizedBox(height: 16),
            _buildSection(
              context,
              title: 'Driver Information',
              icon: Icons.person,
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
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
                              fontSize: 24,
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
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            if (driverRating != null)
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
                                      fontSize: 13,
                                      color: Colors.grey.shade700,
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

            // Vehicle Information
            if (vehicleType != null || vehicleModel != null) ...[
              const SizedBox(height: 16),
              _buildSection(
                context,
                title: 'Vehicle Information',
                icon: Icons.directions_car,
                child: Column(
                  children: [
                    if (vehicleModel != null)
                      _buildDetailRow('Model', vehicleModel),
                    if (vehicleType != null) ...[
                      const SizedBox(height: 12),
                      _buildDetailRow('Type', vehicleType),
                    ],
                    if (vehicleColor != null) ...[
                      const SizedBox(height: 12),
                      _buildDetailRow('Color', vehicleColor),
                    ],
                    if (vehicleNumber != null) ...[
                      const SizedBox(height: 12),
                      _buildDetailRow('Number', vehicleNumber),
                    ],
                  ],
                ),
              ),
            ],

            // Fare & Seats Information
            const SizedBox(height: 16),
            _buildSection(
              context,
              title: 'Fare & Seats',
              icon: Icons.currency_rupee,
              child: Column(
                children: [
                  _buildDetailRow('Base Fare', '₹$baseFare'),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    'Available Seats',
                    '$availableSeats / $totalSeats',
                  ),
                ],
              ),
            ),

            // Co-Riders Section
            if (_coRiders.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSection(
                context,
                title: 'Co-Riders (${_coRiders.length})',
                icon: Icons.people,
                child: Column(
                  children: _coRiders.asMap().entries.map((entry) {
                    final index = entry.key;
                    final rider = entry.value;
                    return Column(
                      children: [
                        if (index > 0) const Divider(height: 24),
                        _buildCoRiderTile(rider),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMapView() {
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
                  _rideDetails!['startLatitude'] != null
                      ? double.parse(_rideDetails!['startLatitude'].toString())
                      : 0.0,
                  _rideDetails!['startLongitude'] != null
                      ? double.parse(_rideDetails!['startLongitude'].toString())
                      : 0.0,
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
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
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
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildCoRiderTile(dynamic rider) {
    final riderName = rider['riderName']?.toString() ?? 'Unknown Rider';
    final pickupAddress = rider['pickupAddress']?.toString() ?? 'N/A';
    final dropoffAddress = rider['dropoffAddress']?.toString() ?? 'N/A';
    final status = rider['status']?.toString() ?? 'UNKNOWN';
    final fare = rider['fare']?.toString();

    Color statusColor;
    switch (status) {
      case 'CONFIRMED':
        statusColor = Colors.green;
        break;
      case 'PICKED_UP':
        statusColor = Colors.purple;
        break;
      case 'DROPPED_OFF':
        statusColor = Colors.grey;
        break;
      default:
        statusColor = Colors.blue;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      riderName.isNotEmpty ? riderName[0].toUpperCase() : 'R',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      riderName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    if (fare != null)
                      Text(
                        '₹$fare',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2563EB),
                    shape: BoxShape.circle,
                  ),
                ),
                Container(width: 1, height: 20, color: Colors.grey.shade300),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.red.shade400,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pickupAddress,
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    dropoffAddress,
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
