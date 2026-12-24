import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_share/common/services/ride_service.dart';
import 'package:ride_share/common/services/booking_service.dart';
import 'package:ride_share/common/services/maps_service.dart';
import 'package:ride_share/common/models/location_model.dart';
import 'package:ride_share/features/MyRides/rider_details.dart';

class GetRideDetailsPage extends StatefulWidget {
  final String rideId;

  const GetRideDetailsPage({super.key, required this.rideId});

  @override
  State<GetRideDetailsPage> createState() => _GetRideDetailsPageState();
}

class _GetRideDetailsPageState extends State<GetRideDetailsPage> {
  final RideService _rideService = RideService();
  final BookingService _bookingService = BookingService();
  final MapsService _mapsService = MapsService();
  Map<String, dynamic>? _rideDetails;
  bool _isLoading = true;
  String? _error;

  List<dynamic> _bookings = [];
  bool _showBookings = false;
  bool _isLoadingBookings = false;
  String? _bookingsError;
  String _selectedStatus = 'PENDING';
  final Map<String, String> _statusLabels = {
    'PENDING': 'Booking request submitted, awaiting driver approval',
    'CONFIRMED': 'Driver accepted the booking',
    'PICKED_UP': 'Passenger picked up by driver',
    'DROPPED_OFF': 'Passenger dropped off at destination',
    'REJECTED': 'Driver rejected the booking request',
    'CANCELLED': 'Booking cancelled by rider or driver',
    'NO_SHOW': 'Passenger didn\'t show up at pickup point',
  };

  // Map-related state
  GoogleMapController? _mapController;
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};
  bool _isLoadingRoute = false;

  // Scroll controller for auto-scrolling
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _bookingsSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadRideDetails();
  }

  Future<void> _loadRideDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      print('\n========== FETCHING RIDE DETAILS ==========');
      print('Ride ID: ${widget.rideId}');

      final details = await _rideService.getRideDetails(widget.rideId);

      print('\n========== RIDE DETAILS FETCHED ==========');
      print('Ride Details: $details');
      print('=========================================\n');

      setState(() {
        _rideDetails = details;
        _isLoading = false;
      });

      // Load route on map
      _loadRoute();
    } catch (e) {
      print('\n========== ERROR FETCHING RIDE DETAILS ==========');
      print('Error: $e');
      print('=================================================\n');

      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String _formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null || dateTimeStr.isEmpty) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateTimeStr);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateTimeStr;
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
    switch (status) {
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
        return Colors.orange;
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
          'Ride Details',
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

    return RefreshIndicator(
      onRefresh: _loadRideDetails,
      color: const Color(0xFF2563EB),
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Map View
            _buildMapView(),
            const SizedBox(height: 16),
            // Status Card
            _buildStatusCard(),
            const SizedBox(height: 16),
            // Route Card
            _buildRouteCard(),
            const SizedBox(height: 16),
            // Trip Details Card
            _buildTripDetailsCard(),
            const SizedBox(height: 16),
            // Driver Details Card (if available)
            if (_rideDetails!['driver'] != null) _buildDriverCard(),
            const SizedBox(height: 16),
            // Booking Status Dropdown
            _buildBookingStatusDropdown(),
            // Bookings Section
            if (_showBookings) ...[
              const SizedBox(height: 16),
              Container(
                key: _bookingsSectionKey,
                child: _buildBookingsSection(),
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

  Widget _buildStatusCard() {
    final status = _rideDetails!['status']?.toString() ?? 'UNKNOWN';
    final statusColor = _getStatusColor(status);

    return Container(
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Status',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: statusColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteCard() {
    final startAddress = _rideDetails!['startAddress']?.toString() ?? 'Unknown';
    final endAddress = _rideDetails!['endAddress']?.toString() ?? 'Unknown';

    return Container(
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
          const Text(
            'Route',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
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
                  Container(width: 2, height: 40, color: Colors.grey.shade300),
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
                    const Text(
                      'Start Location',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      startAddress,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'End Location',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      endAddress,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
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
    );
  }

  Widget _buildTripDetailsCard() {
    final departureDate = _formatDate(
      _rideDetails!['departureTime']?.toString(),
    );
    final departureTime = _formatTime(
      _rideDetails!['departureTime']?.toString(),
    );
    final availableSeats = _rideDetails!['availableSeats']?.toString() ?? 'N/A';
    final maxDetourKm = _rideDetails!['maxDetourKm']?.toString() ?? 'N/A';
    final notes = _rideDetails!['notes']?.toString();
    final createdAt = _formatDateTime(_rideDetails!['createdAt']?.toString());

    return Container(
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
          const Text(
            'Trip Details',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow(
            Icons.calendar_today,
            'Departure Date',
            departureDate,
          ),
          const SizedBox(height: 12),
          _buildDetailRow(Icons.access_time, 'Departure Time', departureTime),
          const SizedBox(height: 12),
          _buildDetailRow(Icons.event_seat, 'Available Seats', availableSeats),
          const SizedBox(height: 12),
          _buildDetailRow(Icons.explore, 'Max Detour', '$maxDetourKm km'),
          const SizedBox(height: 12),
          _buildDetailRow(Icons.schedule, 'Created At', createdAt),
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            const Text(
              'Notes',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              notes,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDriverCard() {
    final driver = _rideDetails!['driver'] as Map<String, dynamic>;
    final firstName = driver['firstName']?.toString() ?? '';
    final lastName = driver['lastName']?.toString() ?? '';
    final fullName = '$firstName $lastName'.trim();
    final email = driver['email']?.toString() ?? 'N/A';
    final phoneNumber = driver['phoneNumber']?.toString() ?? 'N/A';

    return Container(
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
          const Text(
            'Driver Information',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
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
                    fullName.isNotEmpty ? fullName[0].toUpperCase() : 'D',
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
                      fullName.isNotEmpty ? fullName : 'Driver',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    if (phoneNumber != 'N/A')
                      Text(
                        phoneNumber,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Flexible(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _loadBookings() async {
    setState(() {
      _isLoadingBookings = true;
      _bookingsError = null;
    });

    try {
      print('\n========== FETCHING BOOKING REQUESTS ==========');
      print('Ride ID: ${widget.rideId}');

      final bookings = await _bookingService.getRideBookings(widget.rideId);

      print('\n========== BOOKING REQUESTS FETCHED ==========');
      print('Number of bookings: ${bookings.length}');
      print('Bookings: $bookings');
      print('=============================================\n');

      setState(() {
        _bookings = bookings;
        _isLoadingBookings = false;
      });
    } catch (e) {
      print('\n========== ERROR FETCHING BOOKING REQUESTS ==========');
      print('Error: $e');
      print('====================================================\n');

      setState(() {
        _bookingsError = e.toString().replaceAll('Exception: ', '');
        _isLoadingBookings = false;
      });
    }
  }

  Widget _buildBookingsSection() {
    if (_isLoadingBookings) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: const Center(
          child: CircularProgressIndicator(color: Color(0xFF2563EB)),
        ),
      );
    }

    if (_bookingsError != null) {
      return Container(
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
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
            const SizedBox(height: 12),
            Text(
              _bookingsError!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: _loadBookings, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_bookings.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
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
          children: [
            Icon(
              Icons.event_seat_outlined,
              size: 48,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 12),
            Text(
              'No booking requests yet',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    final filteredBookings = _bookings
        .where((b) => b['status'] == _selectedStatus)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (filteredBookings.isEmpty) Text('No bookings with this status.'),
        ...filteredBookings
            .map((booking) => _buildBookingTile(booking))
            .toList(),
      ],
    );
  }

  Widget _buildBookingStatusDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Booking Status',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: _statusLabels.keys.map((status) {
                  return DropdownMenuItem<String>(
                    value: status,
                    child: Text(status, style: const TextStyle(fontSize: 13)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedStatus = value;
                      _showBookings = true;
                    });
                    _loadBookings();
                    // Scroll to bookings section after a short delay
                    Future.delayed(const Duration(milliseconds: 300), () {
                      if (_bookingsSectionKey.currentContext != null) {
                        Scrollable.ensureVisible(
                          _bookingsSectionKey.currentContext!,
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeInOut,
                        );
                      }
                    });
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBookingTile(dynamic booking) {
    final riderName = booking['riderName']?.toString() ?? 'Unknown Rider';
    final riderRating = booking['riderRating']?.toString();
    final pickupAddress = booking['pickupAddress']?.toString() ?? 'N/A';
    final dropoffAddress = booking['dropoffAddress']?.toString() ?? 'N/A';
    final status = booking['status']?.toString() ?? 'UNKNOWN';
    final fare =
        booking['fareAmount']?.toString() ??
        booking['fare']?.toString() ??
        'N/A';
    final pickupDetourKm = booking['pickupDetourKm']?.toString();

    Color statusColor;
    switch (status) {
      case 'PENDING':
        statusColor = Colors.orange;
        break;
      case 'CONFIRMED':
        statusColor = Colors.green;
        break;
      case 'REJECTED':
        statusColor = Colors.red;
        break;
      case 'CANCELLED':
        statusColor = Colors.grey;
        break;
      default:
        statusColor = Colors.blue;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with profile, name, rating and status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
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
                          riderName.isNotEmpty
                              ? riderName[0].toUpperCase()
                              : 'R',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            riderName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              if (riderRating != null) ...[
                                const Icon(
                                  Icons.star,
                                  size: 14,
                                  color: Colors.amber,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  riderRating,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '•',
                                  style: TextStyle(color: Colors.grey.shade400),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Text(
                                '₹$fare',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF2563EB),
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
          // Pickup and dropoff + detour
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
                  Container(width: 1, height: 24, color: Colors.grey.shade300),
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
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pickupAddress,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (pickupDetourKm != null && pickupDetourKm.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0, bottom: 2.0),
                        child: Text(
                          'Pickup Detour: $pickupDetourKm km',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.deepPurple,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      dropoffAddress,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // More Info button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final result = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RiderDetailsPage(
                      bookingDetails: booking,
                      rideStartAddress:
                          _rideDetails!['startAddress']?.toString() ??
                          'Unknown',
                      rideStartLatitude: _rideDetails!['startLatitude'] != null
                          ? double.parse(
                              _rideDetails!['startLatitude'].toString(),
                            )
                          : 0.0,
                      rideStartLongitude:
                          _rideDetails!['startLongitude'] != null
                          ? double.parse(
                              _rideDetails!['startLongitude'].toString(),
                            )
                          : 0.0,
                    ),
                  ),
                );
                // Reload bookings if action was taken
                if (result == true) {
                  _loadBookings();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Booking updated successfully'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.info_outline, size: 16),
              label: const Text('More Info'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF2563EB),
                side: const BorderSide(color: Color(0xFF2563EB)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
