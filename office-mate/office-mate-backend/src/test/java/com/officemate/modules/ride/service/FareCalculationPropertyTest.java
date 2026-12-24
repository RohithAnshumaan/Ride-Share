package com.officemate.modules.ride.service;

import net.jqwik.api.*;
import net.jqwik.api.constraints.BigRange;
import net.jqwik.api.constraints.IntRange;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Property-based tests for FareCalculationService.
 * Validates Requirements 4.2, 4.3 - Fare calculation consistency across different times and distances.
 */
class FareCalculationPropertyTest {
    
    private final FareCalculationService fareCalculationService = new FareCalculationServiceImpl();
    
    /**
     * Property 6: Fare Calculation Consistency
     * Validates: Requirements 4.2, 4.3
     * 
     * Tests that fare calculation follows consistent business rules:
     * - Peak hours (7-10 AM, 5-8 PM): 11 Rs per km
     * - Off-peak hours: 10 Rs per km
     * - Fare is always proportional to distance
     */
    @Property(tries = 100)
    @Label("Fare calculation should follow consistent peak/off-peak rates")
    void fareCalculationShouldFollowConsistentRates(
            @ForAll @BigRange(min = "0.1", max = "100.0") BigDecimal distanceKm,
            @ForAll @IntRange(min = 0, max = 23) int hour,
            @ForAll @IntRange(min = 0, max = 59) int minute) {
        
        // Arrange
        LocalDateTime departureTime = LocalDateTime.of(2024, 1, 15, hour, minute);
        
        // Act
        BigDecimal calculatedFare = fareCalculationService.calculateBaseFare(distanceKm, departureTime);
        
        // Assert - Calculate expected fare based on business rules
        boolean isPeakHour = fareCalculationService.isPeakHour(departureTime);
        BigDecimal expectedRatePerKm = isPeakHour ? 
            BigDecimal.valueOf(11.0) : // 110 Rs per 10km = 11 Rs per km
            BigDecimal.valueOf(10.0);  // 100 Rs per 10km = 10 Rs per km
        
        BigDecimal expectedFare = distanceKm.multiply(expectedRatePerKm)
            .setScale(2, RoundingMode.HALF_UP);
        
        assertThat(calculatedFare)
            .as("Fare should match expected rate for distance %s km at %s (peak: %s)", 
                distanceKm, departureTime, isPeakHour)
            .isEqualByComparingTo(expectedFare);
    }
    
    /**
     * Property: Peak Hour Classification Consistency
     * Validates that peak hour determination is consistent and follows business rules.
     */
    @Property(tries = 50)
    @Label("Peak hour classification should be consistent")
    void peakHourClassificationShouldBeConsistent(
            @ForAll @IntRange(min = 0, max = 23) int hour) {
        
        // Arrange
        LocalDateTime dateTime = LocalDateTime.of(2024, 1, 15, hour, 0);
        
        // Act
        boolean isPeak = fareCalculationService.isPeakHour(dateTime);
        
        // Assert - Peak hours are 7-10 AM and 5-8 PM
        boolean expectedPeak = (hour >= 7 && hour < 10) || (hour >= 17 && hour < 20);
        
        assertThat(isPeak)
            .as("Hour %d should %s be peak hour", hour, expectedPeak ? "" : "not")
            .isEqualTo(expectedPeak);
    }
    
    /**
     * Property: Fare Monotonicity
     * Validates that fare increases monotonically with distance for the same time.
     */
    @Property(tries = 50)
    @Label("Fare should increase monotonically with distance")
    void fareShouldIncreaseMonotonicallyWithDistance(
            @ForAll @BigRange(min = "0.1", max = "50.0") BigDecimal distance1,
            @ForAll @BigRange(min = "0.1", max = "50.0") BigDecimal distance2,
            @ForAll @IntRange(min = 0, max = 23) int hour) {
        
        Assume.that(distance1.compareTo(distance2) != 0);
        
        // Arrange
        LocalDateTime departureTime = LocalDateTime.of(2024, 1, 15, hour, 0);
        BigDecimal smallerDistance = distance1.min(distance2);
        BigDecimal largerDistance = distance1.max(distance2);
        
        // Act
        BigDecimal smallerFare = fareCalculationService.calculateBaseFare(smallerDistance, departureTime);
        BigDecimal largerFare = fareCalculationService.calculateBaseFare(largerDistance, departureTime);
        
        // Assert
        assertThat(largerFare)
            .as("Fare for larger distance (%s km) should be greater than fare for smaller distance (%s km)", 
                largerDistance, smallerDistance)
            .isGreaterThan(smallerFare);
    }
    
    /**
     * Property: Peak vs Off-Peak Fare Difference
     * Validates that peak hour fares are consistently higher than off-peak fares for the same distance.
     */
    @Property(tries = 50)
    @Label("Peak hour fares should be higher than off-peak fares")
    void peakFaresShouldBeHigherThanOffPeakFares(
            @ForAll @BigRange(min = "1.0", max = "50.0") BigDecimal distanceKm) {
        
        // Arrange
        LocalDateTime peakTime = LocalDateTime.of(2024, 1, 15, 8, 0); // 8 AM - peak
        LocalDateTime offPeakTime = LocalDateTime.of(2024, 1, 15, 14, 0); // 2 PM - off-peak
        
        // Act
        BigDecimal peakFare = fareCalculationService.calculateBaseFare(distanceKm, peakTime);
        BigDecimal offPeakFare = fareCalculationService.calculateBaseFare(distanceKm, offPeakTime);
        
        // Assert
        assertThat(peakFare)
            .as("Peak fare should be higher than off-peak fare for distance %s km", distanceKm)
            .isGreaterThan(offPeakFare);
        
        // Verify the exact ratio (110/100 = 1.1)
        BigDecimal expectedRatio = BigDecimal.valueOf(1.1);
        BigDecimal actualRatio = peakFare.divide(offPeakFare, 2, RoundingMode.HALF_UP);
        
        assertThat(actualRatio)
            .as("Peak to off-peak fare ratio should be 1.1")
            .isEqualByComparingTo(expectedRatio);
    }
    
    /**
     * Property: Booking Fare Calculation Consistency
     * Validates that booking fare correctly adds detour charges to base fare.
     */
    @Property(tries = 50)
    @Label("Booking fare should correctly add detour charges to base fare")
    void bookingFareShouldCorrectlyAddDetourCharges(
            @ForAll @BigRange(min = "10.0", max = "100.0") BigDecimal baseFare,
            @ForAll @BigRange(min = "0.0", max = "5.0") BigDecimal detourKm) {
        
        // Act
        BigDecimal bookingFare = fareCalculationService.calculateBookingFare(baseFare, detourKm);
        BigDecimal detourCharges = fareCalculationService.calculateDetourCharges(detourKm);
        
        // Assert
        BigDecimal expectedBookingFare = baseFare.add(detourCharges);
        
        assertThat(bookingFare)
            .as("Booking fare should equal base fare (%s) plus detour charges (%s)", baseFare, detourCharges)
            .isEqualByComparingTo(expectedBookingFare);
    }
    
    /**
     * Property: Zero and Negative Distance Handling
     * Validates that zero or negative distances return zero fare.
     */
    @Property(tries = 20)
    @Label("Zero or negative distances should return zero fare")
    void zeroOrNegativeDistancesShouldReturnZeroFare(
            @ForAll @BigRange(min = "-10.0", max = "0.0") BigDecimal distance,
            @ForAll @IntRange(min = 0, max = 23) int hour) {
        
        // Arrange
        LocalDateTime departureTime = LocalDateTime.of(2024, 1, 15, hour, 0);
        
        // Act
        BigDecimal fare = fareCalculationService.calculateBaseFare(distance, departureTime);
        
        // Assert
        assertThat(fare)
            .as("Fare for distance %s should be zero", distance)
            .isEqualByComparingTo(BigDecimal.ZERO);
    }
}