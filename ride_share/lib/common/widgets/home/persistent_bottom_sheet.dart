import 'package:flutter/material.dart';
import 'package:ride_share/common/widgets/forms/start_end_location_selector.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/features/onboarding/location_search_page.dart';
import 'package:ride_share/common/models/location_model.dart'; // Import the shared model
import 'package:ride_share/common/services/ride_service.dart';
import 'package:ride_share/features/MyRides/available_rides.dart';
import 'package:ride_share/features/home/main_navigation.dart';

class PersistentBottomSheet extends StatefulWidget {
  // Updated callback to pass LocationData instead of String
  final Function(LocationData?, LocationData?)? onLocationsChanged;
  final String? routeDistance;
  final String? routeDuration;
  final LocationData? initialStartLocation;
  final LocationData? initialEndLocation;

  const PersistentBottomSheet({
    super.key,
    this.onLocationsChanged,
    this.routeDistance,
    this.routeDuration,
    this.initialStartLocation,
    this.initialEndLocation,
  });

  @override
  State<PersistentBottomSheet> createState() => _PersistentBottomSheetState();
}

class _PersistentBottomSheetState extends State<PersistentBottomSheet> {
  bool _isRider = true;

  // Store full location data instead of just strings
  LocationData? _startLocation;
  LocationData? _endLocation;

  final TextEditingController _startLocationController =
      TextEditingController();
  final TextEditingController _endLocationController = TextEditingController();
  bool _startError = false;
  bool _endError = false;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  int _seats = 1;
  bool _createFromPreference = false;
  bool _searchWithPreference = false;

  final TextEditingController _priceController = TextEditingController(
    text: '150',
  );
  final TextEditingController _maxDetourController = TextEditingController(
    text: '0.5',
  );
  bool _isPriceEditing = false;
  bool _isDetourEditing = false;

  final RideService _rideService = RideService();

  @override
  void initState() {
    super.initState();
    // Initialize text controllers with initial location values if provided
    if (widget.initialStartLocation != null) {
      _startLocation = widget.initialStartLocation;
      _startLocationController.text = widget.initialStartLocation!.address;
    }
    if (widget.initialEndLocation != null) {
      _endLocation = widget.initialEndLocation;
      _endLocationController.text = widget.initialEndLocation!.address;
    }
  }

  @override
  void dispose() {
    _startLocationController.dispose();
    _endLocationController.dispose();
    _priceController.dispose();
    _maxDetourController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
    );
    if (date != null) {
      // Check if date is more than 7 days from today
      final sevenDaysFromNow = now.add(const Duration(days: 7));
      if (date.isAfter(sevenDaysFromNow)) {
        // Show error message based on rider/driver mode
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _isRider
                    ? 'Cannot book rides more than 7 days in advance'
                    : 'Cannot create rides more than 7 days in advance',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (time != null) {
      setState(() => _selectedTime = time);
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Select Date';
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatTime(TimeOfDay? time) {
    if (time == null) return 'Select Time';
    return time.format(context);
  }

  void _notifyLocationChange() {
    widget.onLocationsChanged?.call(_startLocation, _endLocation);
  }

  Future<void> _showRouteTypeDialog() async {
    final routeType = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Route Type'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.work),
                title: const Text('Go to work'),
                onTap: () => Navigator.pop(context, 'HOME_TO_WORK'),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: const Text('Return home'),
                onTap: () => Navigator.pop(context, 'WORK_TO_HOME'),
              ),
            ],
          ),
        );
      },
    );

    if (routeType != null) {
      await _searchRidesFromPreference(routeType);
    }
  }

  Future<void> _showDriverRouteTypeDialog() async {
    final routeType = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Route Type'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.work),
                title: const Text('Go to work'),
                onTap: () => Navigator.pop(context, 'HOME_TO_WORK'),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: const Text('Return home'),
                onTap: () => Navigator.pop(context, 'WORK_TO_HOME'),
              ),
            ],
          ),
        );
      },
    );

    if (routeType != null) {
      await _createRideFromPreference(routeType);
    }
  }

  Future<void> _createRideFromPreference(String routeType) async {
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select date and time'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // Combine date and time into ISO 8601 format
      final departureDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );
      final departureTime = departureDateTime.toIso8601String();

      print('\n========== CREATING RIDE FROM PREFERENCE ==========');
      print('Route Type: $routeType');
      print('Departure Time: $departureTime');

      final response = await _rideService.createRideFromPreference(
        routeType: routeType,
        departureTime: departureTime,
      );

      print('\n========== RIDE CREATED FROM PREFERENCE ==========');
      print('Response: $response');
      print('==================================================\n');

      if (mounted) {
        // Show success dialog
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.check_circle, color: Colors.green, size: 64),
            title: const Text(
              'Ride Created Successfully!',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 20),
            ),
            content: const Text(
              'Your ride has been created. You can view it in the "My Rides" tab.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.all(
                    const Color(0xFF2563EB),
                  ),
                  foregroundColor: WidgetStateProperty.all(Colors.white),
                  minimumSize: WidgetStateProperty.all(
                    const Size(double.infinity, 45),
                  ),
                ),
                child: const Text('View My Rides'),
              ),
            ],
          ),
        );

        // Navigate to My Rides page with Rides tab selected
        // Using root navigator to switch the bottom navigation
        final rootNavigator = Navigator.of(context, rootNavigator: true);
        rootNavigator.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const MainNavigation(initialTab: 1),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      print('\n========== ERROR CREATING RIDE FROM PREFERENCE ==========');
      print('Error: $e');
      print('=========================================================\n');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _searchRidesFromPreference(String routeType) async {
    try {
      print('\n========== SEARCHING RIDES FROM PREFERENCE ==========');
      print('Route Type: $routeType');

      final rides = await _rideService.searchRidesFromPreference(
        routeType: routeType,
      );

      print('\n========== SEARCH RESULTS ==========');
      print('Number of rides found: ${rides.length}');
      print('\nRides:');
      for (var i = 0; i < rides.length; i++) {
        print('\n--- Ride ${i + 1} ---');
        print(rides[i]);
      }
      print('=====================================\n');

      if (mounted) {
        // When searching from preference, the rider's locations are stored in their profile
        // The backend knows these locations. For now, extract from first ride if available
        // TODO: Fetch rider's profile preferences for home/work locations

        if (rides.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No rides found matching your preference'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }

        // For preference-based search, we need to get the rider's actual saved locations
        // These should come from the user's profile (home/work addresses)
        // For now, show a message that this feature requires profile setup
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Preference-based booking requires profile setup with home/work locations. Please use manual search instead.',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('\n========== ERROR SEARCHING RIDES FROM PREFERENCE ==========');
      print('Error: $e');
      print('==========================================================\n');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _createRideOffer() async {
    if (_startLocation == null || _endLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both start and end locations'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select date and time'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // Combine date and time into ISO 8601 format
      final departureDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );
      final departureTime = departureDateTime.toIso8601String();

      // Parse max detour from text field
      final maxDetourKm = double.tryParse(_maxDetourController.text) ?? 0.5;

      print('\n========== CREATING RIDE OFFER ==========');
      print('Start Location: ${_startLocation!.address}');
      print(
        '  Lat: ${_startLocation!.latitude}, Lng: ${_startLocation!.longitude}',
      );
      print('End Location: ${_endLocation!.address}');
      print(
        '  Lat: ${_endLocation!.latitude}, Lng: ${_endLocation!.longitude}',
      );
      print('Departure Time: $departureTime');
      print('Available Seats: $_seats');
      print('Max Detour: $maxDetourKm km');

      final response = await _rideService.createRideOffer(
        startLatitude: _startLocation!.latitude,
        startLongitude: _startLocation!.longitude,
        startAddress: _startLocation!.address,
        endLatitude: _endLocation!.latitude,
        endLongitude: _endLocation!.longitude,
        endAddress: _endLocation!.address,
        departureTime: departureTime,
        availableSeats: _seats,
        maxDetourKm: maxDetourKm,
      );

      print('\n========== RIDE OFFER CREATED ==========');
      print('Response: $response');
      print('========================================\n');

      if (mounted) {
        // Show success dialog
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.check_circle, color: Colors.green, size: 64),
            title: const Text(
              'Ride Created Successfully!',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 20),
            ),
            content: const Text(
              'Your ride has been created. You can view it in the "My Rides" tab.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  minimumSize: const Size(double.infinity, 45),
                ),
                child: const Text('View My Rides'),
              ),
            ],
          ),
        );

        // Navigate to My Rides page with Rides tab selected
        // Using root navigator to switch the bottom navigation
        final rootNavigator = Navigator.of(context, rootNavigator: true);
        rootNavigator.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const MainNavigation(initialTab: 1),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      print('\n========== ERROR CREATING RIDE OFFER ==========');
      print('Error: $e');
      print('===============================================\n');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _searchRides() async {
    if (_startLocation == null || _endLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both start and end locations'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select date and time'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // Combine date and time into ISO 8601 format
      final departureDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );
      final departureTime = departureDateTime.toIso8601String();

      print('\n========== SEARCHING RIDES ==========');
      print('Start Location: ${_startLocation!.address}');
      print(
        '  Lat: ${_startLocation!.latitude}, Lng: ${_startLocation!.longitude}',
      );
      print('End Location: ${_endLocation!.address}');
      print(
        '  Lat: ${_endLocation!.latitude}, Lng: ${_endLocation!.longitude}',
      );
      print('Departure Time: $departureTime');

      final rides = await _rideService.searchRides(
        startLatitude: _startLocation!.latitude,
        startLongitude: _startLocation!.longitude,
        startAddress: _startLocation!.address,
        endLatitude: _endLocation!.latitude,
        endLongitude: _endLocation!.longitude,
        endAddress: _endLocation!.address,
        departureTime: departureTime,
      );

      print('\n========== SEARCH RESULTS ==========');
      print('Number of rides found: ${rides.length}');
      print('\nRides:');
      for (var i = 0; i < rides.length; i++) {
        print('\n--- Ride ${i + 1} ---');
        print(rides[i]);
      }
      print('=====================================\n');

      if (mounted) {
        // Navigate to available rides page with rider's search locations
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AvailableRidesPage(
              rides: rides,
              riderPickupLocation: _startLocation!,
              riderDropoffLocation: _endLocation!,
            ),
          ),
        );
      }
    } catch (e) {
      print('\n========== ERROR SEARCHING RIDES ==========');
      print('Error: $e');
      print('==========================================\n');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void didUpdateWidget(PersistentBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update text controllers when parent passes new locations
    if (widget.initialStartLocation != oldWidget.initialStartLocation) {
      if (widget.initialStartLocation != null) {
        _startLocation = widget.initialStartLocation;
        _startLocationController.text = widget.initialStartLocation!.address;
      }
    }

    if (widget.initialEndLocation != oldWidget.initialEndLocation) {
      if (widget.initialEndLocation != null) {
        _endLocation = widget.initialEndLocation;
        _endLocationController.text = widget.initialEndLocation!.address;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildModeSelector(),
                    const SizedBox(height: 12),
                    StartEndLocationSelector(
                      startController: _startLocationController,
                      endController: _endLocationController,
                      startError: _startError,
                      endError: _endError,
                      onStartTap: (ctx) async {
                        // Updated to receive LocationData
                        final result = await Navigator.of(ctx)
                            .push<LocationData?>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const LocationSearchPage(isStart: true),
                              ),
                            );
                        if (result != null) {
                          setState(() {
                            _startLocation = result;
                            _startLocationController.text = result.address;
                            _startError = false;
                          });
                          _notifyLocationChange();
                        }
                      },
                      onEndTap: (ctx) async {
                        final result = await Navigator.of(ctx)
                            .push<LocationData?>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const LocationSearchPage(isStart: false),
                              ),
                            );
                        if (result != null) {
                          setState(() {
                            _endLocation = result;
                            _endLocationController.text = result.address;
                            _endError = false;
                          });
                          _notifyLocationChange();
                        }
                      },
                      onSwap: () {
                        // Swap the location data when swap button is pressed
                        final tempLocation = _startLocation;
                        setState(() {
                          _startLocation = _endLocation;
                          _endLocation = tempLocation;

                          // Update text controllers to persist the addresses
                          _startLocationController.text =
                              _startLocation?.address ?? '';
                          _endLocationController.text =
                              _endLocation?.address ?? '';
                        });
                        _notifyLocationChange();
                      },
                    ),
                    if (widget.routeDistance != null &&
                        widget.routeDuration != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.route,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    widget.routeDistance!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                width: 1,
                                height: 16,
                                color: Colors.white,
                              ),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.access_time,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    widget.routeDuration!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(flex: 2, child: _buildDateSelector()),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: _buildDateTimeSelector(
                            label: 'Time',
                            value: _formatTime(_selectedTime),
                            icon: Icons.access_time,
                            onTap: _pickTime,
                          ),
                        ),
                        if (!_isRider) ...[
                          const SizedBox(width: 12),
                          Expanded(flex: 1, child: _buildSeatsSelector()),
                        ],
                      ],
                    ),
                    if (!_isRider) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(flex: 2, child: _buildPriceField()),
                          const SizedBox(width: 12),
                          Expanded(flex: 3, child: _buildMaxDetourField()),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (_isRider)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              height: 24,
                              width: 24,
                              child: Checkbox(
                                value: _searchWithPreference,
                                onChanged: (value) {
                                  setState(() {
                                    _searchWithPreference = value ?? false;
                                  });
                                },
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Search rides with your preferred route',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              height: 24,
                              width: 24,
                              child: Checkbox(
                                value: _createFromPreference,
                                onChanged: (value) {
                                  setState(() {
                                    _createFromPreference = value ?? false;
                                  });
                                },
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Create ride with your preferred route',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_isRider)
                      AuthButton(
                        text: 'Search Rides',
                        onPressed: () {
                          // If searching with preference, locations are optional
                          if (_searchWithPreference) {
                            _showRouteTypeDialog();
                          } else {
                            // If not using preference, validate locations
                            setState(() {
                              _startError =
                                  _startLocationController.text.isEmpty;
                              _endError = _endLocationController.text.isEmpty;
                            });

                            if (!_startError && !_endError) {
                              _searchRides();
                            }
                          }
                        },
                      )
                    else
                      AuthButton(
                        text: 'Create ride',
                        onPressed: () {
                          if (_createFromPreference) {
                            // Create ride from preference - only date/time needed
                            _showDriverRouteTypeDialog();
                          } else {
                            // Regular create ride - validate locations
                            setState(() {
                              _startError =
                                  _startLocationController.text.isEmpty;
                              _endError = _endLocationController.text.isEmpty;
                            });

                            if (!_startError && !_endError) {
                              _createRideOffer();
                            }
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _isRider = true),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _isRider
                        ? const Color(0xFF2563EB)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Rider',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _isRider ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _isRider = false),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: !_isRider
                        ? const Color(0xFF2563EB)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Driver',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: !_isRider ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTimeSelector({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: const Color(0xFF2563EB)),
                const SizedBox(width: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: value.startsWith('Select')
                    ? Colors.grey.shade400
                    : Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeatsSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person, size: 13, color: const Color(0xFF2563EB)),
              const SizedBox(width: 2),
              Text(
                'Seats',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () {
                  if (_seats > 1) setState(() => _seats--);
                },
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.remove, size: 12),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$_seats',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () {
                  if (_seats < 8) setState(() => _seats++);
                },
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, size: 12, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    return _buildDateTimeSelector(
      label: 'Date',
      value: _formatDate(_selectedDate),
      icon: Icons.calendar_today,
      onTap: _pickDate,
    );
  }

  Widget _buildPriceField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.currency_rupee, size: 16, color: Color(0xFF2563EB)),
          const SizedBox(width: 4),
          Expanded(
            child: _isPriceEditing
                ? TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2563EB),
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      prefixText: '₹',
                      prefixStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    onSubmitted: (_) {
                      setState(() => _isPriceEditing = false);
                    },
                  )
                : Text(
                    '${_priceController.text}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2563EB),
                    ),
                  ),
          ),
          GestureDetector(
            onTap: () {
              setState(() => _isPriceEditing = !_isPriceEditing);
            },
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Icon(
                _isPriceEditing ? Icons.check : Icons.edit,
                size: 16,
                color: const Color(0xFF2563EB),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaxDetourField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.explore, size: 16, color: Color(0xFF2563EB)),
          const SizedBox(width: 4),
          const Text(
            'Max detour:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _isDetourEditing
                ? TextField(
                    controller: _maxDetourController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    autofocus: true,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2563EB),
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      suffixText: 'km',
                      suffixStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    onSubmitted: (_) {
                      setState(() => _isDetourEditing = false);
                    },
                  )
                : Text(
                    '${_maxDetourController.text} km',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2563EB),
                    ),
                  ),
          ),
          GestureDetector(
            onTap: () {
              setState(() => _isDetourEditing = !_isDetourEditing);
            },
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Icon(
                _isDetourEditing ? Icons.check : Icons.edit,
                size: 16,
                color: const Color(0xFF2563EB),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
