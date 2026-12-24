package com.officemate.modules.ride.service;

import com.officemate.modules.ride.dto.RideOfferRequest;
import com.officemate.modules.ride.entity.Ride;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

/**
 * Service interface for ride validation operations.
 * Handles validation of ride creation constraints and business rules.
 */
public interface RideValidationService {
    
    // Ride Validation
    
    /**
     * Validates a ride offer request for business rule compliance.
     * Checks departure time, coordinates, and other constraints.
     * 
     * @param request The ride offer request to validate
     * @param driverId The ID of the driver creating the ride
     * @throws com.officemate.modules.ride.exception.RideException if validation fails
     */
    void validateRideOffer(RideOfferRequest request, UUID driverId);
    
    /**
     * Validates that the departure time meets business requirements.
     * Must be between 30 minutes and 7 days in the future.
     * 
     * @param departureTime The proposed departure time
     * @throws com.officemate.modules.ride.exception.RideException if invalid
     */
    void validateDepartureTime(LocalDateTime departureTime);
    
    /**
     * Validates route coordinates for reasonableness.
     * Checks that coordinates are valid and route makes sense.
     * 
     * @param startLat Start latitude
     * @param startLon Start longitude
     * @param endLat End latitude
     * @param endLon End longitude
     * @throws com.officemate.modules.ride.exception.RideException if invalid
     */
    void validateRouteCoordinates(BigDecimal startLat, BigDecimal startLon,
                                  BigDecimal endLat, BigDecimal endLon);
    
    // Conflict Detection
    
    /**
     * Checks if a driver has conflicting rides for the specified time and duration.
     * 
     * @param driverId The driver ID
     * @param departureTime The proposed departure time
     * @param estimatedDuration Estimated ride duration in minutes
     * @return true if conflicts exist
     */
    boolean hasConflictingRides(UUID driverId, LocalDateTime departureTime, Integer estimatedDuration);
    
    /**
     * Finds all conflicting rides for a driver in the specified time window.
     * 
     * @param driverId The driver ID
     * @param startTime Start of time window
     * @param endTime End of time window
     * @return List of conflicting rides
     */
    List<Ride> findConflictingRides(UUID driverId, LocalDateTime startTime, LocalDateTime endTime);
    
    // Permission Checks
    
    /**
     * Validates that a driver can create new rides.
     * Checks verification status, active rides, and suspension.
     * 
     * @param driverId The driver ID
     * @return true if driver can create rides
     */
    boolean canCreateRide(UUID driverId);
    
    /**
     * Validates that a rider can book a specific ride.
     * Checks for existing bookings and conflicts.
     * 
     * @param riderId The rider ID
     * @param rideId The ride ID
     * @return true if rider can book the ride
     */
    boolean canBookRide(UUID riderId, UUID rideId);
    
    /**
     * Validates that a user can cancel a specific ride.
     * Checks ownership and ride status.
     * 
     * @param userId The user ID (driver or rider)
     * @param rideId The ride ID
     * @return true if user can cancel
     */
    boolean canCancelRide(UUID userId, UUID rideId);
    
    /**
     * Validates that a driver can create new rides.
     * Checks verification status, active rides, and suspension.
     * 
     * @param driverId The driver ID
     * @throws com.officemate.modules.ride.exception.RideException if validation fails
     */
    void validateRideCreationPermissions(UUID driverId);
    
    // Booking Validation
    
    /**
     * Validates a booking request for business rule compliance.
     * Checks detour distances, ride availability, and rider eligibility.
     * 
     * @param request The booking request to validate
     * @param riderId The ID of the rider creating the booking
     * @throws com.officemate.modules.ride.exception.RideException if validation fails
     */
    void validateBookingRequest(com.officemate.shared.dto.RideBookingRequest request, UUID riderId);
    
    /**
     * Validates that detour distances are within acceptable limits.
     * 
     * @param ride The ride to validate against
     * @param pickupLat Pickup latitude
     * @param pickupLon Pickup longitude
     * @param dropoffLat Dropoff latitude
     * @param dropoffLon Dropoff longitude
     * @throws com.officemate.modules.ride.exception.RideException if detour exceeds limits
     */
    void validateDetourDistance(Ride ride, BigDecimal pickupLat, BigDecimal pickupLon,
                               BigDecimal dropoffLat, BigDecimal dropoffLon);
}