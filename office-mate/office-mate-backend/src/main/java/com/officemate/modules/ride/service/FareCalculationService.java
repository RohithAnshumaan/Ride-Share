package com.officemate.modules.ride.service;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Service interface for fare calculation operations.
 * Handles base fare calculation and detour charges.
 */
public interface FareCalculationService {
    
    /**
     * Calculates the base fare for a ride based on distance and departure time.
     * Applies peak/off-peak rates according to business rules.
     * 
     * Peak hours: 7-10 AM and 5-8 PM (110 Rs per 10km)
     * Off-peak hours: All other times (100 Rs per 10km)
     * 
     * @param distanceKm The distance of the ride in kilometers
     * @param departureTime The departure time to determine peak/off-peak rates
     * @return The calculated base fare amount
     */
    BigDecimal calculateBaseFare(BigDecimal distanceKm, LocalDateTime departureTime);
    
    /**
     * Calculates the booking fare including detour charges.
     * Adds detour charges (10 Rs per 0.5km unit) to the base fare.
     * 
     * @param baseFare The base fare of the ride
     * @param totalDetourKm The total detour distance in kilometers
     * @return The total fare including detour charges
     */
    BigDecimal calculateBookingFare(BigDecimal baseFare, BigDecimal totalDetourKm);
    
    /**
     * Calculates detour charges based on distance.
     * Charges 10 Rs per 0.5km unit, rounded up to nearest 0.5km.
     * 
     * @param detourKm The detour distance in kilometers
     * @return The detour charge amount
     */
    BigDecimal calculateDetourCharges(BigDecimal detourKm);
    
    /**
     * Determines if the given time falls within peak hours.
     * Peak hours: 7-10 AM and 5-8 PM
     * 
     * @param dateTime The time to check
     * @return true if within peak hours, false otherwise
     */
    boolean isPeakHour(LocalDateTime dateTime);
}