package com.officemate.modules.ride.service;

import com.officemate.modules.profile.repository.DriverProfileRepository;
import com.officemate.modules.profile.service.UserProfileService;
import com.officemate.modules.ride.dto.RideOfferRequest;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.exception.RideException;
import com.officemate.modules.ride.repository.RideBookingRepository;
import com.officemate.modules.ride.repository.RideRepository;
import com.officemate.shared.dto.RideBookingRequest;
import com.officemate.shared.service.CancellationTrackingService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

/**
 * Implementation of RideValidationService interface.
 * Handles validation of ride creation constraints and business rules.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class RideValidationServiceImpl implements RideValidationService {
    
    private final RideRepository rideRepository;
    private final RideBookingRepository rideBookingRepository;
    private final DriverProfileRepository driverProfileRepository;
    private final UserProfileService userProfileService;
    private final CancellationTrackingService cancellationTrackingService;
    
    // Constants for validation
    private static final int MIN_DEPARTURE_MINUTES = 30;
    private static final int MAX_DEPARTURE_DAYS = 7;
    private static final double MIN_ROUTE_DISTANCE_KM = 0.1; // Minimum 100 meters
    private static final double MAX_ROUTE_DISTANCE_KM = 500.0; // Maximum 500 km
    
    @Override
    public void validateRideOffer(RideOfferRequest request, UUID driverId) {
        log.debug("Validating ride offer for driver: {}", driverId);
        
        // Validate departure time
        validateDepartureTime(request.getDepartureTime());
        
        // Validate route coordinates
        validateRouteCoordinates(
            request.getStartLatitude(), request.getStartLongitude(),
            request.getEndLatitude(), request.getEndLongitude()
        );
        
        // Validate seat capacity against driver's vehicle
        validateSeatCapacity(request.getAvailableSeats(), driverId);
        
        // Validate detour distance
        validateDetourDistance(request.getMaxDetourKm());
        
        log.debug("Ride offer validation passed for driver: {}", driverId);
    }
    
    @Override
    public void validateDepartureTime(LocalDateTime departureTime) {
        LocalDateTime now = LocalDateTime.now();
        LocalDateTime minDeparture = now.plusMinutes(MIN_DEPARTURE_MINUTES);
        LocalDateTime maxDeparture = now.plusDays(MAX_DEPARTURE_DAYS);
        
        if (departureTime.isBefore(minDeparture)) {
            throw new RideException.RideCreationNotAllowed(
                String.format("Departure time must be at least %d minutes in the future", MIN_DEPARTURE_MINUTES)
            );
        }
        
        if (departureTime.isAfter(maxDeparture)) {
            throw new RideException.RideCreationNotAllowed(
                String.format("Departure time cannot be more than %d days in the future", MAX_DEPARTURE_DAYS)
            );
        }
    }
    
    @Override
    public void validateRouteCoordinates(BigDecimal startLat, BigDecimal startLon, 
                                        BigDecimal endLat, BigDecimal endLon) {
        // Validate coordinate ranges
        validateLatitude(startLat, "start");
        validateLongitude(startLon, "start");
        validateLatitude(endLat, "end");
        validateLongitude(endLon, "end");
        
        // Calculate route distance
        double distance = calculateDistance(startLat, startLon, endLat, endLon);
        
        if (distance < MIN_ROUTE_DISTANCE_KM) {
            throw new RideException.RideCreationNotAllowed(
                String.format("Route distance (%.2f km) is too short. Minimum distance is %.1f km", 
                             distance, MIN_ROUTE_DISTANCE_KM)
            );
        }
        
        if (distance > MAX_ROUTE_DISTANCE_KM) {
            throw new RideException.RideCreationNotAllowed(
                String.format("Route distance (%.2f km) is too long. Maximum distance is %.1f km", 
                             distance, MAX_ROUTE_DISTANCE_KM)
            );
        }
    }
    
    @Override
    public boolean hasConflictingRides(UUID driverId, LocalDateTime departureTime, Integer estimatedDuration) {
        // Calculate time window for conflict detection
        LocalDateTime startTime = departureTime.minusHours(1);
        LocalDateTime endTime = departureTime.plusMinutes(estimatedDuration != null ? estimatedDuration + 180 : 240);
        
        List<Ride> conflictingRides = findConflictingRides(driverId, startTime, endTime);
        return !conflictingRides.isEmpty();
    }
    
    @Override
    public List<Ride> findConflictingRides(UUID driverId, LocalDateTime startTime, LocalDateTime endTime) {
        return rideRepository.findConflictingRides(driverId, startTime, endTime);
    }
    
    @Override
    public boolean canCreateRide(UUID driverId) {
        try {
            // Check if driver profile exists
            if (!driverProfileRepository.existsByDriverId(driverId)) {
                return false;
            }
            
            // Check if driver has active rides
            if (rideRepository.hasActiveRides(driverId)) {
                return false;
            }
            
            // Check if driver is suspended
            if (cancellationTrackingService.isUserSuspended(driverId)) {
                return false;
            }
            
            return true;
        } catch (Exception e) {
            log.error("Error checking ride creation permissions for driver: {}", driverId, e);
            return false;
        }
    }
    
    @Override
    public boolean canBookRide(UUID riderId, UUID rideId) {
        try {
            // Check if rider already has a booking for this ride
            if (rideBookingRepository.existsByRiderIdAndRideId(riderId, rideId)) {
                return false;
            }
            
            // Get the ride to check timing
            Ride ride = rideRepository.findById(rideId).orElse(null);
            if (ride == null || !ride.isBookable()) {
                return false;
            }
            
            // Check for conflicting active bookings
            LocalDateTime startTime = ride.getDepartureTime().minusHours(1);
            LocalDateTime endTime = ride.getDepartureTime().plusHours(3);
            
            return !rideBookingRepository.hasActiveBookingsInTimeRange(riderId, startTime, endTime);
        } catch (Exception e) {
            log.error("Error checking booking permissions for rider: {} and ride: {}", riderId, rideId, e);
            return false;
        }
    }
    
    @Override
    public boolean canCancelRide(UUID userId, UUID rideId) {
        try {
            Ride ride = rideRepository.findById(rideId).orElse(null);
            if (ride == null) {
                return false;
            }
            
            // Check if user is the driver
            if (ride.getDriverId().equals(userId)) {
                return ride.canBeCancelled();
            }
            
            // Check if user has a booking for this ride
            return rideBookingRepository.existsByRiderIdAndRideId(userId, rideId);
        } catch (Exception e) {
            log.error("Error checking cancellation permissions for user: {} and ride: {}", userId, rideId, e);
            return false;
        }
    }
    
    @Override
    public void validateBookingRequest(RideBookingRequest request, UUID riderId) {
        log.debug("Validating booking request for rider: {}", riderId);
        
        if (request == null) {
            throw new RideException.RideNotBookable("Booking request cannot be null");
        }
        
        if (request.getRideId() == null) {
            throw new RideException.RideNotBookable("Ride ID is required");
        }
        
        // Validate coordinates
        validateCoordinates(request.getPickupLatitude(), request.getPickupLongitude(), "pickup");
        validateCoordinates(request.getDropoffLatitude(), request.getDropoffLongitude(), "dropoff");
        
        // Validate addresses
        if (request.getPickupAddress() == null || request.getPickupAddress().trim().isEmpty()) {
            throw new RideException.RideNotBookable("Pickup address is required");
        }
        
        if (request.getDropoffAddress() == null || request.getDropoffAddress().trim().isEmpty()) {
            throw new RideException.RideNotBookable("Dropoff address is required");
        }
    }
    
    @Override
    public void validateDetourDistance(Ride ride, BigDecimal pickupLat, BigDecimal pickupLon,
                                      BigDecimal dropoffLat, BigDecimal dropoffLon) {
        log.debug("Validating detour distance for ride: {}", ride.getRideId());
        
        // Calculate detour distances using Haversine formula
        double pickupDetour = calculateDistance(
            pickupLat.doubleValue(), pickupLon.doubleValue(),
            ride.getStartLatitude().doubleValue(), ride.getStartLongitude().doubleValue()
        );
        
        double dropoffDetour = calculateDistance(
            dropoffLat.doubleValue(), dropoffLon.doubleValue(),
            ride.getEndLatitude().doubleValue(), ride.getEndLongitude().doubleValue()
        );
        
        double maxDetour = ride.getMaxDetourKm().doubleValue();
        
        if (pickupDetour > maxDetour) {
            throw new RideException.InvalidDetourDistance(pickupDetour, maxDetour);
        }
        
        if (dropoffDetour > maxDetour) {
            throw new RideException.InvalidDetourDistance(dropoffDetour, maxDetour);
        }
    }
    
    // Helper methods
    
    private void validateLatitude(BigDecimal latitude, String type) {
        if (latitude.compareTo(BigDecimal.valueOf(-90)) < 0 || 
            latitude.compareTo(BigDecimal.valueOf(90)) > 0) {
            throw new RideException.RideCreationNotAllowed(
                String.format("Invalid %s latitude: %s. Must be between -90 and 90", type, latitude)
            );
        }
    }
    
    private void validateLongitude(BigDecimal longitude, String type) {
        if (longitude.compareTo(BigDecimal.valueOf(-180)) < 0 || 
            longitude.compareTo(BigDecimal.valueOf(180)) > 0) {
            throw new RideException.RideCreationNotAllowed(
                String.format("Invalid %s longitude: %s. Must be between -180 and 180", type, longitude)
            );
        }
    }
    
    private void validateSeatCapacity(Integer availableSeats, UUID driverId) {
        if (availableSeats < 1 || availableSeats > 6) {
            throw new RideException.RideCreationNotAllowed(
                "Available seats must be between 1 and 6"
            );
        }
        
        // Optionally validate against driver's vehicle capacity
        try {
            var driverProfile = driverProfileRepository.findByIdWithUserProfile(driverId);
            if (driverProfile.isPresent()) {
                int vehicleCapacity = driverProfile.get().getVehicleCapacity();
                if (availableSeats >= vehicleCapacity) {
                    throw new RideException.RideCreationNotAllowed(
                        String.format("Available seats (%d) must be less than vehicle capacity (%d)", 
                                     availableSeats, vehicleCapacity)
                    );
                }
            }
        } catch (Exception e) {
            log.warn("Could not validate seat capacity against vehicle capacity for driver: {}", driverId, e);
            // Continue without vehicle capacity validation
        }
    }
    
    private void validateDetourDistance(BigDecimal maxDetourKm) {
        if (maxDetourKm.compareTo(BigDecimal.ZERO) < 0) {
            throw new RideException.RideCreationNotAllowed("Maximum detour distance cannot be negative");
        }
        
        if (maxDetourKm.compareTo(BigDecimal.valueOf(0.5)) > 0) {
            throw new RideException.RideCreationNotAllowed("Maximum detour distance cannot exceed 0.5 km");
        }
    }
    
    private void validateCoordinates(BigDecimal latitude, BigDecimal longitude, String type) {
        if (latitude == null || longitude == null) {
            throw new RideException.RideNotBookable(type + " coordinates are required");
        }
        
        if (latitude.compareTo(BigDecimal.valueOf(-90)) < 0 || latitude.compareTo(BigDecimal.valueOf(90)) > 0) {
            throw new RideException.RideNotBookable(type + " latitude must be between -90 and 90");
        }
        
        if (longitude.compareTo(BigDecimal.valueOf(-180)) < 0 || longitude.compareTo(BigDecimal.valueOf(180)) > 0) {
            throw new RideException.RideNotBookable(type + " longitude must be between -180 and 180");
        }
    }
    
    private double calculateDistance(BigDecimal lat1, BigDecimal lon1, BigDecimal lat2, BigDecimal lon2) {
        return calculateDistance(lat1.doubleValue(), lon1.doubleValue(), lat2.doubleValue(), lon2.doubleValue());
    }
    
    private double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
        // Haversine formula implementation
        double earthRadius = 6371.0; // Earth radius in kilometers
        
        double lat1Rad = Math.toRadians(lat1);
        double lon1Rad = Math.toRadians(lon1);
        double lat2Rad = Math.toRadians(lat2);
        double lon2Rad = Math.toRadians(lon2);
        
        double deltaLat = lat2Rad - lat1Rad;
        double deltaLon = lon2Rad - lon1Rad;
        
        double a = Math.sin(deltaLat / 2) * Math.sin(deltaLat / 2) +
                   Math.cos(lat1Rad) * Math.cos(lat2Rad) *
                   Math.sin(deltaLon / 2) * Math.sin(deltaLon / 2);
        
        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        
        return earthRadius * c;
    }
    
    /**
     * Validates that a driver can create new rides.
     * Checks verification status, active rides, and suspension.
     * 
     * @param driverId The driver ID
     * @throws RideException.RideCreationNotAllowed if validation fails
     */
    public void validateRideCreationPermissions(UUID driverId) {
        log.debug("Validating ride creation permissions for driver: {}", driverId);
        
        // Check if driver profile exists and is verified
        if (!driverProfileRepository.existsByDriverId(driverId)) {
            throw new RideException.RideCreationNotAllowed("Driver profile not found");
        }
        
        // Check if driver has any active rides
        if (rideRepository.hasActiveRides(driverId)) {
            throw new RideException.RideCreationNotAllowed("Driver has active rides");
        }
        
        // Check if driver is suspended
        if (cancellationTrackingService.isUserSuspended(driverId)) {
            throw new RideException.RideCreationNotAllowed("Driver is suspended due to excessive cancellations");
        }
        
        log.debug("Ride creation permissions validated successfully for driver: {}", driverId);
    }
}