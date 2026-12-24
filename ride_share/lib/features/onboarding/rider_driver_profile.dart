import 'package:flutter/material.dart';
import 'package:ride_share/common/widgets/auth/auth_card.dart';
import 'package:ride_share/common/widgets/auth/auth_header.dart';
import 'package:ride_share/common/widgets/auth/auth_text_field.dart';
import 'package:ride_share/common/widgets/auth/auth_button.dart';
import 'package:ride_share/common/widgets/forms/start_end_location_selector.dart';
import 'package:ride_share/features/home/main_navigation.dart';
import 'package:ride_share/features/onboarding/location_search_page.dart';
import 'package:ride_share/common/services/profile_service.dart';
import 'package:ride_share/common/services/auth_service.dart';
import 'package:ride_share/common/models/location_model.dart';

enum VehicleType { CAR, MOTORCYCLE, SCOOTER, BICYCLE }

enum FuelType { PETROL, DIESEL, ELECTRIC, HYBRID, CNG }

enum GenderPreference {
  FEMALE_ONLY,
  MALE_SINGLE_FEMALE,
  MALE_ALL_FEMALE,
  NO_PREFERENCE,
}

class RiderDriverProfilePage extends StatefulWidget {
  const RiderDriverProfilePage({super.key});

  @override
  State<RiderDriverProfilePage> createState() => _RiderDriverProfilePageState();
}

class _RiderDriverProfilePageState extends State<RiderDriverProfilePage> {
  final ProfileService _profileService = ProfileService();
  final AuthService _authService = AuthService();
  bool _isRider = true;
  bool _isLoading = false;

  // Common
  final TextEditingController _startLocationController =
      TextEditingController();
  final TextEditingController _endLocationController = TextEditingController();
  bool _startError = false;
  bool _endError = false;

  // Location coordinates
  double? _startLatitude;
  double? _startLongitude;
  double? _endLatitude;
  double? _endLongitude;

  // Rider fields
  GenderPreference? _genderPref;
  VehicleType? _riderVehiclePref;
  TimeOfDay? _riderStartTime;
  TimeOfDay? _riderEndTime;

  // Driver fields
  final TextEditingController _licenseNumberController =
      TextEditingController();
  DateTime? _licenseExpiry;
  VehicleType? _driverVehicleType;
  final TextEditingController _vehicleMakeController = TextEditingController();
  final TextEditingController _vehicleModelController = TextEditingController();
  final TextEditingController _vehicleYearController = TextEditingController();
  final TextEditingController _vehicleColorController = TextEditingController();
  final TextEditingController _licensePlateController = TextEditingController();
  final TextEditingController _vehicleCapacityController =
      TextEditingController();
  FuelType? _fuelType;
  final TextEditingController _maxDetourController = TextEditingController();
  TimeOfDay? _driverStartTime;
  TimeOfDay? _driverEndTime;

  @override
  void dispose() {
    _startLocationController.dispose();
    _endLocationController.dispose();
    _licenseNumberController.dispose();
    _vehicleMakeController.dispose();
    _vehicleModelController.dispose();
    _vehicleYearController.dispose();
    _vehicleColorController.dispose();
    _licensePlateController.dispose();
    _vehicleCapacityController.dispose();
    _maxDetourController.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isRider, bool isStart) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (t == null) return;
    setState(() {
      if (isRider) {
        if (isStart)
          _riderStartTime = t;
        else
          _riderEndTime = t;
      } else {
        if (isStart)
          _driverStartTime = t;
        else
          _driverEndTime = t;
      }
    });
  }

  Future<void> _pickLicenseExpiry() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 20),
    );
    if (d != null) setState(() => _licenseExpiry = d);
  }

  String _formatTime(TimeOfDay? t) => t == null ? '--:--' : t.format(context);

  Widget _buildToggleBar() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => setState(() => _isRider = true),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _isRider
                      ? const Color(0xFF2563EB)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Rider',
                  style: TextStyle(
                    color: _isRider ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: () => setState(() => _isRider = false),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: !_isRider
                      ? const Color(0xFF2563EB)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Driver',
                  style: TextStyle(
                    color: !_isRider ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationFields() {
    return StartEndLocationSelector(
      startController: _startLocationController,
      endController: _endLocationController,
      startError: _startError,
      endError: _endError,
      onStartTap: (ctx) async {
        final result = await Navigator.of(ctx).push<LocationData?>(
          MaterialPageRoute(
            builder: (_) => const LocationSearchPage(isStart: true),
          ),
        );
        if (result != null) {
          setState(() {
            _startLocationController.text = result.address;
            _startLatitude = result.latitude;
            _startLongitude = result.longitude;
            _startError = false;
          });
        }
      },
      onEndTap: (ctx) async {
        final result = await Navigator.of(ctx).push<LocationData?>(
          MaterialPageRoute(
            builder: (_) => const LocationSearchPage(isStart: false),
          ),
        );
        if (result != null) {
          setState(() {
            _endLocationController.text = result.address;
            _endLatitude = result.latitude;
            _endLongitude = result.longitude;
            _endError = false;
          });
        }
      },
    );
  }

  Widget _buildRiderForm() {
    return AuthCard(
      children: [
        _buildLocationFields(),
        const SizedBox(height: 12),
        // Gender preference
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gender Preference',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<GenderPreference>(
              value: _genderPref,
              onChanged: (v) => setState(() => _genderPref = v),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: GenderPreference.FEMALE_ONLY,
                  child: Text('Female only'),
                ),
                DropdownMenuItem(
                  value: GenderPreference.MALE_SINGLE_FEMALE,
                  child: Text('Male - single female'),
                ),
                DropdownMenuItem(
                  value: GenderPreference.MALE_ALL_FEMALE,
                  child: Text('Male - all female'),
                ),
                DropdownMenuItem(
                  value: GenderPreference.NO_PREFERENCE,
                  child: Text('No preference'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Vehicle type preference
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vehicle Type Preference',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<VehicleType>(
              value: _riderVehiclePref,
              onChanged: (v) => setState(() => _riderVehiclePref = v),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              items: VehicleType.values
                  .map((e) => DropdownMenuItem(value: e, child: Text(e.name)))
                  .toList(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Start and End time in one row
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _pickTime(true, true),
                child: AbsorbPointer(
                  child: AuthTextField(
                    label: 'Start Time',
                    hintText: _formatTime(_riderStartTime),
                    controller: TextEditingController(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => _pickTime(true, false),
                child: AbsorbPointer(
                  child: AuthTextField(
                    label: 'End Time',
                    hintText: _formatTime(_riderEndTime),
                    controller: TextEditingController(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AuthButton(
          textColor: Colors.white,
          text: 'Save Rider Preferences',
          onPressed: _saveRider,
          isLoading: _isLoading,
        ),
      ],
    );
  }

  Widget _buildDriverForm() {
    return AuthCard(
      children: [
        _buildLocationFields(),
        const SizedBox(height: 12),
        AuthTextField(
          label: 'License Number',
          hintText: 'Enter license number',
          controller: _licenseNumberController,
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _pickLicenseExpiry,
          child: AbsorbPointer(
            child: AuthTextField(
              label: 'License Expiry',
              hintText: _licenseExpiry == null
                  ? 'Select date'
                  : '${_licenseExpiry!.year}-${_licenseExpiry!.month.toString().padLeft(2, '0')}-${_licenseExpiry!.day.toString().padLeft(2, '0')}',
              controller: TextEditingController(),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vehicle Type',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<VehicleType>(
              value: _driverVehicleType,
              onChanged: (v) => setState(() => _driverVehicleType = v),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              items: VehicleType.values
                  .map((e) => DropdownMenuItem(value: e, child: Text(e.name)))
                  .toList(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AuthTextField(
          label: 'Vehicle Make',
          hintText: 'Toyota',
          controller: _vehicleMakeController,
        ),
        const SizedBox(height: 12),
        AuthTextField(
          label: 'Vehicle Model',
          hintText: 'Corolla',
          controller: _vehicleModelController,
        ),
        const SizedBox(height: 12),
        AuthTextField(
          label: 'Vehicle Year',
          hintText: '2020',
          controller: _vehicleYearController,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        AuthTextField(
          label: 'Vehicle Color',
          hintText: 'White',
          controller: _vehicleColorController,
        ),
        const SizedBox(height: 12),
        AuthTextField(
          label: 'License Plate',
          hintText: 'ABC123',
          controller: _licensePlateController,
        ),
        const SizedBox(height: 12),
        AuthTextField(
          label: 'Vehicle Capacity',
          hintText: 'Number of seats',
          controller: _vehicleCapacityController,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fuel Type',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<FuelType>(
              value: _fuelType,
              onChanged: (v) => setState(() => _fuelType = v),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              items: FuelType.values
                  .map((e) => DropdownMenuItem(value: e, child: Text(e.name)))
                  .toList(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AuthTextField(
          label: 'Max Detour Distance (metres)',
          hintText: 'e.g. 500',
          controller: _maxDetourController,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _pickTime(false, true),
                child: AbsorbPointer(
                  child: AuthTextField(
                    label: 'Start Time',
                    hintText: _formatTime(_driverStartTime),
                    controller: TextEditingController(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => _pickTime(false, false),
                child: AbsorbPointer(
                  child: AuthTextField(
                    label: 'End Time',
                    hintText: _formatTime(_driverEndTime),
                    controller: TextEditingController(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AuthButton(
          text: 'Save Driver Details',
          onPressed: _saveDriver,
          isLoading: _isLoading,
        ),
      ],
    );
  }

  void _saveRider() async {
    // Basic validation
    final startEmpty = _startLocationController.text.trim().isEmpty;
    final endEmpty = _endLocationController.text.trim().isEmpty;
    if (startEmpty || endEmpty) {
      setState(() {
        _startError = startEmpty;
        _endError = endEmpty;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill start and end locations')),
      );
      return;
    }

    if (_genderPref == null || _riderVehiclePref == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all rider preferences'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate coordinates are available
    if (_startLatitude == null ||
        _startLongitude == null ||
        _endLatitude == null ||
        _endLongitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select valid locations with coordinates'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Format times or use default values
      final List<String> preferredStartTimes = [];
      if (_riderStartTime != null) {
        final hour = _riderStartTime!.hour.toString().padLeft(2, '0');
        final minute = _riderStartTime!.minute.toString().padLeft(2, '0');
        preferredStartTimes.add('$hour:$minute');
      }
      if (_riderEndTime != null) {
        final hour = _riderEndTime!.hour.toString().padLeft(2, '0');
        final minute = _riderEndTime!.minute.toString().padLeft(2, '0');
        preferredStartTimes.add('$hour:$minute');
      }

      await _profileService.createRiderProfile(
        genderPreference: _genderPref!.name,
        vehicleTypePreferences: [_riderVehiclePref!.name],
        startLatitude: _startLatitude!,
        startLongitude: _startLongitude!,
        startAddress: _startLocationController.text.trim(),
        endLatitude: _endLatitude!,
        endLongitude: _endLongitude!,
        endAddress: _endLocationController.text.trim(),
        preferredStartTimes: preferredStartTimes,
      );

      // Refresh token to get updated JWT with profile info
      try {
        await _authService.refreshAccessToken();
      } catch (e) {
        debugPrint('Failed to refresh token: $e');
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rider preferences saved successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate to HomePage and clear navigation stack
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainNavigation()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _saveDriver() async {
    final startEmpty = _startLocationController.text.trim().isEmpty;
    final endEmpty = _endLocationController.text.trim().isEmpty;
    if (startEmpty || endEmpty) {
      setState(() {
        _startError = startEmpty;
        _endError = endEmpty;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill start and end locations')),
      );
      return;
    }

    // Validate all required driver fields
    if (_licenseNumberController.text.trim().isEmpty ||
        _licenseExpiry == null ||
        _driverVehicleType == null ||
        _vehicleMakeController.text.trim().isEmpty ||
        _vehicleModelController.text.trim().isEmpty ||
        _vehicleYearController.text.trim().isEmpty ||
        _vehicleColorController.text.trim().isEmpty ||
        _licensePlateController.text.trim().isEmpty ||
        _vehicleCapacityController.text.trim().isEmpty ||
        _fuelType == null ||
        _maxDetourController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all driver details'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final vehicleYear = int.tryParse(_vehicleYearController.text.trim());
      if (vehicleYear == null) {
        throw Exception('Please enter a valid vehicle year');
      }

      final vehicleCapacity = int.tryParse(
        _vehicleCapacityController.text.trim(),
      );
      if (vehicleCapacity == null ||
          vehicleCapacity < 1 ||
          vehicleCapacity > 7) {
        throw Exception('Vehicle capacity must be between 1 and 7');
      }

      final maxDetourDistance = int.tryParse(_maxDetourController.text.trim());
      if (maxDetourDistance == null ||
          maxDetourDistance < 0 ||
          maxDetourDistance > 500) {
        throw Exception('Max detour distance must be between 0 and 500 meters');
      }

      final licenseExpiryDate =
          '${_licenseExpiry!.year}-${_licenseExpiry!.month.toString().padLeft(2, '0')}-${_licenseExpiry!.day.toString().padLeft(2, '0')}';

      // Prepare preferred start times if locations are provided
      List<String>? preferredStartTimes;
      if (_driverStartTime != null || _driverEndTime != null) {
        preferredStartTimes = [];
        if (_driverStartTime != null) {
          preferredStartTimes.add(
            '${_driverStartTime!.hour.toString().padLeft(2, '0')}:${_driverStartTime!.minute.toString().padLeft(2, '0')}',
          );
        }
        if (_driverEndTime != null) {
          preferredStartTimes.add(
            '${_driverEndTime!.hour.toString().padLeft(2, '0')}:${_driverEndTime!.minute.toString().padLeft(2, '0')}',
          );
        }
      }

      await _profileService.createDriverProfile(
        licenseNumber: _licenseNumberController.text.trim(),
        licenseExpiryDate: licenseExpiryDate,
        maxDetourDistance: maxDetourDistance,
        vehicleType: _driverVehicleType!.name,
        fuelType: _fuelType!.name,
        vehicleMake: _vehicleMakeController.text.trim(),
        vehicleModel: _vehicleModelController.text.trim(),
        vehicleYear: vehicleYear,
        vehiclePlateNumber: _licensePlateController.text.trim(),
        vehicleCapacity: vehicleCapacity,
        startLatitude: _startLatitude,
        startLongitude: _startLongitude,
        startAddress: _startLocationController.text.isNotEmpty
            ? _startLocationController.text.trim()
            : null,
        endLatitude: _endLatitude,
        endLongitude: _endLongitude,
        endAddress: _endLocationController.text.isNotEmpty
            ? _endLocationController.text.trim()
            : null,
        preferredStartTimes: preferredStartTimes,
      );

      // Refresh token to get updated JWT with profile info
      try {
        await _authService.refreshAccessToken();
      } catch (e) {
        debugPrint('Failed to refresh token: $e');
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Driver details saved successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate to HomePage and clear navigation stack
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainNavigation()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth < 400 ? 12.0 : 16.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Rider / Driver Profile',
          style: TextStyle(color: Colors.black87),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo at the top
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
                      child: Image.asset(
                        'assets/logo.png',
                        height: 100,
                        width: 260,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const AuthHeader(
                    title: 'Choose your role',
                    subtitle:
                        "Choose whether you’re riding or driving and set up your commute preferences.",
                    subtitlePadding: EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 5.0,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildToggleBar(),
                  const SizedBox(height: 12),
                  _isRider ? _buildRiderForm() : _buildDriverForm(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
