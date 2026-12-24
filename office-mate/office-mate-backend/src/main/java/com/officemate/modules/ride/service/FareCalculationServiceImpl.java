package com.officemate.modules.ride.service;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;

/**
 * Implementation of FareCalculationService interface.
 * Handles fare calculation based on distance, time, and detour charges.
 */
@Service
@Slf4j
public class FareCalculationServiceImpl implements FareCalculationService {
    
    // Fare rates (Rs per 10km)
    private static final BigDecimal PEAK_RATE_PER_10KM = BigDecimal.valueOf(110);
    private static final BigDecimal OFF_PEAK_RATE_PER_10KM = BigDecimal.valueOf(100);
    
    // Detour charges
    private static final BigDecimal DETOUR_CHARGE_PER_UNIT = BigDecimal.valueOf(10); // Rs per 0.5km unit
    private static final BigDecimal DETOUR_UNIT_SIZE = BigDecimal.valueOf(0.5); // 0.5km units
    
    // Peak hours: 7-10 AM and 5-8 PM
    private static final int MORNING_PEAK_START = 7;
    private static final int MORNING_PEAK_END = 10;
    private static final int EVENING_PEAK_START = 17; // 5 PM
    private static final int EVENING_PEAK_END = 20;   // 8 PM
    
    @Override
    public BigDecimal calculateBaseFare(BigDecimal distanceKm, LocalDateTime departureTime) {
        log.debug("Calculating base fare for distance: {} km at time: {}", distanceKm, departureTime);
        
        if (distanceKm == null || distanceKm.compareTo(BigDecimal.ZERO) <= 0) {
            return BigDecimal.ZERO;
        }
        
        // Determine rate based on peak/off-peak hours
        BigDecimal ratePerKm = isPeakHour(departureTime) ? 
            PEAK_RATE_PER_10KM.divide(BigDecimal.valueOf(10), 2, RoundingMode.HALF_UP) :
            OFF_PEAK_RATE_PER_10KM.divide(BigDecimal.valueOf(10), 2, RoundingMode.HALF_UP);
        
        // Calculate fare: distance * rate per km
        BigDecimal baseFare = distanceKm.multiply(ratePerKm);
        
        // Round to 2 decimal places
        baseFare = baseFare.setScale(2, RoundingMode.HALF_UP);
        
        log.debug("Calculated base fare: {} Rs (rate: {} Rs/km, peak: {})", 
                 baseFare, ratePerKm, isPeakHour(departureTime));
        
        return baseFare;
    }
    
    @Override
    public BigDecimal calculateBookingFare(BigDecimal baseFare, BigDecimal totalDetourKm) {
        log.debug("Calculating booking fare with base fare: {} Rs and detour: {} km", baseFare, totalDetourKm);
        
        if (baseFare == null) {
            baseFare = BigDecimal.ZERO;
        }
        
        BigDecimal detourCharges = calculateDetourCharges(totalDetourKm);
        BigDecimal totalFare = baseFare.add(detourCharges);
        
        log.debug("Calculated booking fare: {} Rs (base: {} Rs + detour: {} Rs)", 
                 totalFare, baseFare, detourCharges);
        
        return totalFare;
    }
    
    @Override
    public BigDecimal calculateDetourCharges(BigDecimal detourKm) {
        if (detourKm == null || detourKm.compareTo(BigDecimal.ZERO) <= 0) {
            return BigDecimal.ZERO;
        }
        
        // Calculate number of 0.5km units (rounded up)
        BigDecimal units = detourKm.divide(DETOUR_UNIT_SIZE, 0, RoundingMode.UP);
        
        // Calculate charges: units * charge per unit
        BigDecimal charges = units.multiply(DETOUR_CHARGE_PER_UNIT);
        
        log.debug("Calculated detour charges: {} Rs for {} km ({} units)", 
                 charges, detourKm, units);
        
        return charges;
    }
    
    @Override
    public boolean isPeakHour(LocalDateTime dateTime) {
        if (dateTime == null) {
            return false;
        }
        
        int hour = dateTime.getHour();
        
        // Morning peak: 7-10 AM
        boolean isMorningPeak = hour >= MORNING_PEAK_START && hour < MORNING_PEAK_END;
        
        // Evening peak: 5-8 PM
        boolean isEveningPeak = hour >= EVENING_PEAK_START && hour < EVENING_PEAK_END;
        
        boolean isPeak = isMorningPeak || isEveningPeak;
        
        log.debug("Time {} is {} peak hour (hour: {})", dateTime, isPeak ? "a" : "not a", hour);
        
        return isPeak;
    }
}