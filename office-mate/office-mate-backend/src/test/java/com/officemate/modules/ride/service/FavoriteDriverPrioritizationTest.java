package com.officemate.modules.ride.service;

import com.officemate.modules.auth.entity.UserAccount;
import com.officemate.modules.auth.repository.UserAccountRepository;
import com.officemate.modules.profile.entity.DriverProfile;
import com.officemate.modules.profile.entity.RiderProfile;
import com.officemate.modules.profile.entity.UserProfile;
import com.officemate.modules.profile.repository.DriverProfileRepository;
import com.officemate.modules.profile.repository.RiderProfileRepository;
import com.officemate.modules.profile.repository.UserProfileRepository;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.modules.ride.repository.FavoriteDriverRepository;
import com.officemate.modules.ride.repository.RideRepository;
import com.officemate.shared.dto.RideSearchRequest;
import com.officemate.shared.enums.AccountStatus;
import com.officemate.shared.enums.VehicleType;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Integration test for favorite driver prioritization functionality.
 * Tests that favorite drivers are properly prioritized in search results.
 */
@SpringBootTest
@ActiveProfiles("test")
@Transactional
public class FavoriteDriverPrioritizationTest {

    @Autowired
    private RouteMatchingService routeMatchingService;

    @Autowired
    private FavoriteDriverService favoriteDriverService;

    @Autowired
    private RideRepository rideRepository;

    @Autowired
    private FavoriteDriverRepository favoriteDriverRepository;

    @Autowired
    private UserAccountRepository userAccountRepository;

    @Autowired
    private UserProfileRepository userProfileRepository;

    @Autowired
    private RiderProfileRepository riderProfileRepository;

    @Autowired
    private DriverProfileRepository driverProfileRepository;

    private UUID testRiderId;
    private UUID favoriteDriverId;
    private UUID regularDriverId;
    private Ride favoriteDriverRide;
    private Ride regularDriverRide;

    @BeforeEach
    void setUp() {
        // Create test data IDs (initial)
        UUID initialRiderId = UUID.randomUUID();
        UUID initialFavoriteDriverId = UUID.randomUUID();
        UUID initialRegularDriverId = UUID.randomUUID();

        // Persist Rider and update ID
        testRiderId = createAndSaveRider(initialRiderId);

        // Persist Drivers and update IDs
        favoriteDriverId = createAndSaveUser(initialFavoriteDriverId, "Favorite", "Driver");
        regularDriverId = createAndSaveUser(initialRegularDriverId, "Regular", "Driver");

        // Create rides from both drivers at the same location and time
        LocalDateTime departureTime = LocalDateTime.now().plusHours(2);

        favoriteDriverRide = createTestRide(favoriteDriverId, departureTime, "Favorite Driver Ride");
        regularDriverRide = createTestRide(regularDriverId, departureTime.plusMinutes(5), "Regular Driver Ride");

        // Save rides
        rideRepository.saveAndFlush(favoriteDriverRide);
        rideRepository.saveAndFlush(regularDriverRide);

        // Add favorite driver relationship
        favoriteDriverService.addFavoriteDriver(testRiderId, favoriteDriverId);
    }

    private UUID createAndSaveRider(UUID userId) {
        UserAccount account = UserAccount.builder()
                .userId(userId)
                .phoneNumber("+1555" + userId.toString().substring(0, 8)) // Use substring to ensure length
                .phoneVerified(true)
                .emailVerified(true)
                .accountStatus(AccountStatus.ACTIVE)
                .build();
        // Capture the saved account
        account = userAccountRepository.saveAndFlush(account);
        
        // Update userId with the potentially generated one
        UUID savedUserId = account.getUserId();

        UserProfile profile = UserProfile.builder()
                .userAccount(account)
                .firstName("Test")
                .lastName("Rider")
                .build();
        profile = userProfileRepository.saveAndFlush(profile);

        RiderProfile riderProfile = RiderProfile.builder()
                .userProfile(profile)
                .build();
        riderProfileRepository.saveAndFlush(riderProfile);
        
        return savedUserId;
    }

    private UUID createAndSaveUser(UUID userId, String firstName, String lastName) {
         UserAccount account = UserAccount.builder()
                .userId(userId)
                .phoneNumber("+1555" + userId.toString().substring(0, 8))
                .phoneVerified(true)
                .emailVerified(true)
                .accountStatus(AccountStatus.ACTIVE)
                .build();
        account = userAccountRepository.saveAndFlush(account);
        
        UUID savedUserId = account.getUserId();

        UserProfile profile = UserProfile.builder()
                .userAccount(account)
                .firstName(firstName)
                .lastName(lastName)
                .build();
        profile = userProfileRepository.saveAndFlush(profile);

        // Create DriverProfile
        DriverProfile driverProfile = DriverProfile.builder()
                .userProfile(profile)
                .licenseNumber("DL" + savedUserId.toString().substring(0, 8))
                .licenseExpiry(LocalDate.now().plusYears(1))
                .licenseVerified(true)
                .vehicleType(VehicleType.CAR)
                .maxDetourDistance(5)
                .build();
        driverProfileRepository.saveAndFlush(driverProfile);
        
        return savedUserId;
    }

    @Test
    void testFavoriteDriverPrioritization() {
        // Arrange
        RideSearchRequest searchRequest = RideSearchRequest.builder()
            .startLatitude(new BigDecimal("37.7749"))
            .startLongitude(new BigDecimal("-122.4194"))
            .endLatitude(new BigDecimal("37.7849"))
            .endLongitude(new BigDecimal("-122.4094"))
            .departureTime(LocalDateTime.now().plusHours(2))
            .build();

        // Act
        List<Ride> searchResults = routeMatchingService.searchRidesWithFavoritePrioritization(
            searchRequest, testRiderId);

        // Assert
        assertNotNull(searchResults);
        assertFalse(searchResults.isEmpty());

        // Find our test rides in the results
        Ride firstRide = null;
        Ride secondRide = null;

        for (Ride ride : searchResults) {
            if (ride.getDriverId().equals(favoriteDriverId)) {
                firstRide = ride;
            } else if (ride.getDriverId().equals(regularDriverId)) {
                secondRide = ride;
            }
        }

        // Verify both rides are in results
        assertNotNull(firstRide, "Favorite driver ride should be in results");
        assertNotNull(secondRide, "Regular driver ride should be in results");

        // Verify favorite driver is prioritized (appears first)
        int favoriteIndex = searchResults.indexOf(firstRide);
        int regularIndex = searchResults.indexOf(secondRide);

        assertTrue(favoriteIndex < regularIndex,
            "Favorite driver ride should appear before regular driver ride in search results");
    }

    @Test
    void testFavoriteDriverIdentification() {
        // Test that we can correctly identify favorite drivers
        assertTrue(routeMatchingService.isFavoriteDriver(testRiderId, favoriteDriverId));
        assertFalse(routeMatchingService.isFavoriteDriver(testRiderId, regularDriverId));

        // Test getting favorite driver IDs
        List<UUID> favoriteDriverIds = routeMatchingService.getFavoriteDriverIds(testRiderId);
        assertTrue(favoriteDriverIds.contains(favoriteDriverId));
        assertFalse(favoriteDriverIds.contains(regularDriverId));
    }

    @Test
    void testSearchWithoutFavorites() {
        // Test search for a rider with no favorite drivers
        UUID newRiderId = UUID.randomUUID();
        // Need to create this rider too
        newRiderId = createAndSaveRider(newRiderId);

        RideSearchRequest searchRequest = RideSearchRequest.builder()
            .startLatitude(new BigDecimal("37.7749"))
            .startLongitude(new BigDecimal("-122.4194"))
            .endLatitude(new BigDecimal("37.7849"))
            .endLongitude(new BigDecimal("-122.4094"))
            .departureTime(LocalDateTime.now().plusHours(2))
            .build();

        List<Ride> searchResults = routeMatchingService.searchRidesWithFavoritePrioritization(
            searchRequest, newRiderId);
        
        // Should still return results, just without favorite prioritization
        assertNotNull(searchResults);
        // Results should be ordered by time proximity since no favorites exist
    }

    private Ride createTestRide(UUID driverId, LocalDateTime departureTime, String notes) {
        return Ride.builder()
            .rideId(UUID.randomUUID())
            .driverId(driverId)
            .startLatitude(new BigDecimal("37.7749"))
            .startLongitude(new BigDecimal("-122.4194"))
            .startAddress("San Francisco, CA")
            .endLatitude(new BigDecimal("37.7849"))
            .endLongitude(new BigDecimal("-122.4094"))
            .endAddress("San Francisco, CA")
            .departureTime(departureTime)
            .availableSeats(3)
            .totalSeats(4)
            .maxDetourKm(new BigDecimal("0.5"))
            .status(RideStatus.SCHEDULED)
            .baseFare(new BigDecimal("15.00"))
            .estimatedDistanceKm(new BigDecimal("5.0"))
            .estimatedDurationMinutes(20)
            .notes(notes)
            .build();
    }
}
