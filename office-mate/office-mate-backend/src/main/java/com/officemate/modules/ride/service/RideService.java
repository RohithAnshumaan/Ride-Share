package com.officemate.modules.ride.service;

import com.officemate.modules.ride.dto.RideOfferRequest;
import com.officemate.modules.ride.dto.RideResponse;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.enums.RideStatus;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

/**
 * Service interface for ride management operations.
 * Handles ride creation, lifecycle management, and retrieval operations.
 */
public interface RideService {
    
    // Ride Creation
    
    /**
     * Creates a new ride offer based on the provided request.
     * Integrates with route preferences for auto-population and calculates base fare.
     * 
     * @param request The ride offer details
     * @param driverId The ID of the driver creating the ride
     * @return RideResponse containing the created ride details
     * @throws com.officemate.modules.ride.exception.RideException.ConflictingRide if driver has conflicting rides
     * @throws com.officemate.modules.ride.exception.RideException.RideCreationNotAllowed if driver cannot create rides
     */
    RideResponse createRideOffer(RideOfferRequest request, UUID driverId);
    
    /**
     * Creates a ride offer from a stored route preference.
     * Auto-fills route details from the specified route preference.
     * 
     * @param driverId The ID of the driver creating the ride
     * @param routeType The type of route preference (HOME_TO_WORK or WORK_TO_HOME)
     * @param departureTime The desired departure time
     * @return RideResponse containing the created ride details
     * @throws com.officemate.modules.ride.exception.RideException.RideNotFound if route preference not found
     */
    RideResponse createRideFromPreference(UUID driverId, String routeType, LocalDateTime departureTime);
    
    // Ride Management
    
    /**
     * Updates the status of a ride.
     * Validates status transitions and driver ownership.
     * 
     * @param rideId The ID of the ride to update
     * @param newStatus The new status to set
     * @param driverId The ID of the driver making the update
     * @return RideResponse containing updated ride details
     * @throws com.officemate.modules.ride.exception.RideException.RideNotFound if ride not found
     * @throws com.officemate.modules.ride.exception.RideException.UnauthorizedRideAccess if driver doesn't own the ride
     * @throws com.officemate.modules.ride.exception.RideException.InvalidRideStatus if status transition is invalid
     */
    RideResponse updateRideStatus(UUID rideId, RideStatus newStatus, UUID driverId);
    
    /**
     * Cancels a ride and handles all associated bookings.
     * Calculates penalties and notifies affected riders.
     * 
     * @param rideId The ID of the ride to cancel
     * @param driverId The ID of the driver cancelling the ride
     * @param reason The reason for cancellation
     * @return RideResponse containing cancelled ride details
     * @throws com.officemate.modules.ride.exception.RideException.RideNotFound if ride not found
     * @throws com.officemate.modules.ride.exception.RideException.UnauthorizedRideAccess if driver doesn't own the ride
     * @throws com.officemate.modules.ride.exception.RideException.CancellationNotAllowed if ride cannot be cancelled
     */
    RideResponse cancelRide(UUID rideId, UUID driverId, String reason);
    
    // Ride Retrieval
    
    /**
     * Retrieves a ride by its ID.
     * Includes booking information if the user is the driver or has a booking.
     * 
     * @param rideId The ID of the ride to retrieve
     * @param userId The ID of the user requesting the ride details
     * @return RideResponse containing ride details
     * @throws com.officemate.modules.ride.exception.RideException.RideNotFound if ride not found
     */
    RideResponse getRideById(UUID rideId, UUID userId);
    
    /**
     * Retrieves all rides for a specific driver, optionally filtered by status.
     * 
     * @param driverId The ID of the driver
     * @param status Optional status filter (null for all statuses)
     * @return List of RideResponse objects
     */
    List<RideResponse> getDriverRides(UUID driverId, RideStatus status);
    
    /**
     * Retrieves all active rides for a specific driver.
     * Active rides are those with status EN_ROUTE_TO_PICKUP, ARRIVED_AT_PICKUP, or IN_PROGRESS.
     * 
     * @param driverId The ID of the driver
     * @return List of active RideResponse objects
     */
    List<RideResponse> getActiveRides(UUID driverId);
    
    /**
     * Retrieves all upcoming rides across the system.
     * Used for system monitoring and analytics.
     * 
     * @return List of upcoming RideResponse objects
     */
    List<RideResponse> getUpcomingRides();
    
    // Utility Methods
    
    /**
     * Converts a list of rides to RideResponse DTOs with favorite driver information.
     * This method is used by search functionality to highlight favorite drivers.
     * 
     * @param rides List of ride entities
     * @param riderId The ID of the rider (for favorite driver check)
     * @return List of RideResponse DTOs with favorite driver information
     */
    List<RideResponse> convertToRideResponses(List<Ride> rides, UUID riderId);
}