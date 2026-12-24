package com.officemate.modules.ride.service;

import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.entity.RideBooking;
import net.jqwik.api.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;


import static org.junit.jupiter.api.Assertions.*;

/**
 * Property-based tests for cancellation fee calculation in the booking system.
 * 
 * **Feature: ride-creation-management, Property 8: Cancellation Fee Calculation**
 * **Validates: Requirements 9.1, 9.2, 9.3**
 * 
 * Tests that for any rider cancellation:
 * - More than 2 hours before departure: 20% of fare
 * - Between 30 minutes and 2 hours: 50% of fare  
 * - Less than 30 minutes: 100% of fare
 */
class CancellationFeeCalculationPropertyTest {

    private final BookingService bookingService = new BookingServiceImpl(
        null, null, null, null, null, null, null, null, null, null
    );

    /**
     * Property 8: Cancellation Fee Calculation
     * 
     * For any booking and cancellation time, verify that:
     * 1. More than 2 hours before departure: fee = 20% of fare
     * 2. Between 30 minutes and 2 hours: fee = 50% of fare
     * 3. Less than 30 minutes: fee = 100% of fare
     * 4. After departure time: fee = 0%
     */
    @Property(tries = 100)
    @Label("Cancellation fees are calculated correctly based on time before departure")
    void cancellationFeesCalculatedCorrectlyBasedOnTimeBeforeDeparture(
            @ForAll("fareAmounts") BigDecimal fareAmount,
            @ForAll("safeMinutesBeforeDeparture") long minutesBeforeDeparture) {
        
        // Create test booking with departure time
        LocalDateTime departureTime = LocalDateTime.now().plusMinutes(minutesBeforeDeparture).plusSeconds(5);
        RideBooking booking = createTestBooking(fareAmount, departureTime);
        
        // Calculate actual fee
        BigDecimal actualFee = bookingService.calculateCancellationFee(booking);
        
        // Calculate expected fee based on business rules
        BigDecimal expectedFee = calculateExpectedCancellationFee(fareAmount, minutesBeforeDeparture);
        
        // Verify the fee matches expected calculation
        assertEquals(0, expectedFee.compareTo(actualFee),
            String.format("Cancellation fee for fare %.2f Rs with %d minutes before departure should be %.2f Rs but was %.2f Rs",
                fareAmount, minutesBeforeDeparture, expectedFee, actualFee));
        
        // Verify business rules
        if (minutesBeforeDeparture < 0) {
            assertEquals(0, BigDecimal.ZERO.compareTo(actualFee),
                "Cancellation after departure should result in zero fee");
        } else if (minutesBeforeDeparture > 120) {
            assertEquals(0, fareAmount.multiply(BigDecimal.valueOf(0.20)).compareTo(actualFee),
                "Cancellation more than 2 hours before should be 20% of fare");
        } else if (minutesBeforeDeparture > 30) {
            assertEquals(0, fareAmount.multiply(BigDecimal.valueOf(0.50)).compareTo(actualFee),
                "Cancellation between 30 minutes and 2 hours should be 50% of fare");
        } else {
            assertEquals(0, fareAmount.compareTo(actualFee),
                "Cancellation 30 minutes or less before departure should be 100% of fare");
        }
    }

    /**
     * Property: Boundary conditions for cancellation fee tiers
     * 
     * Tests specific boundary conditions:
     * - Exactly 2 hours (120 minutes): should be 50% fee
     * - Exactly 30 minutes: should be 100% fee
     * - Just above/below boundaries
     */
    @Property(tries = 50)
    @Label("Boundary conditions are handled correctly")
    void boundaryConditionsHandledCorrectly(
            @ForAll("fareAmounts") BigDecimal fareAmount,
            @ForAll("boundaryTestCases") BoundaryTestCase testCase) {
        
        LocalDateTime departureTime = LocalDateTime.now().plusMinutes(testCase.minutesBeforeDeparture).plusSeconds(5);
        RideBooking booking = createTestBooking(fareAmount, departureTime);
        
        BigDecimal actualFee = bookingService.calculateCancellationFee(booking);
        BigDecimal expectedFee = fareAmount.multiply(testCase.expectedFeePercentage);
        
        assertEquals(0, expectedFee.compareTo(actualFee),
            String.format("At %d minutes before departure, fee should be %.0f%% (%.2f Rs) but was %.2f Rs",
                testCase.minutesBeforeDeparture, 
                testCase.expectedFeePercentage.multiply(BigDecimal.valueOf(100)), 
                expectedFee, actualFee));
    }

    /**
     * Property: Fee monotonicity
     * 
     * Tests that cancellation fees increase as departure time approaches:
     * - Fees should never decrease as time to departure decreases
     * - Later cancellations should have higher or equal fees
     */
    @Property(tries = 100)
    @Label("Cancellation fees increase monotonically as departure approaches")
    void cancellationFeesIncreaseMonotonicallyAsDepartureApproaches(
            @ForAll("fareAmounts") BigDecimal fareAmount,
            @ForAll("minutesBeforeDeparture") long minutes1,
            @ForAll("minutesBeforeDeparture") long minutes2) {
        
        // Skip if either time is in the past (negative)
        if (minutes1 <= 0 || minutes2 <= 0) {
            return;
        }
        
        LocalDateTime departure1 = LocalDateTime.now().plusMinutes(minutes1).plusSeconds(5);
        LocalDateTime departure2 = LocalDateTime.now().plusMinutes(minutes2).plusSeconds(5);
        
        RideBooking booking1 = createTestBooking(fareAmount, departure1);
        RideBooking booking2 = createTestBooking(fareAmount, departure2);
        
        BigDecimal fee1 = bookingService.calculateCancellationFee(booking1);
        BigDecimal fee2 = bookingService.calculateCancellationFee(booking2);
        
        // If minutes1 < minutes2 (closer to departure), then fee1 >= fee2
        if (minutes1 < minutes2) {
            assertTrue(fee1.compareTo(fee2) >= 0,
                String.format("Fee at %d minutes (%.2f Rs) should be >= fee at %d minutes (%.2f Rs)",
                    minutes1, fee1, minutes2, fee2));
        }
        
        // If minutes1 > minutes2 (further from departure), then fee1 <= fee2
        if (minutes1 > minutes2) {
            assertTrue(fee1.compareTo(fee2) <= 0,
                String.format("Fee at %d minutes (%.2f Rs) should be <= fee at %d minutes (%.2f Rs)",
                    minutes1, fee1, minutes2, fee2));
        }
    }

    /**
     * Property: Edge case handling
     * 
     * Tests edge cases like null values, zero fare, and extreme time values
     */
    @Property(tries = 50)
    @Label("Edge cases are handled correctly")
    void edgeCasesHandledCorrectly(@ForAll("edgeCaseScenarios") EdgeCaseScenario scenario) {
        
        RideBooking booking = scenario.createBooking();
        BigDecimal fee = bookingService.calculateCancellationFee(booking);
        
        // Fee should never be null
        assertNotNull(fee, "Cancellation fee should never be null");
        
        // Fee should never be negative
        assertTrue(fee.compareTo(BigDecimal.ZERO) >= 0,
            "Cancellation fee should never be negative");
        
        // For null or invalid scenarios, fee should be zero
        if (scenario.shouldReturnZeroFee()) {
            assertEquals(0, BigDecimal.ZERO.compareTo(fee),
                "Invalid scenarios should result in zero fee, but got: " + fee);
        }
    }

    /**
     * Property: Fee percentage accuracy
     * 
     * Tests that calculated fees are exactly the expected percentage of fare amount
     */
    @Property(tries = 100)
    @Label("Fee percentages are calculated with exact precision")
    void feePercentagesCalculatedWithExactPrecision(
            @ForAll("fareAmounts") BigDecimal fareAmount,
            @ForAll("validMinutesBeforeDeparture") long minutesBeforeDeparture) {
        
        LocalDateTime departureTime = LocalDateTime.now().plusMinutes(minutesBeforeDeparture).plusSeconds(5);
        RideBooking booking = createTestBooking(fareAmount, departureTime);
        
        BigDecimal actualFee = bookingService.calculateCancellationFee(booking);
        
        // Calculate expected percentage
        BigDecimal expectedPercentage;
        if (minutesBeforeDeparture > 120) {
            expectedPercentage = BigDecimal.valueOf(0.20); // 20%
        } else if (minutesBeforeDeparture > 30) {
            expectedPercentage = BigDecimal.valueOf(0.50); // 50%
        } else {
            expectedPercentage = BigDecimal.valueOf(1.00); // 100%
        }
        
        BigDecimal expectedFee = fareAmount.multiply(expectedPercentage);
        
        assertEquals(0, expectedFee.compareTo(actualFee),
            String.format("Fee should be exactly %.0f%% of fare amount %.2f Rs, expected: %s, actual: %s",
                expectedPercentage.multiply(BigDecimal.valueOf(100)), fareAmount, expectedFee, actualFee));
        
        // Verify the percentage calculation is exact
        if (fareAmount.compareTo(BigDecimal.ZERO) > 0) {
            BigDecimal actualPercentage = actualFee.divide(fareAmount, 2, java.math.RoundingMode.HALF_UP);
            assertEquals(0, expectedPercentage.compareTo(actualPercentage),
                "Calculated percentage should match expected percentage exactly");
        }
    }

    // Helper methods and generators

    @Provide
    Arbitrary<BigDecimal> fareAmounts() {
        return Arbitraries.doubles()
                .between(10.0, 1000.0)
                .map(d -> BigDecimal.valueOf(d).setScale(2, java.math.RoundingMode.HALF_UP));
    }

    @Provide
    Arbitrary<Long> minutesBeforeDeparture() {
        return Arbitraries.longs().between(-60, 300); // -1 hour to +5 hours
    }

    @Provide
    Arbitrary<Long> validMinutesBeforeDeparture() {
        return Arbitraries.longs().between(1, 300); // 1 minute to 5 hours (positive only)
    }

    @Provide
    Arbitrary<Long> safeMinutesBeforeDeparture() {
        return Arbitraries.longs().between(-60, 300).filter(minutes -> minutes != 0); // Avoid exactly 0 minutes due to timing issues
    }

    @Provide
    Arbitrary<BoundaryTestCase> boundaryTestCases() {
        return Arbitraries.of(
            // Exact boundaries - these are the critical ones
            new BoundaryTestCase(120, BigDecimal.valueOf(0.50)), // Exactly 2 hours = 50% (not > 120)
            new BoundaryTestCase(30, BigDecimal.valueOf(1.00)),  // Exactly 30 minutes = 100% (not > 30)
            
            // Just above boundaries (should be lower fee tier)
            new BoundaryTestCase(121, BigDecimal.valueOf(0.20)), // Just over 2 hours = 20%
            new BoundaryTestCase(31, BigDecimal.valueOf(0.50)),  // Just over 30 minutes = 50%
            
            // Just below boundaries (should be higher fee tier)
            new BoundaryTestCase(119, BigDecimal.valueOf(0.50)), // Just under 2 hours = 50%
            new BoundaryTestCase(29, BigDecimal.valueOf(1.00)),  // Just under 30 minutes = 100%
            
            // Other significant points
            new BoundaryTestCase(180, BigDecimal.valueOf(0.20)), // 3 hours = 20%
            new BoundaryTestCase(60, BigDecimal.valueOf(0.50)),  // 1 hour = 50%
            new BoundaryTestCase(15, BigDecimal.valueOf(1.00)),  // 15 minutes = 100%
            new BoundaryTestCase(1, BigDecimal.valueOf(1.00))    // 1 minute = 100%
        );
    }

    @Provide
    Arbitrary<EdgeCaseScenario> edgeCaseScenarios() {
        return Arbitraries.of(
            // Null ride - should return zero
            new EdgeCaseScenario("null_ride", null, BigDecimal.valueOf(100.0), true),
            
            // Past departure time - should return zero
            new EdgeCaseScenario("past_departure", LocalDateTime.now().minusHours(1), BigDecimal.valueOf(100.0), true),
            
            // Zero fare - should calculate percentage of zero (which is zero)
            new EdgeCaseScenario("zero_fare", LocalDateTime.now().plusHours(1).plusSeconds(5), BigDecimal.ZERO, true),
            
            // Very large fare - should calculate normally
            new EdgeCaseScenario("large_fare", LocalDateTime.now().plusHours(1).plusSeconds(5), BigDecimal.valueOf(10000.0), false)
        );
    }

    private static class BoundaryTestCase {
        final long minutesBeforeDeparture;
        final BigDecimal expectedFeePercentage;
        
        BoundaryTestCase(long minutesBeforeDeparture, BigDecimal expectedFeePercentage) {
            this.minutesBeforeDeparture = minutesBeforeDeparture;
            this.expectedFeePercentage = expectedFeePercentage;
        }
    }

    private static class EdgeCaseScenario {
        final LocalDateTime departureTime;
        final BigDecimal fareAmount;
        final boolean shouldReturnZeroFee;
        
        EdgeCaseScenario(String name, LocalDateTime departureTime, BigDecimal fareAmount, boolean shouldReturnZeroFee) {
            this.departureTime = departureTime;
            this.fareAmount = fareAmount;
            this.shouldReturnZeroFee = shouldReturnZeroFee;
        }
        
        RideBooking createBooking() {
            Ride ride = null;
            if (departureTime != null) {
                ride = Ride.builder()
                    .rideId(java.util.UUID.randomUUID())
                    .departureTime(departureTime)
                    .build();
            }
                
            return RideBooking.builder()
                .bookingId(java.util.UUID.randomUUID())
                .fareAmount(fareAmount != null ? fareAmount : BigDecimal.valueOf(100.0))
                .ride(ride)
                .build();
        }
        
        boolean shouldReturnZeroFee() {
            return shouldReturnZeroFee;
        }
    }

    /**
     * Create a test booking with specified fare and departure time
     */
    private RideBooking createTestBooking(BigDecimal fareAmount, LocalDateTime departureTime) {
        Ride ride = Ride.builder()
            .rideId(java.util.UUID.randomUUID())
            .departureTime(departureTime)
            .build();
            
        return RideBooking.builder()
            .bookingId(java.util.UUID.randomUUID())
            .fareAmount(fareAmount)
            .ride(ride)
            .build();
    }

    /**
     * Calculate expected cancellation fee using the business rule:
     * - More than 2 hours: 20% of fare
     * - Between 30 minutes and 2 hours: 50% of fare
     * - Less than 30 minutes: 100% of fare
     * - After departure: 0% of fare
     */
    private BigDecimal calculateExpectedCancellationFee(BigDecimal fareAmount, long minutesBeforeDeparture) {
        // Handle the case where departure time is exactly now or in the past
        // The actual implementation uses now.isAfter(departureTime) which returns false when times are equal
        if (minutesBeforeDeparture < 0) {
            return BigDecimal.ZERO; // After departure
        } else if (minutesBeforeDeparture > 120) {
            return fareAmount.multiply(BigDecimal.valueOf(0.20)); // 20%
        } else if (minutesBeforeDeparture > 30) {
            return fareAmount.multiply(BigDecimal.valueOf(0.50)); // 50%
        } else {
            return fareAmount; // 100% (includes exactly 30 minutes and 0 minutes)
        }
    }
}
