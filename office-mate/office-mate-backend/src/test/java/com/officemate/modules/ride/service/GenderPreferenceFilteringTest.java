package com.officemate.modules.ride.service;

import com.officemate.modules.profile.entity.DriverProfile;
import com.officemate.modules.profile.entity.RiderProfile;
import com.officemate.modules.profile.entity.UserProfile;
import com.officemate.modules.profile.repository.DriverProfileRepository;
import com.officemate.modules.profile.repository.RiderProfileRepository;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.repository.FavoriteDriverRepository;
import com.officemate.modules.ride.repository.RideBookingRepository;
import com.officemate.modules.ride.repository.RideRepository;
import com.officemate.modules.profile.service.RoutePreferencesService;
import com.officemate.shared.enums.DriverGenderPreference;
import com.officemate.shared.enums.GenderPreference;
import net.jqwik.api.*;
import org.mockito.Mockito;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

/**
 * Property-based tests for gender preference filtering functionality.
 * 
 * **Feature: ride-creation-management, Property 4: Gender Preference Enforcement**
 * 
 * Tests the property: For any combination of rider and driver gender preferences, 
 * verify that incompatible matches are filtered out according to the business rules.
 * 
 * **Validates: Requirements 12.1, 12.2**
 */
class GenderPreferenceFilteringTest {

    private DriverProfileRepository driverProfileRepository;
    private RiderProfileRepository riderProfileRepository;
    private RideBookingRepository rideBookingRepository;
    private RideRepository rideRepository;
    private RoutePreferencesService routePreferencesService;
    private FavoriteDriverRepository favoriteDriverRepository;
    private RouteMatchingServiceImpl routeMatchingService;

    private void setupMocks() {
        driverProfileRepository = Mockito.mock(DriverProfileRepository.class);
        riderProfileRepository = Mockito.mock(RiderProfileRepository.class);
        rideBookingRepository = Mockito.mock(RideBookingRepository.class);
        rideRepository = Mockito.mock(RideRepository.class);
        routePreferencesService = Mockito.mock(RoutePreferencesService.class);
        favoriteDriverRepository = Mockito.mock(FavoriteDriverRepository.class);
        
        routeMatchingService = new RouteMatchingServiceImpl(
            rideRepository,
            routePreferencesService,
            driverProfileRepository,
            riderProfileRepository,
            favoriteDriverRepository,
            rideBookingRepository
        );
    }

    /**
     * Property Test 1: Female driver with FEMALE_RIDERS_ONLY preference
     * 
     * For any female driver with FEMALE_RIDERS_ONLY preference, only female riders should be compatible.
     */
    @Property(tries = 100)
    @Label("Female driver with FEMALE_RIDERS_ONLY preference only accepts female riders")
    void femaleDriverWithFemaleRidersOnlyPreferenceFiltersCorrectly(
        @ForAll("driverIds") UUID driverId,
        @ForAll("riderIds") UUID riderId,
        @ForAll("genders") String riderGender
    ) {
        setupMocks();
        
        // Create female driver with FEMALE_RIDERS_ONLY preference
        DriverProfile femaleDriver = createDriverProfile(driverId, "FEMALE", DriverGenderPreference.FEMALE_RIDERS_ONLY);
        RiderProfile rider = createRiderProfile(riderId, riderGender, GenderPreference.NO_PREFERENCE);

        when(driverProfileRepository.findByIdWithUserProfile(driverId)).thenReturn(Optional.of(femaleDriver));
        when(riderProfileRepository.findById(riderId)).thenReturn(Optional.of(rider));

        // Act
        boolean result = routeMatchingService.checkGenderCompatibility(driverId, riderId);

        // Assert - should only accept female riders
        if ("FEMALE".equals(riderGender)) {
            assertTrue(result, "Female driver with FEMALE_RIDERS_ONLY should accept female rider");
        } else {
            assertFalse(result, "Female driver with FEMALE_RIDERS_ONLY should reject non-female rider: " + riderGender);
        }
    }

    /**
     * Property Test 2: Female rider with FEMALE_ONLY preference
     * 
     * For any female rider with FEMALE_ONLY preference, only female drivers should be compatible.
     */
    @Property(tries = 100)
    @Label("Female rider with FEMALE_ONLY preference only accepts female drivers")
    void femaleRiderWithFemaleOnlyPreferenceFiltersCorrectly(
        @ForAll("driverIds") UUID driverId,
        @ForAll("riderIds") UUID riderId,
        @ForAll("genders") String driverGender
    ) {
        setupMocks();
        
        // Create female rider with FEMALE_ONLY preference
        DriverProfile driver = createDriverProfile(driverId, driverGender, DriverGenderPreference.NO_PREFERENCE);
        RiderProfile femaleRider = createRiderProfile(riderId, "FEMALE", GenderPreference.FEMALE_ONLY);

        when(driverProfileRepository.findByIdWithUserProfile(driverId)).thenReturn(Optional.of(driver));
        when(riderProfileRepository.findById(riderId)).thenReturn(Optional.of(femaleRider));

        // Act
        boolean result = routeMatchingService.checkGenderCompatibility(driverId, riderId);

        // Assert - should only accept female drivers
        if ("FEMALE".equals(driverGender)) {
            assertTrue(result, "Female rider with FEMALE_ONLY should accept female driver");
        } else {
            assertFalse(result, "Female rider with FEMALE_ONLY should reject non-female driver: " + driverGender);
        }
    }

    /**
     * Property Test 3: Driver with ONE_FEMALE_MAXIMUM preference
     * 
     * For any driver with ONE_FEMALE_MAXIMUM preference, at most one female rider should be allowed per ride.
     */
    @Property(tries = 100)
    @Label("Driver with ONE_FEMALE_MAXIMUM preference enforces female rider limit")
    void driverWithOneFemaleMaximumPreferenceEnforcesLimit(
        @ForAll("driverIds") UUID driverId,
        @ForAll("riderIds") UUID riderId,
        @ForAll("rideIds") UUID rideId,
        @ForAll("femaleBookingCounts") long existingFemaleBookings
    ) {
        setupMocks();
        
        // Create driver with ONE_FEMALE_MAXIMUM preference and female rider
        DriverProfile driver = createDriverProfile(driverId, "MALE", DriverGenderPreference.ONE_FEMALE_MAXIMUM);
        RiderProfile femaleRider = createRiderProfile(riderId, "FEMALE", GenderPreference.NO_PREFERENCE);
        Ride ride = createRide(rideId, driverId);

        when(driverProfileRepository.findByIdWithUserProfile(driverId)).thenReturn(Optional.of(driver));
        when(riderProfileRepository.findById(riderId)).thenReturn(Optional.of(femaleRider));
        when(rideBookingRepository.countConfirmedFemaleBookingsByRide(rideId)).thenReturn(existingFemaleBookings);

        // Act
        boolean result = routeMatchingService.checkGenderCompatibilityForBooking(ride, riderId);

        // Assert - should allow if no existing female bookings, reject if already has one
        if (existingFemaleBookings == 0) {
            assertTrue(result, "Driver with ONE_FEMALE_MAXIMUM should allow first female rider");
        } else {
            assertFalse(result, "Driver with ONE_FEMALE_MAXIMUM should reject additional female riders when count is: " + existingFemaleBookings);
        }
    }

    /**
     * Property Test 4: No gender preferences should always allow matching
     * 
     * For any combination of driver and rider with no gender preferences, matching should always be allowed.
     */
    @Property(tries = 100)
    @Label("No gender preferences always allows matching")
    void noGenderPreferencesAlwaysAllowsMatching(
        @ForAll("driverIds") UUID driverId,
        @ForAll("riderIds") UUID riderId,
        @ForAll("genders") String driverGender,
        @ForAll("genders") String riderGender
    ) {
        setupMocks();
        
        // Create driver and rider with no gender preferences
        DriverProfile driver = createDriverProfile(driverId, driverGender, DriverGenderPreference.NO_PREFERENCE);
        RiderProfile rider = createRiderProfile(riderId, riderGender, GenderPreference.NO_PREFERENCE);

        when(driverProfileRepository.findByIdWithUserProfile(driverId)).thenReturn(Optional.of(driver));
        when(riderProfileRepository.findById(riderId)).thenReturn(Optional.of(rider));

        // Act
        boolean result = routeMatchingService.checkGenderCompatibility(driverId, riderId);

        // Assert - should always allow when no preferences are set
        assertTrue(result, "No gender preferences should always allow matching regardless of actual genders: driver=" + driverGender + ", rider=" + riderGender);
    }

    /**
     * Property Test 5: Missing profiles handling
     * 
     * For any combination where profiles are missing, the system should handle gracefully.
     */
    @Property(tries = 50)
    @Label("Missing profiles are handled gracefully")
    void missingProfilesAreHandledGracefully(
        @ForAll("driverIds") UUID driverId,
        @ForAll("riderIds") UUID riderId,
        @ForAll("booleans") boolean driverExists,
        @ForAll("booleans") boolean riderExists
    ) {
        setupMocks();
        
        // Setup mock responses based on existence flags
        if (driverExists) {
            DriverProfile driver = createDriverProfile(driverId, "MALE", DriverGenderPreference.NO_PREFERENCE);
            when(driverProfileRepository.findByIdWithUserProfile(driverId)).thenReturn(Optional.of(driver));
        } else {
            when(driverProfileRepository.findByIdWithUserProfile(driverId)).thenReturn(Optional.empty());
        }
        
        if (riderExists) {
            RiderProfile rider = createRiderProfile(riderId, "FEMALE", GenderPreference.FEMALE_ONLY);
            when(riderProfileRepository.findById(riderId)).thenReturn(Optional.of(rider));
        } else {
            when(riderProfileRepository.findById(riderId)).thenReturn(Optional.empty());
        }

        // Act
        boolean result = routeMatchingService.checkGenderCompatibility(driverId, riderId);

        // Assert - missing rider profile should allow, missing driver profile should reject
        if (!riderExists) {
            assertTrue(result, "Missing rider profile should allow matching (no restrictions)");
        } else if (!driverExists) {
            assertFalse(result, "Missing driver profile should reject matching");
        }
        // If both exist, the result depends on the specific preferences (covered by other tests)
    }

    // Generators for property tests

    @Provide
    Arbitrary<UUID> driverIds() {
        return Arbitraries.create(() -> UUID.randomUUID());
    }

    @Provide
    Arbitrary<UUID> riderIds() {
        return Arbitraries.create(() -> UUID.randomUUID());
    }

    @Provide
    Arbitrary<UUID> rideIds() {
        return Arbitraries.create(() -> UUID.randomUUID());
    }

    @Provide
    Arbitrary<String> genders() {
        return Arbitraries.of("MALE", "FEMALE", "OTHER");
    }

    @Provide
    Arbitrary<Long> femaleBookingCounts() {
        return Arbitraries.longs().between(0L, 3L);
    }

    @Provide
    Arbitrary<Boolean> booleans() {
        return Arbitraries.of(true, false);
    }

    // Helper methods

    private DriverProfile createDriverProfile(UUID driverId, String gender, DriverGenderPreference genderPreference) {
        UserProfile userProfile = UserProfile.builder()
            .userId(driverId)
            .gender(gender)
            .firstName("Test")
            .lastName("Driver")
            .build();

        return DriverProfile.builder()
            .driverId(driverId)
            .userProfile(userProfile)
            .genderPreference(genderPreference)
            .build();
    }

    private RiderProfile createRiderProfile(UUID riderId, String gender, GenderPreference genderPreference) {
        UserProfile userProfile = UserProfile.builder()
            .userId(riderId)
            .gender(gender)
            .firstName("Test")
            .lastName("Rider")
            .build();

        return RiderProfile.builder()
            .riderId(riderId)
            .userProfile(userProfile)
            .genderPreference(genderPreference)
            .build();
    }

    private Ride createRide(UUID rideId, UUID driverId) {
        return Ride.builder()
            .rideId(rideId)
            .driverId(driverId)
            .build();
    }
}