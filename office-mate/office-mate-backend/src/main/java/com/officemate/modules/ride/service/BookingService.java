package com.officemate.modules.ride.service;

import com.officemate.modules.ride.dto.RideBookingResponse;
import com.officemate.shared.dto.RideBookingRequest;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

/**
 * Service interface for ride booking management operations.
 * Handles booking creation, approval/rejection workflow, and cancellation processing.
 */
public interface BookingService {
    
    // Booking Creation
    
    /**
     * Creates a new booking request for a ride.
     * Validates detour distances, calculates fare, and checks wallet balance.
     * 
     * @param request The booking request details
     * @param riderId The ID of the rider creating the booking
     * @return RideBookingResponse containing the created booking details
     * @throws com.officemate.modules.ride.exception.RideException.RideNotFound if ride not found
     * @throws com.officemate.modules.ride.exception.RideException.RideNotBookable if ride cannot be booked
     * @throws com.officemate.modules.ride.exception.RideException.InvalidDetourDistance if detour exceeds limits
     * @throws com.officemate.shared.exception.WalletException if insufficient wallet balance
     */
    RideBookingResponse createBooking(RideBookingRequest request, UUID riderId);
    
    /**
     * Creates a booking from a rider's stored route preference.
     * Auto-fills pickup/dropoff from the rider's route preference.
     * 
     * @param riderId The ID of the rider creating the booking
     * @param rideId The ID of the ride to book
     * @return RideBookingResponse containing the created booking details
     * @throws com.officemate.modules.ride.exception.RideException.RideNotFound if ride or route preference not found
     */
    RideBookingResponse createBookingFromPreference(UUID riderId, UUID rideId);
    
    // Booking Management
    
    /**
     * Confirms a pending booking request.
     * Reserves a seat and updates booking status to CONFIRMED.
     * 
     * @param bookingId The ID of the booking to confirm
     * @param driverId The ID of the driver confirming the booking
     * @return RideBookingResponse containing updated booking details
     * @throws com.officemate.modules.ride.exception.RideException.BookingNotFound if booking not found
     * @throws com.officemate.modules.ride.exception.RideException.UnauthorizedRideAccess if driver doesn't own the ride
     * @throws com.officemate.modules.ride.exception.RideException.InsufficientSeats if no seats available
     */
    RideBookingResponse confirmBooking(UUID bookingId, UUID driverId);
    
    /**
     * Rejects a pending booking request.
     * Updates booking status to REJECTED and notifies rider.
     * 
     * @param bookingId The ID of the booking to reject
     * @param driverId The ID of the driver rejecting the booking
     * @param reason The reason for rejection
     * @return RideBookingResponse containing updated booking details
     * @throws com.officemate.modules.ride.exception.RideException.BookingNotFound if booking not found
     * @throws com.officemate.modules.ride.exception.RideException.UnauthorizedRideAccess if driver doesn't own the ride
     */
    RideBookingResponse rejectBooking(UUID bookingId, UUID driverId, String reason);
    
    /**
     * Cancels a booking and processes cancellation fees.
     * Calculates time-based cancellation fee and releases reserved seat.
     * 
     * @param bookingId The ID of the booking to cancel
     * @param riderId The ID of the rider cancelling the booking
     * @param reason The reason for cancellation
     * @return RideBookingResponse containing cancelled booking details
     * @throws com.officemate.modules.ride.exception.RideException.BookingNotFound if booking not found
     * @throws com.officemate.modules.ride.exception.RideException.CancellationNotAllowed if booking cannot be cancelled
     */
    RideBookingResponse cancelBooking(UUID bookingId, UUID riderId, String reason);
    
    // Booking Status Updates
    
    /**
     * Marks a booking as picked up.
     * Updates status to PICKED_UP and records pickup time.
     * 
     * @param bookingId The ID of the booking to mark as picked up
     * @param driverId The ID of the driver marking pickup
     * @return RideBookingResponse containing updated booking details
     * @throws com.officemate.modules.ride.exception.RideException.BookingNotFound if booking not found
     * @throws com.officemate.modules.ride.exception.RideException.UnauthorizedRideAccess if driver doesn't own the ride
     */
    RideBookingResponse markPickedUp(UUID bookingId, UUID driverId);
    
    /**
     * Marks a booking as dropped off.
     * Updates status to DROPPED_OFF and records dropoff time.
     * 
     * @param bookingId The ID of the booking to mark as dropped off
     * @param driverId The ID of the driver marking dropoff
     * @return RideBookingResponse containing updated booking details
     * @throws com.officemate.modules.ride.exception.RideException.BookingNotFound if booking not found
     * @throws com.officemate.modules.ride.exception.RideException.UnauthorizedRideAccess if driver doesn't own the ride
     */
    RideBookingResponse markDroppedOff(UUID bookingId, UUID driverId);
    
    /**
     * Marks a booking as no-show.
     * Updates status to NO_SHOW when rider fails to board.
     * 
     * @param bookingId The ID of the booking to mark as no-show
     * @param driverId The ID of the driver marking no-show
     * @return RideBookingResponse containing updated booking details
     * @throws com.officemate.modules.ride.exception.RideException.BookingNotFound if booking not found
     * @throws com.officemate.modules.ride.exception.RideException.UnauthorizedRideAccess if driver doesn't own the ride
     */
    RideBookingResponse markNoShow(UUID bookingId, UUID driverId);
    
    // Booking Retrieval
    
    /**
     * Retrieves all bookings for a specific ride.
     * Only accessible by the ride's driver.
     * 
     * @param rideId The ID of the ride
     * @param driverId The ID of the driver requesting bookings
     * @return List of RideBookingResponse objects
     * @throws com.officemate.modules.ride.exception.RideException.RideNotFound if ride not found
     * @throws com.officemate.modules.ride.exception.RideException.UnauthorizedRideAccess if driver doesn't own the ride
     */
    List<RideBookingResponse> getRideBookings(UUID rideId, UUID driverId);
    
    /**
     * Retrieves all bookings for a specific rider.
     * 
     * @param riderId The ID of the rider
     * @return List of RideBookingResponse objects
     */
    List<RideBookingResponse> getRiderBookings(UUID riderId);
    
    /**
     * Retrieves active bookings for a specific rider.
     * Active bookings are those with CONFIRMED or PICKED_UP status.
     * 
     * @param riderId The ID of the rider
     * @return List of active RideBookingResponse objects
     */
    List<RideBookingResponse> getActiveBookings(UUID riderId);
    
    /**
     * Retrieves booking history for a specific rider with pagination support.
     * Returns bookings ordered by creation date (most recent first).
     * 
     * @param riderId The ID of the rider
     * @param limit Maximum number of bookings to return (for pagination)
     * @param offset Number of bookings to skip (for pagination)
     * @return List of RideBookingResponse objects
     */
    List<RideBookingResponse> getRiderBookingHistory(UUID riderId, int limit, int offset);
    
    /**
     * Retrieves all pending booking requests for a driver.
     * 
     * @param driverId The ID of the driver
     * @return List of pending RideBookingResponse objects
     */
    List<RideBookingResponse> getPendingBookingsForDriver(UUID driverId);
    
    // Validation Methods
    
    /**
     * Checks if a rider can book a specific ride.
     * Validates gender preferences, ride availability, and rider eligibility.
     * 
     * @param riderId The ID of the rider
     * @param rideId The ID of the ride
     * @return true if booking is allowed, false otherwise
     */
    boolean canBookRide(UUID riderId, UUID rideId);
    
    /**
     * Calculates the cancellation fee for a booking based on time before departure.
     * 
     * @param booking The booking to calculate fee for
     * @return BigDecimal representing the cancellation fee amount
     */
    BigDecimal calculateCancellationFee(com.officemate.modules.ride.entity.RideBooking booking);
}