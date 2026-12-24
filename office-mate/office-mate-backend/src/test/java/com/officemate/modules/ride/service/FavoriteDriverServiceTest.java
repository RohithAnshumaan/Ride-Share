package com.officemate.modules.ride.service;

import com.officemate.modules.profile.repository.DriverProfileRepository;
import com.officemate.modules.profile.repository.RiderProfileRepository;
import com.officemate.modules.ride.entity.FavoriteDriver;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.exception.RideException;
import com.officemate.modules.ride.repository.FavoriteDriverRepository;
import com.officemate.shared.service.AuditService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

/**
 * Unit tests for FavoriteDriverService implementation.
 * Tests favorite driver management functionality.
 */
@ExtendWith(MockitoExtension.class)
class FavoriteDriverServiceTest {

    @Mock
    private FavoriteDriverRepository favoriteDriverRepository;

    @Mock
    private DriverProfileRepository driverProfileRepository;

    @Mock
    private RiderProfileRepository riderProfileRepository;

    @Mock
    private AuditService auditService;

    @InjectMocks
    private FavoriteDriverServiceImpl favoriteDriverService;

    private UUID testRiderId;
    private UUID testDriverId;
    private FavoriteDriver testFavoriteDriver;

    @BeforeEach
    void setUp() {
        testRiderId = UUID.randomUUID();
        testDriverId = UUID.randomUUID();
        
        testFavoriteDriver = new FavoriteDriver();
        testFavoriteDriver.setFavoriteId(UUID.randomUUID());
        testFavoriteDriver.setRiderId(testRiderId);
        testFavoriteDriver.setDriverId(testDriverId);
        testFavoriteDriver.setAddedAt(LocalDateTime.now());
        testFavoriteDriver.setNotifyOnRides(true);
    }

    @Test
    void addFavoriteDriver_Success() {
        // Arrange
        when(riderProfileRepository.existsByRiderId(testRiderId)).thenReturn(true);
        when(driverProfileRepository.existsByDriverId(testDriverId)).thenReturn(true);
        when(favoriteDriverRepository.existsByRiderIdAndDriverId(testRiderId, testDriverId)).thenReturn(false);
        when(favoriteDriverRepository.countByRiderId(testRiderId)).thenReturn(5L);
        
        // Mock the save to return the entity with ID set
        FavoriteDriver savedFavoriteDriver = new FavoriteDriver();
        savedFavoriteDriver.setFavoriteId(UUID.randomUUID());
        savedFavoriteDriver.setRiderId(testRiderId);
        savedFavoriteDriver.setDriverId(testDriverId);
        savedFavoriteDriver.setAddedAt(LocalDateTime.now());
        savedFavoriteDriver.setNotifyOnRides(true);
        
        when(favoriteDriverRepository.save(any(FavoriteDriver.class))).thenReturn(savedFavoriteDriver);

        // Act
        favoriteDriverService.addFavoriteDriver(testRiderId, testDriverId);

        // Assert
        verify(favoriteDriverRepository).save(any(FavoriteDriver.class));
        verify(auditService).logProfileChange(
            eq(testRiderId), eq("FavoriteDriver"), any(String.class),
            eq("status"), eq(null), eq("ADDED"), any(String.class)
        );
    }

    @Test
    void addFavoriteDriver_AlreadyFavorite_NoAction() {
        // Arrange
        when(riderProfileRepository.existsByRiderId(testRiderId)).thenReturn(true);
        when(driverProfileRepository.existsByDriverId(testDriverId)).thenReturn(true);
        when(favoriteDriverRepository.existsByRiderIdAndDriverId(testRiderId, testDriverId)).thenReturn(true);

        // Act
        favoriteDriverService.addFavoriteDriver(testRiderId, testDriverId);

        // Assert
        verify(favoriteDriverRepository, never()).save(any(FavoriteDriver.class));
        verify(auditService, never()).logProfileChange(any(), any(), any(), any(), any(), any(), any());
    }

    @Test
    void addFavoriteDriver_MaxLimitReached_ThrowsException() {
        // Arrange
        when(riderProfileRepository.existsByRiderId(testRiderId)).thenReturn(true);
        when(driverProfileRepository.existsByDriverId(testDriverId)).thenReturn(true);
        when(favoriteDriverRepository.existsByRiderIdAndDriverId(testRiderId, testDriverId)).thenReturn(false);
        when(favoriteDriverRepository.countByRiderId(testRiderId)).thenReturn(10L); // Max limit

        // Act & Assert
        assertThrows(RideException.RideCreationNotAllowed.class, () -> {
            favoriteDriverService.addFavoriteDriver(testRiderId, testDriverId);
        });

        verify(favoriteDriverRepository, never()).save(any(FavoriteDriver.class));
    }

    @Test
    void addFavoriteDriver_RiderNotFound_ThrowsException() {
        // Arrange
        when(riderProfileRepository.existsByRiderId(testRiderId)).thenReturn(false);

        // Act & Assert
        assertThrows(RideException.RideNotFound.class, () -> {
            favoriteDriverService.addFavoriteDriver(testRiderId, testDriverId);
        });
    }

    @Test
    void addFavoriteDriver_DriverNotFound_ThrowsException() {
        // Arrange
        when(riderProfileRepository.existsByRiderId(testRiderId)).thenReturn(true);
        when(driverProfileRepository.existsByDriverId(testDriverId)).thenReturn(false);

        // Act & Assert
        assertThrows(RideException.RideNotFound.class, () -> {
            favoriteDriverService.addFavoriteDriver(testRiderId, testDriverId);
        });
    }

    @Test
    void removeFavoriteDriver_Success() {
        // Arrange
        when(favoriteDriverRepository.findByRiderIdAndDriverId(testRiderId, testDriverId))
            .thenReturn(Optional.of(testFavoriteDriver));

        // Act
        favoriteDriverService.removeFavoriteDriver(testRiderId, testDriverId);

        // Assert
        verify(favoriteDriverRepository).delete(testFavoriteDriver);
        verify(auditService).logProfileChange(
            eq(testRiderId), eq("FavoriteDriver"), any(String.class),
            eq("status"), eq("ADDED"), eq("REMOVED"), any(String.class)
        );
    }

    @Test
    void removeFavoriteDriver_NotFound_NoAction() {
        // Arrange
        when(favoriteDriverRepository.findByRiderIdAndDriverId(testRiderId, testDriverId))
            .thenReturn(Optional.empty());

        // Act
        favoriteDriverService.removeFavoriteDriver(testRiderId, testDriverId);

        // Assert
        verify(favoriteDriverRepository, never()).delete(any(FavoriteDriver.class));
        verify(auditService, never()).logProfileChange(any(), any(), any(), any(), any(), any(), any());
    }

    @Test
    void getFavoriteDrivers_Success() {
        // Arrange
        List<UUID> expectedDriverIds = Arrays.asList(testDriverId, UUID.randomUUID());
        when(favoriteDriverRepository.findFavoriteDriverIds(testRiderId)).thenReturn(expectedDriverIds);

        // Act
        List<UUID> result = favoriteDriverService.getFavoriteDrivers(testRiderId);

        // Assert
        assertEquals(expectedDriverIds, result);
        verify(favoriteDriverRepository).findFavoriteDriverIds(testRiderId);
    }

    @Test
    void isFavoriteDriver_True() {
        // Arrange
        when(favoriteDriverRepository.existsByRiderIdAndDriverId(testRiderId, testDriverId)).thenReturn(true);

        // Act
        boolean result = favoriteDriverService.isFavoriteDriver(testRiderId, testDriverId);

        // Assert
        assertTrue(result);
    }

    @Test
    void isFavoriteDriver_False() {
        // Arrange
        when(favoriteDriverRepository.existsByRiderIdAndDriverId(testRiderId, testDriverId)).thenReturn(false);

        // Act
        boolean result = favoriteDriverService.isFavoriteDriver(testRiderId, testDriverId);

        // Assert
        assertFalse(result);
    }

    @Test
    void canAddMoreFavorites_True() {
        // Arrange
        when(favoriteDriverRepository.countByRiderId(testRiderId)).thenReturn(5L);

        // Act
        boolean result = favoriteDriverService.canAddMoreFavorites(testRiderId);

        // Assert
        assertTrue(result);
    }

    @Test
    void canAddMoreFavorites_False() {
        // Arrange
        when(favoriteDriverRepository.countByRiderId(testRiderId)).thenReturn(10L);

        // Act
        boolean result = favoriteDriverService.canAddMoreFavorites(testRiderId);

        // Assert
        assertFalse(result);
    }

    @Test
    void getFavoriteDriverCount_Success() {
        // Arrange
        when(favoriteDriverRepository.countByRiderId(testRiderId)).thenReturn(7L);

        // Act
        int result = favoriteDriverService.getFavoriteDriverCount(testRiderId);

        // Assert
        assertEquals(7, result);
    }

    @Test
    void notifyRiderOfFavoriteDriverRide_WithNotificationsEnabled() {
        // Arrange
        Ride testRide = new Ride();
        testRide.setRideId(UUID.randomUUID());
        testRide.setDriverId(testDriverId);
        
        when(favoriteDriverRepository.findByRiderIdAndDriverId(testRiderId, testDriverId))
            .thenReturn(Optional.of(testFavoriteDriver));

        // Act
        favoriteDriverService.notifyRiderOfFavoriteDriverRide(testRiderId, testRide);

        // Assert
        verify(auditService).logProfileChange(
            eq(testRiderId), eq("Notification"), any(String.class),
            eq("type"), eq(null), eq("FAVORITE_DRIVER_RIDE"), any(String.class)
        );
    }

    @Test
    void notifyRiderOfFavoriteDriverRide_WithNotificationsDisabled() {
        // Arrange
        testFavoriteDriver.setNotifyOnRides(false);
        Ride testRide = new Ride();
        testRide.setRideId(UUID.randomUUID());
        testRide.setDriverId(testDriverId);
        
        when(favoriteDriverRepository.findByRiderIdAndDriverId(testRiderId, testDriverId))
            .thenReturn(Optional.of(testFavoriteDriver));

        // Act
        favoriteDriverService.notifyRiderOfFavoriteDriverRide(testRiderId, testRide);

        // Assert
        verify(auditService, never()).logProfileChange(any(), any(), any(), any(), any(), any(), any());
    }

    @Test
    void notifyRiderOfFavoriteDriverRide_NotFavorite() {
        // Arrange
        Ride testRide = new Ride();
        testRide.setRideId(UUID.randomUUID());
        testRide.setDriverId(testDriverId);
        
        when(favoriteDriverRepository.findByRiderIdAndDriverId(testRiderId, testDriverId))
            .thenReturn(Optional.empty());

        // Act
        favoriteDriverService.notifyRiderOfFavoriteDriverRide(testRiderId, testRide);

        // Assert
        verify(auditService, never()).logProfileChange(any(), any(), any(), any(), any(), any(), any());
    }
}