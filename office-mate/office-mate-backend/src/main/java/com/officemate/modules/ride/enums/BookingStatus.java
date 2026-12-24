package com.officemate.modules.ride.enums;

/**
 * Enumeration representing the various states of a ride booking.
 * 
 * Status Flow:
 * PENDING → CONFIRMED → PICKED_UP → DROPPED_OFF
 *         ↘ REJECTED
 *         ↘ CANCELLED (from PENDING or CONFIRMED)
 *         ↘ NO_SHOW (from CONFIRMED if rider doesn't show up)
 */
public enum BookingStatus {
    /**
     * Booking request has been submitted and is awaiting driver approval
     */
    PENDING,
    
    /**
     * Booking has been approved by the driver
     */
    CONFIRMED,
    
    /**
     * Rider has been picked up by the driver
     */
    PICKED_UP,
    
    /**
     * Rider has been dropped off at destination
     */
    DROPPED_OFF,
    
    /**
     * Booking request was rejected by the driver
     */
    REJECTED,
    
    /**
     * Booking was cancelled by rider or driver
     */
    CANCELLED,
    
    /**
     * Rider failed to show up for confirmed booking
     */
    NO_SHOW;
    
    /**
     * Check if the booking is active (rider is expected to participate)
     */
    public boolean isActive() {
        return this == CONFIRMED || this == PICKED_UP;
    }
    
    /**
     * Check if the booking is completed successfully
     */
    public boolean isCompleted() {
        return this == DROPPED_OFF;
    }
    
    /**
     * Check if the booking is finished (completed, cancelled, rejected, or no-show)
     */
    public boolean isFinished() {
        return this == DROPPED_OFF || this == CANCELLED || this == REJECTED || this == NO_SHOW;
    }
    
    /**
     * Check if the booking can be cancelled
     */
    public boolean isCancellable() {
        return this == PENDING || this == CONFIRMED;
    }
}