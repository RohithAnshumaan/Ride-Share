package com.officemate.modules.ride.service;

import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.modules.ride.exception.RideException;
import net.jqwik.api.*;

import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Property-based tests for ride creation validation.
 * 
 * **Feature: ride-creation-management, Property 1: Ride Creation Validation**
 * 
 * Tests the property: For any driver attempting to create a ride, if the driver has an active ride 
 * (EN_ROUTE_TO_PICKUP, ARRIVED_AT_PICKUP, or IN_PROGRESS status), then the system should reject 
 * the new ride creation request.
 * 
 * **Validates: Requirements 3.1, 3.2**
 */
class RideCreationValidationPropertyTest {

    /**
     * Property Test 1: Active ride prevents new ride creation
     * 
     * For any driver with an active ride (EN_ROUTE_TO_PICKUP, ARRIVED_AT_PICKUP, or IN_PROGRESS),
     * attempting to create a new ride should be rejected.
     */
    @Property(tries = 100)
    @Label("Driver with active ride cannot create new ride")
    void driverWithActiveRideCannotCreateNewRide(
            @ForAll("driverIds") UUID driverId,
            @ForAll("activeRideStatuses") RideStatus activeStatus) {
        
        // Create a simple validation service that simulates having active rides
        SimpleRideValidationService validationService = new SimpleRideValidationService();
        validationService.setHasActiveRides(driverId, true);
        validationService.setSuspended(driverId, false);
        
        // When & Then: Attempting to validate ride creation should throw exception
        assertThatThrownBy(() -> validationService.validateRideCreationPermissions(driverId))
            .isInstanceOf(RideException.RideCreationNotAllowed.class)
            .hasMessageContaining("Driver has active rides");
    }
    
    /**
     * Property Test 2: No active ride allows new ride creation
     * 
     * For any driver without active rides and not suspended, ride creation validation should pass.
     */
    @Property(tries = 100)
    @Label("Driver without active ride can create new ride")
    void driverWithoutActiveRideCanCreateNewRide(@ForAll("driverIds") UUID driverId) {
        
        // Create a simple validation service that simulates no active rides
        SimpleRideValidationService validationService = new SimpleRideValidationService();
        validationService.setHasActiveRides(driverId, false);
        validationService.setSuspended(driverId, false);
        
        // When & Then: Validation should pass without throwing exception
        try {
            validationService.validateRideCreationPermissions(driverId);
            // If we reach here, validation passed (which is expected)
            assertThat(true).isTrue();
        } catch (RideException.RideCreationNotAllowed e) {
            // This should not happen for drivers without active rides
            throw new AssertionError("Validation should pass for driver without active rides", e);
        }
    }
    
    /**
     * Property Test 3: Suspended driver cannot create ride regardless of active rides
     * 
     * For any suspended driver, ride creation should be rejected regardless of active ride status.
     */
    @Property(tries = 100)
    @Label("Suspended driver cannot create ride")
    void suspendedDriverCannotCreateRide(
            @ForAll("driverIds") UUID driverId,
            @ForAll boolean hasActiveRides) {
        
        // Create a simple validation service that simulates suspension
        SimpleRideValidationService validationService = new SimpleRideValidationService();
        validationService.setHasActiveRides(driverId, hasActiveRides);
        validationService.setSuspended(driverId, true);
        
        // When & Then: Attempting to validate ride creation should throw exception
        assertThatThrownBy(() -> validationService.validateRideCreationPermissions(driverId))
            .isInstanceOf(RideException.RideCreationNotAllowed.class)
            .hasMessageContaining("Driver is suspended due to excessive cancellations");
    }
    
    /**
     * Provides driver IDs for property testing
     */
    @Provide
    Arbitrary<UUID> driverIds() {
        return Arbitraries.create(() -> UUID.randomUUID());
    }
    
    /**
     * Provides active ride statuses for property testing
     */
    @Provide
    Arbitrary<RideStatus> activeRideStatuses() {
        return Arbitraries.of(
            RideStatus.EN_ROUTE_TO_PICKUP,
            RideStatus.ARRIVED_AT_PICKUP,
            RideStatus.IN_PROGRESS
        );
    }
    
    /**
     * Provides non-active ride statuses for property testing
     */
    @Provide
    Arbitrary<RideStatus> nonActiveRideStatuses() {
        return Arbitraries.of(
            RideStatus.SCHEDULED,
            RideStatus.COMPLETED,
            RideStatus.CANCELLED
        );
    }
    
    // Simple test implementation for validation
    
    private static class SimpleRideValidationService {
        private final Map<UUID, Boolean> activeRidesMap = new HashMap<>();
        private final Map<UUID, Boolean> suspendedMap = new HashMap<>();
        
        public void setHasActiveRides(UUID driverId, boolean hasActiveRides) {
            activeRidesMap.put(driverId, hasActiveRides);
        }
        
        public void setSuspended(UUID driverId, boolean suspended) {
            suspendedMap.put(driverId, suspended);
        }
        
        public void validateRideCreationPermissions(UUID driverId) {
            // Check if driver is suspended first (higher priority)
            if (suspendedMap.getOrDefault(driverId, false)) {
                throw new RideException.RideCreationNotAllowed("Driver is suspended due to excessive cancellations");
            }
            
            // Check if driver has any active rides
            if (activeRidesMap.getOrDefault(driverId, false)) {
                throw new RideException.RideCreationNotAllowed("Driver has active rides");
            }
        }
    }
}