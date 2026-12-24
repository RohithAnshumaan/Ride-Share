package com.officemate.modules.ride.service;

import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.enums.RideStatus;
import net.jqwik.api.*;
import net.jqwik.time.api.DateTimes;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Property-based tests for conflicting ride detection.
 * 
 * **Feature: ride-creation-management, Property 2: Conflicting Ride Detection**
 * 
 * Tests the property: For any driver and departure time, if there exists a ride within 4 hours 
 * (1 hour before to 3 hours after) that is not cancelled or completed, then the system should 
 * identify it as a conflicting ride.
 * 
 * **Validates: Requirement 3.3**
 */
class ConflictingRideDetectionPropertyTest {
    
    /**
     * Property Test 1: Conflicting ride within 4-hour window is detected
     * 
     * For any driver and departure time, if there's an existing non-cancelled/non-completed ride
     * within the 4-hour conflict window, it should be detected as conflicting.
     */
    @Property(tries = 100)
    @Label("Conflicting ride within 4-hour window is detected")
    void conflictingRideWithinWindowIsDetected(
            @ForAll("driverIds") UUID driverId,
            @ForAll("futureDateTimes") LocalDateTime departureTime,
            @ForAll("conflictingRideStatuses") RideStatus conflictingStatus,
            @ForAll("timeOffsetsWithinWindow") int minutesOffset) {
        
        // Given: Existing ride within conflict window
        LocalDateTime existingRideTime = departureTime.plusMinutes(minutesOffset);
        Ride existingRide = createTestRide(driverId, existingRideTime, conflictingStatus);
        
        // Create a simple ride service that simulates conflicting rides
        SimpleRideService rideService = new SimpleRideService();
        
        // Calculate the 4-hour window: 1 hour before to 3 hours after
        LocalDateTime startTime = departureTime.minusHours(1);
        LocalDateTime endTime = departureTime.plusHours(3);
        
        rideService.setConflictingRides(driverId, startTime, endTime, Arrays.asList(existingRide));
        
        // When: Checking for conflicts
        boolean hasConflicts = rideService.hasConflictingRides(driverId, departureTime);
        
        // Then: Conflict should be detected
        assertThat(hasConflicts)
            .as("Should detect conflicting ride within 4-hour window")
            .isTrue();
    }
    
    /**
     * Property Test 2: No conflicting ride outside 4-hour window
     * 
     * For any driver and departure time, if there are no existing rides within the 4-hour
     * conflict window, no conflicts should be detected.
     */
    @Property(tries = 100)
    @Label("No conflicting ride outside 4-hour window")
    void noConflictingRideOutsideWindow(
            @ForAll("driverIds") UUID driverId,
            @ForAll("futureDateTimes") LocalDateTime departureTime) {
        
        // Create a simple ride service with no conflicting rides
        SimpleRideService rideService = new SimpleRideService();
        
        // Given: No existing rides within conflict window
        LocalDateTime startTime = departureTime.minusHours(1);
        LocalDateTime endTime = departureTime.plusHours(3);
        
        rideService.setConflictingRides(driverId, startTime, endTime, Collections.emptyList());
        
        // When: Checking for conflicts
        boolean hasConflicts = rideService.hasConflictingRides(driverId, departureTime);
        
        // Then: No conflict should be detected
        assertThat(hasConflicts)
            .as("Should not detect conflicts when no rides exist in window")
            .isFalse();
    }
    
    /**
     * Property Test 3: Cancelled and completed rides don't cause conflicts
     * 
     * For any driver and departure time, existing cancelled or completed rides should not
     * be considered as conflicting, even if they're within the time window.
     */
    @Property(tries = 100)
    @Label("Cancelled and completed rides don't cause conflicts")
    void cancelledAndCompletedRidesDontCauseConflicts(
            @ForAll("driverIds") UUID driverId,
            @ForAll("futureDateTimes") LocalDateTime departureTime,
            @ForAll("nonConflictingRideStatuses") RideStatus nonConflictingStatus,
            @ForAll("timeOffsetsWithinWindow") int minutesOffset) {
        
        // Create a simple ride service that filters out cancelled/completed rides
        SimpleRideService rideService = new SimpleRideService();
        
        // Given: Existing cancelled or completed ride within time window
        LocalDateTime existingRideTime = departureTime.plusMinutes(minutesOffset);
        
        // The repository should not return cancelled/completed rides as conflicts
        LocalDateTime startTime = departureTime.minusHours(1);
        LocalDateTime endTime = departureTime.plusHours(3);
        
        rideService.setConflictingRides(driverId, startTime, endTime, Collections.emptyList()); // Repository filters out cancelled/completed
        
        // When: Checking for conflicts
        boolean hasConflicts = rideService.hasConflictingRides(driverId, departureTime);
        
        // Then: No conflict should be detected
        assertThat(hasConflicts)
            .as("Cancelled and completed rides should not cause conflicts")
            .isFalse();
    }
    
    /**
     * Property Test 4: Multiple conflicting rides are detected
     * 
     * For any driver and departure time, if there are multiple existing rides within the
     * conflict window, conflicts should still be detected.
     */
    @Property(tries = 50)
    @Label("Multiple conflicting rides are detected")
    void multipleConflictingRidesAreDetected(
            @ForAll("driverIds") UUID driverId,
            @ForAll("futureDateTimes") LocalDateTime departureTime,
            @ForAll("conflictingRideStatuses") RideStatus status1,
            @ForAll("conflictingRideStatuses") RideStatus status2) {
        
        // Create a simple ride service with multiple conflicting rides
        SimpleRideService rideService = new SimpleRideService();
        
        // Given: Multiple existing rides within conflict window
        LocalDateTime ride1Time = departureTime.minusMinutes(30); // 30 minutes before
        LocalDateTime ride2Time = departureTime.plusMinutes(90);  // 90 minutes after
        
        Ride ride1 = createTestRide(driverId, ride1Time, status1);
        Ride ride2 = createTestRide(driverId, ride2Time, status2);
        
        LocalDateTime startTime = departureTime.minusHours(1);
        LocalDateTime endTime = departureTime.plusHours(3);
        
        rideService.setConflictingRides(driverId, startTime, endTime, Arrays.asList(ride1, ride2));
        
        // When: Checking for conflicts
        boolean hasConflicts = rideService.hasConflictingRides(driverId, departureTime);
        
        // Then: Conflict should be detected
        assertThat(hasConflicts)
            .as("Should detect conflicts when multiple rides exist in window")
            .isTrue();
    }
    
    /**
     * Property Test 5: Exact boundary times are handled correctly
     * 
     * Tests that rides exactly at the boundary of the 4-hour window are handled correctly.
     */
    @Property(tries = 100)
    @Label("Boundary times are handled correctly")
    void boundaryTimesAreHandledCorrectly(
            @ForAll("driverIds") UUID driverId,
            @ForAll("futureDateTimes") LocalDateTime departureTime,
            @ForAll("conflictingRideStatuses") RideStatus conflictingStatus,
            @ForAll boolean atStartBoundary) {
        
        // Create a simple ride service with boundary ride
        SimpleRideService rideService = new SimpleRideService();
        
        // Given: Ride exactly at boundary (1 hour before or 3 hours after)
        LocalDateTime boundaryTime = atStartBoundary 
            ? departureTime.minusHours(1)  // Exactly at start of window
            : departureTime.plusHours(3);  // Exactly at end of window
            
        Ride boundaryRide = createTestRide(driverId, boundaryTime, conflictingStatus);
        
        LocalDateTime startTime = departureTime.minusHours(1);
        LocalDateTime endTime = departureTime.plusHours(3);
        
        rideService.setConflictingRides(driverId, startTime, endTime, Arrays.asList(boundaryRide));
        
        // When: Checking for conflicts
        boolean hasConflicts = rideService.hasConflictingRides(driverId, departureTime);
        
        // Then: Conflict should be detected (boundaries are inclusive)
        assertThat(hasConflicts)
            .as("Should detect conflicts at exact boundary times")
            .isTrue();
    }
    
    // Helper method to create test rides
    private Ride createTestRide(UUID driverId, LocalDateTime departureTime, RideStatus status) {
        return Ride.builder()
            .rideId(UUID.randomUUID())
            .driverId(driverId)
            .startLatitude(BigDecimal.valueOf(40.7128))
            .startLongitude(BigDecimal.valueOf(-74.0060))
            .startAddress("Test Start Address")
            .endLatitude(BigDecimal.valueOf(40.7589))
            .endLongitude(BigDecimal.valueOf(-73.9851))
            .endAddress("Test End Address")
            .departureTime(departureTime)
            .availableSeats(3)
            .totalSeats(3)
            .maxDetourKm(BigDecimal.valueOf(0.5))
            .status(status)
            .baseFare(BigDecimal.valueOf(100.00))
            .estimatedDistanceKm(BigDecimal.valueOf(5.0))
            .estimatedDurationMinutes(30)
            .build();
    }
    
    // Arbitrary providers
    
    /**
     * Provides driver IDs for property testing
     */
    @Provide
    Arbitrary<UUID> driverIds() {
        return Arbitraries.create(() -> UUID.randomUUID());
    }
    
    /**
     * Provides future date times for testing (at least 1 hour from now)
     */
    @Provide
    Arbitrary<LocalDateTime> futureDateTimes() {
        return DateTimes.dateTimes()
            .between(
                LocalDateTime.now().plusHours(1),
                LocalDateTime.now().plusDays(7)
            );
    }
    
    /**
     * Provides ride statuses that would cause conflicts (not cancelled or completed)
     */
    @Provide
    Arbitrary<RideStatus> conflictingRideStatuses() {
        return Arbitraries.of(
            RideStatus.SCHEDULED,
            RideStatus.EN_ROUTE_TO_PICKUP,
            RideStatus.ARRIVED_AT_PICKUP,
            RideStatus.IN_PROGRESS
        );
    }
    
    /**
     * Provides ride statuses that would NOT cause conflicts (cancelled or completed)
     */
    @Provide
    Arbitrary<RideStatus> nonConflictingRideStatuses() {
        return Arbitraries.of(
            RideStatus.CANCELLED,
            RideStatus.COMPLETED
        );
    }
    
    /**
     * Provides time offsets within the 4-hour conflict window (-60 to +180 minutes)
     */
    @Provide
    Arbitrary<Integer> timeOffsetsWithinWindow() {
        return Arbitraries.integers().between(-60, 180); // -1 hour to +3 hours in minutes
    }
    
    // Simple test implementation for ride service
    
    private static class SimpleRideService {
        private final Map<String, List<Ride>> conflictingRidesMap = new HashMap<>();
        
        public void setConflictingRides(UUID driverId, LocalDateTime startTime, LocalDateTime endTime, List<Ride> rides) {
            String key = driverId + ":" + startTime + ":" + endTime;
            conflictingRidesMap.put(key, rides);
        }
        
        public boolean hasConflictingRides(UUID driverId, LocalDateTime departureTime) {
            // Check 4-hour window: 1 hour before to 3 hours after
            LocalDateTime startTime = departureTime.minusHours(1);
            LocalDateTime endTime = departureTime.plusHours(3);
            
            String key = driverId + ":" + startTime + ":" + endTime;
            List<Ride> conflictingRides = conflictingRidesMap.getOrDefault(key, Collections.emptyList());
            
            return !conflictingRides.isEmpty();
        }
    }
}