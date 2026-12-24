import 'package:flutter/material.dart';
import 'package:ride_share/common/models/location_model.dart';
import 'package:ride_share/common/services/booking_service.dart';
import 'package:ride_share/common/services/ride_service.dart';
import 'package:ride_share/features/MyRides/gps_tracking.dart';
import 'package:ride_share/common/widgets/common/loading_indicator.dart';
import 'package:ride_share/common/widgets/common/custom_snackbar.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/profile/info_item.dart';

class StartRidePage extends StatefulWidget {
  final String rideId;
  const StartRidePage({super.key, required this.rideId});

  @override
  State<StartRidePage> createState() => _StartRidePageState();
}

class _StartRidePageState extends State<StartRidePage> {
  final BookingService _bookingService = BookingService();
  final RideService _rideService = RideService();
  Map<String, dynamic>? _rideDetails;
  List<dynamic> _confirmedBookings = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchRideData();
  }

  Future<void> _fetchRideData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Fetch both ride details and bookings in parallel
      final results = await Future.wait([
        _rideService.getRideDetails(widget.rideId),
        _bookingService.getRideBookings(widget.rideId),
      ]);

      final rideDetails = results[0] as Map<String, dynamic>;
      final bookings = results[1] as List<dynamic>;

      setState(() {
        _rideDetails = rideDetails;
        // Keep both CONFIRMED and PICKED_UP bookings visible
        _confirmedBookings = bookings
            .where(
              (b) => b['status'] == 'CONFIRMED' || b['status'] == 'PICKED_UP',
            )
            .toList();
        _isLoading = false;
      });

      // After fetching, check if all are picked up
      await _checkAndUpdateRideStatus();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  /// If all bookings are PICKED_UP and ride is EN_ROUTE_TO_PICKUP,
  /// update ride status to IN_PROGRESS.
  Future<void> _checkAndUpdateRideStatus() async {
    if (_rideDetails == null) return;

    final currentRideStatus = _rideDetails!['status']?.toString();
    if (currentRideStatus != 'EN_ROUTE_TO_PICKUP') return;

    // If there are no bookings, nothing to do
    if (_confirmedBookings.isEmpty) return;

    final allPickedUp = _confirmedBookings.every(
      (b) => b['status']?.toString() == 'PICKED_UP',
    );

    if (!allPickedUp) return;

    try {
      final updatedRide = await _rideService.updateRideStatus(
        widget.rideId,
        status: 'IN_PROGRESS',
      );
      setState(() {
        _rideDetails = updatedRide;
      });
    } catch (e) {
      if (mounted) {
        CustomSnackbar.showError(context, 'Failed to update ride status: $e');
      }
    }
  }

  /// Reset ride status to EN_ROUTE_TO_PICKUP before starting pickup for any booking
  Future<void> _resetRideStatusForPickup() async {
    try {
      final updatedRide = await _rideService.updateRideStatus(
        widget.rideId,
        status: 'EN_ROUTE_TO_PICKUP',
      );
      setState(() {
        _rideDetails = updatedRide;
      });
    } catch (e) {
      if (mounted) {
        CustomSnackbar.showInfo(context, 'Failed to prepare pickup: $e');
      }
    }
  }

  Future<void> _navigateToGPSTracking(Map<String, dynamic> booking) async {
    if (_rideDetails == null) {
      CustomSnackbar.showError(context, 'Ride details not available');
      return;
    }

    // **CRITICAL**: Reset ride status to EN_ROUTE_TO_PICKUP before GPS tracking
    await _resetRideStatusForPickup();

    // Get driver's start location from ride details
    final driverStartLat = (_rideDetails!['startLatitude'] as num?)?.toDouble();
    final driverStartLng = (_rideDetails!['startLongitude'] as num?)
        ?.toDouble();
    final driverStartAddr = _rideDetails!['startAddress']?.toString() ?? '';

    // Get rider's pickup location from booking
    final riderPickupLat = (booking['pickupLatitude'] as num?)?.toDouble();
    final riderPickupLng = (booking['pickupLongitude'] as num?)?.toDouble();
    final riderPickupAddr = booking['pickupAddress']?.toString() ?? '';

    // Validate driver coordinates
    if (driverStartLat == null ||
        driverStartLng == null ||
        driverStartLat == 0.0 ||
        driverStartLng == 0.0) {
      CustomSnackbar.showError(context, 'Driver start location not available');
      return;
    }

    // Validate rider coordinates
    if (riderPickupLat == null ||
        riderPickupLng == null ||
        riderPickupLat == 0.0 ||
        riderPickupLng == 0.0) {
      CustomSnackbar.showError(context, 'Rider pickup location not available');
      return;
    }

    final driverStart = LocationData(
      address: driverStartAddr,
      latitude: driverStartLat,
      longitude: driverStartLng,
    );

    final riderPickup = LocationData(
      address: riderPickupAddr,
      latitude: riderPickupLat,
      longitude: riderPickupLng,
    );

    // Pass rideId to GPSTrackingPage
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GPSTrackingPage(
          rideId: widget.rideId,
          bookingId: booking['bookingId'] ?? '',
          driverStart: driverStart,
          riderPickup: riderPickup,
        ),
      ),
    );

    // If GPS page returned an updated booking, update that item in the list
    if (result != null && mounted) {
      setState(() {
        final updated = result as Map<String, dynamic>;
        final bookingId = updated['bookingId'];

        final index = _confirmedBookings.indexWhere(
          (b) => b['bookingId'] == bookingId,
        );

        if (index != -1) {
          _confirmedBookings[index] = updated;
        } else {
          _confirmedBookings.add(updated);
        }
      });

      // After updating a booking, re-check ride status
      await _checkAndUpdateRideStatus();
    }
  }

  Future<void> _navigateToDropOff(Map<String, dynamic> booking) async {
    CustomSnackbar.showInfo(context, 'Drop off logic not implemented yet');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Start Ride'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchRideData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: LoadingIndicator())
          : _error != null
          ? Center(
              child: AuthCard(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Error loading ride details',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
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
                  AuthButton(
                    text: 'Retry',
                    onPressed: _fetchRideData,
                    isPrimary: true,
                  ),
                ],
              ),
            )
          : _confirmedBookings.isEmpty
          ? const Center(child: Text('No confirmed bookings for this ride'))
          : Column(
              children: [
                if (_rideDetails != null)
                  AuthCard(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.directions_car,
                            color: Color(0xFF2563EB),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Ride Details',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InfoItem(
                        icon: Icons.location_on,
                        title: 'Start',
                        value: _rideDetails!['startAddress'] ?? 'N/A',
                      ),
                      const SizedBox(height: 8),
                      InfoItem(
                        icon: Icons.flag,
                        title: 'Destination',
                        value: _rideDetails!['endAddress'] ?? 'N/A',
                      ),
                      const SizedBox(height: 8),
                      InfoItem(
                        icon: Icons.event_seat,
                        title: 'Available Seats',
                        value:
                            '${_rideDetails!['availableSeats'] ?? 0}/${_rideDetails!['totalSeats'] ?? 0}',
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(_rideDetails!['status']),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _rideDetails!['status'] ?? 'UNKNOWN',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _confirmedBookings.length,
                    itemBuilder: (context, index) {
                      final booking = _confirmedBookings[index];
                      final riderName =
                          booking['riderName']?.toString() ?? 'Unknown Rider';
                      final pickupAddress =
                          booking['pickupAddress']?.toString() ?? 'N/A';
                      final dropoffAddress =
                          booking['dropoffAddress']?.toString() ?? 'N/A';
                      final fareAmount = booking['fareAmount'];
                      final status = booking['status']?.toString() ?? 'UNKNOWN';
                      final isConfirmed = status == 'CONFIRMED';
                      final isPickedUp = status == 'PICKED_UP';
                      return AuthCard(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: const Color(0xFF2563EB),
                                child: Text(
                                  riderName[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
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
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (fareAmount != null)
                                      Text(
                                        '₹$fareAmount',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[600],
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(
                                          status,
                                        ).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: _getStatusColor(status),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              AuthButton(
                                text: isPickedUp ? 'Drop Off' : 'Pick Up',
                                onPressed: (isConfirmed || isPickedUp)
                                    ? () {
                                        if (isConfirmed) {
                                          _navigateToGPSTracking(booking);
                                        } else if (isPickedUp) {
                                          _navigateToDropOff(booking);
                                        }
                                      }
                                    : null,
                                isPrimary: true,
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          InfoItem(
                            icon: Icons.location_on,
                            title: 'Pickup',
                            value: pickupAddress,
                          ),
                          const SizedBox(height: 12),
                          InfoItem(
                            icon: Icons.flag,
                            title: 'Dropoff',
                            value: dropoffAddress,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'SCHEDULED':
      case 'CONFIRMED':
        return Colors.blue;
      case 'EN_ROUTE_TO_PICKUP':
        return Colors.orange;
      case 'PICKING_UP':
      case 'PICKED_UP':
        return Colors.purple;
      case 'IN_PROGRESS':
        return Colors.green;
      case 'COMPLETED':
        return Colors.grey;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
