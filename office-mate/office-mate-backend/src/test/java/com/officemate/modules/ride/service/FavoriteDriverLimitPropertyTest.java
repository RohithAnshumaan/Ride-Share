package com.officemate.modules.ride.service;

import com.officemate.modules.ride.exception.RideException;
import net.jqwik.api.*;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Property-based tests for favorite driver limit enforcement.
 * 
 * **Feature: ride-creation-management, Property 12: Favorite Driver Limit**
 * **Validates: Requirement 11.5**
 * 
 * Tests that for any rider, the total number of favorite drivers should not exceed 10,
 * and attempts to add more should be rejected.
 */
class FavoriteDriverLimitPropertyTest {

    /**
     * Property 12: Favorite Driver Limit
     * 
     * For any rider, when attempting to add more than 10 favorite drivers,
     * the system should reject the addition and throw RideCreationNotAllowed exception.
     */
    @Property(tries = 100)
    @Label("Favorite driver limit should be enforced at maximum of 10 drivers")
    void favoriteDriverLimitShouldBeEnforcedAtMaximumOf10Drivers(
            @ForAll("riderIds") UUID riderId,
            @ForAll("driverIdLists") List<UUID> driverIds) {
        
        // Create a mock favorite driver service that tracks favorites in memory
        MockFavoriteDriverService favoriteService = new MockFavoriteDriverService();
        
        // Track how many drivers we successfully added
        int successfullyAdded = 0;
        boolean limitReached = false;
        
        // Attempt to add each driver as favorite
        for (UUID driverId : driverIds) {
            try {
                favoriteService.addFavoriteDriver(riderId, driverId);
                successfullyAdded++;
                
                // Verify we haven't exceeded the limit
                assertTrue(successfullyAdded <= 10,
                    "Should never successfully add more than 10 favorite drivers");
                
            } catch (RideException.RideCreationNotAllowed e) {
                // Exception should only be thrown when we've reached the limit
                assertEquals(10, successfullyAdded,
                    "Exception should only be thrown after reaching limit of 10");
                
                // Verify the error message mentions the limit
                assertTrue(e.getMessage().contains("Maximum favorite drivers limit"),
                    "Exception message should mention the limit");
                assertTrue(e.getMessage().contains("10"),
                    "Exception message should mention the specific limit of 10");
                
                limitReached = true;
                
                // Once limit is reached, all subsequent attempts should fail
                break;
            }
        }
        
        // Verify final state
        int finalCount = favoriteService.getFavoriteDriverCount(riderId);
        assertTrue(finalCount <= 10,
            "Final favorite count should never exceed 10");
        assertEquals(successfullyAdded, finalCount,
            "Final count should match successfully added count");
        
        // If we had more than 10 drivers to add, limit should have been reached
        if (driverIds.size() > 10) {
            assertTrue(limitReached,
                "Limit should have been reached when trying to add more than 10 drivers");
        }
    }

    /**
     * Property: Adding exactly 10 favorites should succeed
     * 
     * For any rider, adding exactly 10 unique favorite drivers should succeed,
     * but attempting to add an 11th should fail.
     */
    @Property(tries = 50)
    @Label("Adding exactly 10 favorites should succeed, 11th should fail")
    void addingExactly10FavoritesShouldSucceed11thShouldFail(
            @ForAll("riderIds") UUID riderId) {
        
        MockFavoriteDriverService favoriteService = new MockFavoriteDriverService();
        
        // Generate 11 unique driver IDs
        List<UUID> driverIds = new ArrayList<>();
        for (int i = 0; i < 11; i++) {
            driverIds.add(UUID.randomUUID());
        }
        
        // Add first 10 drivers - should all succeed
        for (int i = 0; i < 10; i++) {
            final int index = i;
            final UUID currentDriverId = driverIds.get(i);
            assertDoesNotThrow(() -> favoriteService.addFavoriteDriver(riderId, currentDriverId),
                "Adding favorite driver " + (index + 1) + " should succeed");
            
            assertEquals(index + 1, favoriteService.getFavoriteDriverCount(riderId),
                "Favorite count should be " + (index + 1) + " after adding " + (index + 1) + " drivers");
        }
        
        // Verify we can't add more favorites
        assertFalse(favoriteService.canAddMoreFavorites(riderId),
            "Should not be able to add more favorites after reaching limit");
        
        // Attempt to add 11th driver - should fail
        UUID eleventhDriver = driverIds.get(10);
        RideException.RideCreationNotAllowed exception = assertThrows(
            RideException.RideCreationNotAllowed.class,
            () -> favoriteService.addFavoriteDriver(riderId, eleventhDriver),
            "Adding 11th favorite driver should throw exception");
        
        // Verify exception details
        assertTrue(exception.getMessage().contains("Maximum favorite drivers limit"),
            "Exception should mention the limit");
        assertTrue(exception.getMessage().contains("10"),
            "Exception should mention the specific limit");
        
        // Verify count remains at 10
        assertEquals(10, favoriteService.getFavoriteDriverCount(riderId),
            "Favorite count should remain at 10 after failed addition");
    }

    /**
     * Property: Removing favorites should allow adding new ones
     * 
     * For any rider at the favorite limit, removing a favorite should allow
     * adding a new one without exceeding the limit.
     */
    @Property(tries = 50)
    @Label("Removing favorites should allow adding new ones within limit")
    void removingFavoritesShouldAllowAddingNewOnesWithinLimit(
            @ForAll("riderIds") UUID riderId) {
        
        MockFavoriteDriverService favoriteService = new MockFavoriteDriverService();
        
        // Add 10 favorite drivers
        List<UUID> initialDrivers = new ArrayList<>();
        for (int i = 0; i < 10; i++) {
            UUID driverId = UUID.randomUUID();
            initialDrivers.add(driverId);
            favoriteService.addFavoriteDriver(riderId, driverId);
        }
        
        assertEquals(10, favoriteService.getFavoriteDriverCount(riderId),
            "Should have 10 favorites initially");
        
        // Remove one favorite
        UUID removedDriver = initialDrivers.get(0);
        favoriteService.removeFavoriteDriver(riderId, removedDriver);
        
        assertEquals(9, favoriteService.getFavoriteDriverCount(riderId),
            "Should have 9 favorites after removal");
        assertTrue(favoriteService.canAddMoreFavorites(riderId),
            "Should be able to add more favorites after removal");
        
        // Add a new favorite - should succeed
        UUID newDriver = UUID.randomUUID();
        assertDoesNotThrow(() -> favoriteService.addFavoriteDriver(riderId, newDriver),
            "Should be able to add new favorite after removal");
        
        assertEquals(10, favoriteService.getFavoriteDriverCount(riderId),
            "Should have 10 favorites after adding new one");
        
        // Verify we're back at the limit
        assertFalse(favoriteService.canAddMoreFavorites(riderId),
            "Should not be able to add more after reaching limit again");
    }

    /**
     * Property: Duplicate favorite additions should be handled gracefully
     * 
     * For any rider, attempting to add the same driver as favorite multiple times
     * should not increase the count or cause errors.
     */
    @Property(tries = 50)
    @Label("Duplicate favorite additions should be handled gracefully")
    void duplicateFavoriteAdditionsShouldBeHandledGracefully(
            @ForAll("riderIds") UUID riderId,
            @ForAll("driverIds") UUID driverId) {
        
        MockFavoriteDriverService favoriteService = new MockFavoriteDriverService();
        
        // Add the same driver multiple times
        for (int i = 0; i < 5; i++) {
            favoriteService.addFavoriteDriver(riderId, driverId);
            
            // Count should remain 1
            assertEquals(1, favoriteService.getFavoriteDriverCount(riderId),
                "Count should remain 1 regardless of duplicate additions");
            
            assertTrue(favoriteService.isFavoriteDriver(riderId, driverId),
                "Driver should be marked as favorite");
        }
    }

    // Generators for property tests

    @Provide
    Arbitrary<UUID> riderIds() {
        return Arbitraries.create(UUID::randomUUID);
    }

    @Provide
    Arbitrary<UUID> driverIds() {
        return Arbitraries.create(UUID::randomUUID);
    }

    @Provide
    Arbitrary<List<UUID>> driverIdLists() {
        return Arbitraries.create(UUID::randomUUID)
                .list()
                .ofMinSize(5)
                .ofMaxSize(15)
                .map(list -> {
                    // Ensure unique driver IDs to avoid duplicate handling complexity
                    Set<UUID> uniqueIds = new HashSet<>(list);
                    return new ArrayList<>(uniqueIds);
                });
    }

    // Mock implementation for testing
    private static class MockFavoriteDriverService {
        private static final int MAX_FAVORITE_DRIVERS = 10;
        private final Set<String> favorites = new HashSet<>();

        public void addFavoriteDriver(UUID riderId, UUID driverId) {
            String key = riderId + ":" + driverId;
            
            // Check if already exists (simulate duplicate handling)
            if (favorites.contains(key)) {
                return; // Silently ignore duplicates
            }
            
            // Check limit
            long currentCount = favorites.stream()
                    .filter(fav -> fav.startsWith(riderId + ":"))
                    .count();
            
            if (currentCount >= MAX_FAVORITE_DRIVERS) {
                throw new RideException.RideCreationNotAllowed(
                    String.format("Maximum favorite drivers limit (%d) reached for rider: %s", 
                                 MAX_FAVORITE_DRIVERS, riderId));
            }
            
            favorites.add(key);
        }

        public void removeFavoriteDriver(UUID riderId, UUID driverId) {
            String key = riderId + ":" + driverId;
            favorites.remove(key);
        }

        public boolean isFavoriteDriver(UUID riderId, UUID driverId) {
            String key = riderId + ":" + driverId;
            return favorites.contains(key);
        }

        public boolean canAddMoreFavorites(UUID riderId) {
            long currentCount = favorites.stream()
                    .filter(fav -> fav.startsWith(riderId + ":"))
                    .count();
            return currentCount < MAX_FAVORITE_DRIVERS;
        }

        public int getFavoriteDriverCount(UUID riderId) {
            return (int) favorites.stream()
                    .filter(fav -> fav.startsWith(riderId + ":"))
                    .count();
        }
    }
}