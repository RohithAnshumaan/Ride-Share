package com.officemate.modules.ride.controller;

import com.officemate.modules.ride.service.FavoriteDriverService;
import com.officemate.shared.dto.FavoriteDriverResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

/**
 * Unit tests for FavoriteDriverController.
 * Tests favorite driver management endpoints.
 */
@ExtendWith(MockitoExtension.class)
class FavoriteDriverControllerTest {

    @Mock
    private FavoriteDriverService favoriteDriverService;

    @Mock
    private Authentication authentication;

    @InjectMocks
    private FavoriteDriverController favoriteDriverController;

    private UUID riderId;
    private UUID driverId;

    @BeforeEach
    void setUp() {
        riderId = UUID.randomUUID();
        driverId = UUID.randomUUID();
        
        when(authentication.getName()).thenReturn(riderId.toString());
    }

    @Test
    void addFavoriteDriver_Success() {
        // Given
        doNothing().when(favoriteDriverService).addFavoriteDriver(riderId, driverId);

        // When
        ResponseEntity<Void> response = favoriteDriverController.addFavoriteDriver(driverId, authentication);

        // Then
        assertEquals(HttpStatus.CREATED, response.getStatusCode());
        verify(favoriteDriverService).addFavoriteDriver(riderId, driverId);
    }

    @Test
    void removeFavoriteDriver_Success() {
        // Given
        doNothing().when(favoriteDriverService).removeFavoriteDriver(riderId, driverId);

        // When
        ResponseEntity<Void> response = favoriteDriverController.removeFavoriteDriver(driverId, authentication);

        // Then
        assertEquals(HttpStatus.NO_CONTENT, response.getStatusCode());
        verify(favoriteDriverService).removeFavoriteDriver(riderId, driverId);
    }

    @Test
    void getFavoriteDrivers_Success() {
        // Given
        List<FavoriteDriverResponse> favoriteDrivers = Arrays.asList(
            FavoriteDriverResponse.builder()
                .driverId(driverId.toString())
                .driverName("John Doe")
                .averageRating(4.5)
                .totalRides(100)
                .addedAt(LocalDateTime.now())
                .notificationsEnabled(true)
                .isActive(true)
                .build()
        );
        
        when(favoriteDriverService.getFavoriteDriversWithDetails(riderId)).thenReturn(favoriteDrivers);

        // When
        ResponseEntity<List<FavoriteDriverResponse>> response = favoriteDriverController.getFavoriteDrivers(authentication);

        // Then
        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(1, response.getBody().size());
        assertEquals(driverId.toString(), response.getBody().get(0).getDriverId());
        verify(favoriteDriverService).getFavoriteDriversWithDetails(riderId);
    }

    @Test
    void isFavoriteDriver_ReturnsTrue() {
        // Given
        when(favoriteDriverService.isFavoriteDriver(riderId, driverId)).thenReturn(true);

        // When
        ResponseEntity<Boolean> response = favoriteDriverController.isFavoriteDriver(driverId, authentication);

        // Then
        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertTrue(response.getBody());
        verify(favoriteDriverService).isFavoriteDriver(riderId, driverId);
    }

    @Test
    void isFavoriteDriver_ReturnsFalse() {
        // Given
        when(favoriteDriverService.isFavoriteDriver(riderId, driverId)).thenReturn(false);

        // When
        ResponseEntity<Boolean> response = favoriteDriverController.isFavoriteDriver(driverId, authentication);

        // Then
        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertFalse(response.getBody());
        verify(favoriteDriverService).isFavoriteDriver(riderId, driverId);
    }

    @Test
    void getFavoriteDriverCount_Success() {
        // Given
        int expectedCount = 5;
        when(favoriteDriverService.getFavoriteDriverCount(riderId)).thenReturn(expectedCount);

        // When
        ResponseEntity<Integer> response = favoriteDriverController.getFavoriteDriverCount(authentication);

        // Then
        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals(expectedCount, response.getBody());
        verify(favoriteDriverService).getFavoriteDriverCount(riderId);
    }

    @Test
    void enableNotifications_Success() {
        // Given
        doNothing().when(favoriteDriverService).enableNotifications(riderId, driverId);

        // When
        ResponseEntity<Void> response = favoriteDriverController.enableNotifications(driverId, authentication);

        // Then
        assertEquals(HttpStatus.OK, response.getStatusCode());
        verify(favoriteDriverService).enableNotifications(riderId, driverId);
    }

    @Test
    void disableNotifications_Success() {
        // Given
        doNothing().when(favoriteDriverService).disableNotifications(riderId, driverId);

        // When
        ResponseEntity<Void> response = favoriteDriverController.disableNotifications(driverId, authentication);

        // Then
        assertEquals(HttpStatus.OK, response.getStatusCode());
        verify(favoriteDriverService).disableNotifications(riderId, driverId);
    }
}