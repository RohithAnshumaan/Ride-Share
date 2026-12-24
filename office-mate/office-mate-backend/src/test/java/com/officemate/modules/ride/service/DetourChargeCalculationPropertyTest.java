package com.officemate.modules.ride.service;

import net.jqwik.api.*;

import java.math.BigDecimal;
import java.math.RoundingMode;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Property-based tests for detour charge calculation in the fare calculation system.
 * 
 * **Feature: ride-creation-management, Property 7: Detour Charge Accuracy**
 * **Validates: Requirement 7.4**
 * 
 * Tests that for any booking with detour distance, the detour charges are calculated as 
 * (total detour km / 0.5) * 10 Rs, rounded up to the nearest 0.5km unit.
 */
class DetourChargeCalculationPropertyTest {

    private final FareCalculationService fareCalculationService = new FareCalculationServiceImpl();

    /**
     * Property 7: Detour Charge Accuracy
     * 
     * For any detour distance, verify that:
     * 1. Detour charges are calculated as (detourKm / 0.5km) rounded up * 10 Rs
     * 2. Zero or negative detour results in zero charges
     * 3. Any positive detour results in at least 10 Rs charge (minimum one unit)
     * 4. Charges increase in 10 Rs increments for each 0.5km unit
     */
    @Property(tries = 100)
    @Label("Detour charges are calculated correctly using 0.5km units at 10 Rs per unit")
    void detourChargesCalculatedCorrectlyUsingHalfKmUnits(
            @ForAll("detourDistances") BigDecimal detourKm) {
        
        // Calculate charges using the service
        BigDecimal actualCharges = fareCalculationService.calculateDetourCharges(detourKm);
        
        // Calculate expected charges manually
        BigDecimal expectedCharges = calculateExpectedDetourCharges(detourKm);
        
        // Verify the charges match expected calculation
        assertEquals(expectedCharges, actualCharges,
            String.format("Detour charges for %.3f km should be %.2f Rs but was %.2f Rs", 
                detourKm, expectedCharges, actualCharges));
        
        // Verify business rules
        if (detourKm.compareTo(BigDecimal.ZERO) <= 0) {
            assertEquals(BigDecimal.ZERO, actualCharges,
                "Zero or negative detour should result in zero charges");
        } else {
            assertTrue(actualCharges.compareTo(BigDecimal.valueOf(10)) >= 0,
                "Any positive detour should result in at least 10 Rs charge");
            
            // Verify charges are multiples of 10 Rs
            BigDecimal remainder = actualCharges.remainder(BigDecimal.valueOf(10));
            assertEquals(BigDecimal.ZERO, remainder,
                "Detour charges should be multiples of 10 Rs");
        }
    }

    /**
     * Property: Detour charge unit boundaries
     * 
     * Tests specific boundary conditions for 0.5km units:
     * - 0.1km should charge 10 Rs (1 unit)
     * - 0.5km should charge 10 Rs (1 unit)
     * - 0.6km should charge 20 Rs (2 units)
     * - 1.0km should charge 20 Rs (2 units)
     */
    @Property(tries = 50)
    @Label("Detour charges respect 0.5km unit boundaries")
    void detourChargesRespectHalfKmUnitBoundaries(
            @ForAll("unitMultipliers") int units,
            @ForAll("fractionalParts") BigDecimal fraction) {
        
        // Create test distance: (units * 0.5) + fraction
        BigDecimal baseDistance = BigDecimal.valueOf(units).multiply(BigDecimal.valueOf(0.5));
        BigDecimal testDistance = baseDistance.add(fraction);
        
        // Ensure positive distance
        if (testDistance.compareTo(BigDecimal.ZERO) <= 0) {
            testDistance = BigDecimal.valueOf(0.1);
        }
        
        BigDecimal actualCharges = fareCalculationService.calculateDetourCharges(testDistance);
        
        // Calculate expected units (rounded up)
        int expectedUnits = testDistance.divide(BigDecimal.valueOf(0.5), 0, RoundingMode.UP).intValue();
        BigDecimal expectedCharges = BigDecimal.valueOf(expectedUnits * 10);
        
        assertEquals(expectedCharges, actualCharges,
            String.format("Distance %.3f km should result in %d units (%s Rs) but got %s Rs",
                testDistance, expectedUnits, expectedCharges, actualCharges));
        
        // Verify unit calculation logic
        if (fraction.compareTo(BigDecimal.ZERO) > 0) {
            // If there's any fractional part beyond the base units, we need one more unit
            assertTrue(actualCharges.compareTo(BigDecimal.valueOf(units * 10)) >= 0,
                "Charges should account for fractional parts");
        }
    }

    /**
     * Property: Detour charge monotonicity
     * 
     * Tests that detour charges increase monotonically with distance:
     * - If distance1 < distance2, then charges1 <= charges2
     * - Charges should never decrease as distance increases
     */
    @Property(tries = 100)
    @Label("Detour charges increase monotonically with distance")
    void detourChargesIncreaseMonotonicallyWithDistance(
            @ForAll("detourDistances") BigDecimal distance1,
            @ForAll("detourDistances") BigDecimal distance2) {
        
        // Ensure both distances are positive for meaningful comparison
        if (distance1.compareTo(BigDecimal.ZERO) <= 0 || distance2.compareTo(BigDecimal.ZERO) <= 0) {
            return; // Skip this test case
        }
        
        BigDecimal charges1 = fareCalculationService.calculateDetourCharges(distance1);
        BigDecimal charges2 = fareCalculationService.calculateDetourCharges(distance2);
        
        // If distance1 <= distance2, then charges1 <= charges2
        if (distance1.compareTo(distance2) <= 0) {
            assertTrue(charges1.compareTo(charges2) <= 0,
                String.format("Charges should not decrease: %.3f km (%.2f Rs) vs %.3f km (%.2f Rs)",
                    distance1, charges1, distance2, charges2));
        }
        
        // If distance1 > distance2, then charges1 >= charges2
        if (distance1.compareTo(distance2) > 0) {
            assertTrue(charges1.compareTo(charges2) >= 0,
                String.format("Charges should not decrease: %.3f km (%.2f Rs) vs %.3f km (%.2f Rs)",
                    distance2, charges2, distance1, charges1));
        }
    }

    /**
     * Property: Specific boundary value testing
     * 
     * Tests exact boundary values that are critical for the 0.5km unit system:
     * - Exactly 0.5km increments should result in exact 10 Rs increments
     * - Values just above boundaries should round up to next unit
     */
    @Property(tries = 20)
    @Label("Boundary values are handled correctly")
    void boundaryValuesHandledCorrectly(@ForAll("boundaryTestCases") BoundaryTestCase testCase) {
        
        BigDecimal actualCharges = fareCalculationService.calculateDetourCharges(testCase.distance);
        
        assertEquals(testCase.expectedCharges, actualCharges,
            String.format("Distance %.3f km should charge %.2f Rs but charged %.2f Rs",
                testCase.distance, testCase.expectedCharges, actualCharges));
    }

    /**
     * Property: Edge case handling
     * 
     * Tests edge cases like null, zero, and very small/large values
     */
    @Property(tries = 50)
    @Label("Edge cases are handled correctly")
    void edgeCasesHandledCorrectly(@ForAll("edgeCaseDistances") BigDecimal distance) {
        
        BigDecimal charges = fareCalculationService.calculateDetourCharges(distance);
        
        // Charges should never be null
        assertNotNull(charges, "Detour charges should never be null");
        
        // Charges should never be negative
        assertTrue(charges.compareTo(BigDecimal.ZERO) >= 0,
            "Detour charges should never be negative");
        
        // For non-positive distances, charges should be zero
        if (distance == null || distance.compareTo(BigDecimal.ZERO) <= 0) {
            assertEquals(BigDecimal.ZERO, charges,
                "Non-positive distances should result in zero charges");
        }
    }

    // Helper methods and generators

    @Provide
    Arbitrary<BigDecimal> detourDistances() {
        return Arbitraries.doubles()
                .between(0.0, 10.0)
                .map(d -> BigDecimal.valueOf(d).setScale(3, RoundingMode.HALF_UP));
    }

    @Provide
    Arbitrary<Integer> unitMultipliers() {
        return Arbitraries.integers().between(0, 10);
    }

    @Provide
    Arbitrary<BigDecimal> fractionalParts() {
        return Arbitraries.doubles()
                .between(0.0, 0.49)
                .map(d -> BigDecimal.valueOf(d).setScale(3, RoundingMode.HALF_UP));
    }

    @Provide
    Arbitrary<BoundaryTestCase> boundaryTestCases() {
        return Arbitraries.of(
            // Exact boundaries
            new BoundaryTestCase(BigDecimal.valueOf(0.5), BigDecimal.valueOf(10)),
            new BoundaryTestCase(BigDecimal.valueOf(1.0), BigDecimal.valueOf(20)),
            new BoundaryTestCase(BigDecimal.valueOf(1.5), BigDecimal.valueOf(30)),
            new BoundaryTestCase(BigDecimal.valueOf(2.0), BigDecimal.valueOf(40)),
            
            // Just above boundaries (should round up)
            new BoundaryTestCase(BigDecimal.valueOf(0.501), BigDecimal.valueOf(20)),
            new BoundaryTestCase(BigDecimal.valueOf(1.001), BigDecimal.valueOf(30)),
            new BoundaryTestCase(BigDecimal.valueOf(1.501), BigDecimal.valueOf(40)),
            
            // Just below boundaries
            new BoundaryTestCase(BigDecimal.valueOf(0.499), BigDecimal.valueOf(10)),
            new BoundaryTestCase(BigDecimal.valueOf(0.999), BigDecimal.valueOf(20)),
            new BoundaryTestCase(BigDecimal.valueOf(1.499), BigDecimal.valueOf(30)),
            
            // Very small values
            new BoundaryTestCase(BigDecimal.valueOf(0.001), BigDecimal.valueOf(10)),
            new BoundaryTestCase(BigDecimal.valueOf(0.1), BigDecimal.valueOf(10)),
            new BoundaryTestCase(BigDecimal.valueOf(0.25), BigDecimal.valueOf(10))
        );
    }

    @Provide
    Arbitrary<BigDecimal> edgeCaseDistances() {
        return Arbitraries.oneOf(
            // Null case handled by service
            Arbitraries.just(BigDecimal.ZERO),
            Arbitraries.just(BigDecimal.valueOf(-1.0)),
            Arbitraries.just(BigDecimal.valueOf(-0.1)),
            Arbitraries.just(BigDecimal.valueOf(0.001)),
            Arbitraries.just(BigDecimal.valueOf(100.0)),
            Arbitraries.just(BigDecimal.valueOf(999.999))
        );
    }

    private static class BoundaryTestCase {
        final BigDecimal distance;
        final BigDecimal expectedCharges;
        
        BoundaryTestCase(BigDecimal distance, BigDecimal expectedCharges) {
            this.distance = distance;
            this.expectedCharges = expectedCharges;
        }
    }

    /**
     * Calculate expected detour charges using the business rule:
     * (detourKm / 0.5km) rounded up * 10 Rs
     */
    private BigDecimal calculateExpectedDetourCharges(BigDecimal detourKm) {
        if (detourKm == null || detourKm.compareTo(BigDecimal.ZERO) <= 0) {
            return BigDecimal.ZERO;
        }
        
        // Calculate number of 0.5km units (rounded up)
        BigDecimal units = detourKm.divide(BigDecimal.valueOf(0.5), 0, RoundingMode.UP);
        
        // Calculate charges: units * 10 Rs per unit
        return units.multiply(BigDecimal.valueOf(10));
    }
}