package com.officemate.modules.ride.exception;

/**
 * Base exception class for all ride-related exceptions.
 * Provides a structured way to handle ride module errors with specific error codes.
 */
public class RideException extends RuntimeException {
    private final String errorCode;
    
    public RideException(String message, String errorCode) {
        super(message);
        this.errorCode = errorCode;
    }
    
    public RideException(String message, String errorCode, Throwable cause) {
        super(message, cause);
        this.errorCode = errorCode;
    }
    
    public String getErrorCode() {
        return errorCode;
    }
    
    // Specific ride exceptions
    
    public static class RideNotFound extends RideException {
        public RideNotFound(String rideId) {
            super("Ride not found with ID: " + rideId, "RIDE_NOT_FOUND");
        }
    }
    
    public static class RideNotBookable extends RideException {
        public RideNotBookable(String reason) {
            super("Ride is not available for booking: " + reason, "RIDE_NOT_BOOKABLE");
        }
    }
    
    public static class ConflictingRide extends RideException {
        public ConflictingRide(String message) {
            super("Conflicting ride detected: " + message, "CONFLICTING_RIDE");
        }
    }
    
    public static class InvalidDetourDistance extends RideException {
        public InvalidDetourDistance(double distance, double maxAllowed) {
            super(String.format("Detour distance %.2fkm exceeds maximum allowed %.2fkm", 
                  distance, maxAllowed), "INVALID_DETOUR_DISTANCE");
        }
    }
    
    public static class GenderPreferenceViolation extends RideException {
        public GenderPreferenceViolation(String message) {
            super("Gender preference violation: " + message, "GENDER_PREFERENCE_VIOLATION");
        }
    }
    
    public static class InsufficientSeats extends RideException {
        public InsufficientSeats() {
            super("No available seats in this ride", "INSUFFICIENT_SEATS");
        }
        
        public InsufficientSeats(String message) {
            super(message, "INSUFFICIENT_SEATS");
        }
    }
    
    public static class DuplicateBooking extends RideException {
        public DuplicateBooking(String riderId, String rideId) {
            super("Rider " + riderId + " already has a booking for ride " + rideId, "DUPLICATE_BOOKING");
        }
    }
    
    public static class BookingNotFound extends RideException {
        public BookingNotFound(String bookingId) {
            super("Booking not found with ID: " + bookingId, "BOOKING_NOT_FOUND");
        }
    }
    
    public static class CancellationNotAllowed extends RideException {
        public CancellationNotAllowed(String reason) {
            super("Cancellation not allowed: " + reason, "CANCELLATION_NOT_ALLOWED");
        }
    }
    
    public static class UnauthorizedRideAccess extends RideException {
        public UnauthorizedRideAccess(String userId, String rideId) {
            super("User " + userId + " is not authorized to access ride " + rideId, "UNAUTHORIZED_RIDE_ACCESS");
        }
    }
    
    public static class InvalidRideStatus extends RideException {
        public InvalidRideStatus(String currentStatus, String attemptedAction) {
            super("Cannot perform action '" + attemptedAction + "' on ride with status: " + currentStatus, 
                  "INVALID_RIDE_STATUS");
        }
    }
    
    public static class RideCreationNotAllowed extends RideException {
        public RideCreationNotAllowed(String reason) {
            super("Ride creation not allowed: " + reason, "RIDE_CREATION_NOT_ALLOWED");
        }
    }
}