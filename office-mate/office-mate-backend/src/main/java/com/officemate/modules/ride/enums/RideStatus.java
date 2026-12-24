package com.officemate.modules.ride.enums;

/**
 * Enumeration representing the various states of a ride throughout its lifecycle.
 * 
 * Status Flow:
 * SCHEDULED → EN_ROUTE_TO_PICKUP → ARRIVED_AT_PICKUP → IN_PROGRESS → COMPLETED
 *           ↘ CANCELLED (can happen from any state before IN_PROGRESS)
 */
public enum RideStatus {
    /**
     * Ride has been created and is scheduled for future departure
     */
    SCHEDULED,
    
    /**
     * Driver is en route to pickup location
     */
    EN_ROUTE_TO_PICKUP,
    
    /**
     * Driver has arrived at pickup location and is waiting for riders
     */
    ARRIVED_AT_PICKUP,
    
    /**
     * Ride is in progress with riders on board
     */
    IN_PROGRESS,
    
    /**
     * Ride has been completed successfully
     */
    COMPLETED,
    
    /**
     * Ride has been cancelled by driver or system
     */
    CANCELLED;
    
    /**
     * Check if the ride is in an active state (cannot create new rides)
     */
    public boolean isActive() {
        return this == EN_ROUTE_TO_PICKUP || 
               this == ARRIVED_AT_PICKUP || 
               this == IN_PROGRESS;
    }
    
    /**
     * Check if the ride is finished (completed or cancelled)
     */
    public boolean isFinished() {
        return this == COMPLETED || this == CANCELLED;
    }
    
    /**
     * Check if the ride can be cancelled
     */
    public boolean isCancellable() {
        return this == SCHEDULED || this == EN_ROUTE_TO_PICKUP || this == ARRIVED_AT_PICKUP;
    }
}