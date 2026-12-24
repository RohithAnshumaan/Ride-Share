package com.officemate.modules.ride.controller;

import com.officemate.modules.ride.service.FavoriteDriverService;
import com.officemate.shared.dto.FavoriteDriverResponse;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

/**
 * REST Controller for favorite driver management operations.
 * Handles adding, removing, and retrieving favorite drivers for riders.
 */
@RestController
@RequestMapping("/api/rides/favorites")
@RequiredArgsConstructor
public class FavoriteDriverController {
    
    private static final Logger log = LoggerFactory.getLogger(FavoriteDriverController.class);
    
    private final FavoriteDriverService favoriteDriverService;
    
    /**
     * Add a driver to rider's favorites list
     */
    @PostMapping("/{driverId}")
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<Void> addFavoriteDriver(
            @PathVariable UUID driverId,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Adding favorite driver {} for rider: {}", driverId, riderId);
        
        favoriteDriverService.addFavoriteDriver(riderId, driverId);
        
        log.info("Successfully added favorite driver {} for rider: {}", driverId, riderId);
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }
    
    /**
     * Remove a driver from rider's favorites list
     */
    @DeleteMapping("/{driverId}")
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<Void> removeFavoriteDriver(
            @PathVariable UUID driverId,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Removing favorite driver {} for rider: {}", driverId, riderId);
        
        favoriteDriverService.removeFavoriteDriver(riderId, driverId);
        
        log.info("Successfully removed favorite driver {} for rider: {}", driverId, riderId);
        return ResponseEntity.noContent().build();
    }
    
    /**
     * Get all favorite drivers for the authenticated rider
     */
    @GetMapping
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<List<FavoriteDriverResponse>> getFavoriteDrivers(
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.debug("Getting favorite drivers for rider: {}", riderId);
        
        List<FavoriteDriverResponse> favoriteDrivers = favoriteDriverService.getFavoriteDriversWithDetails(riderId);
        
        log.info("Retrieved {} favorite drivers for rider: {}", favoriteDrivers.size(), riderId);
        return ResponseEntity.ok(favoriteDrivers);
    }
    
    /**
     * Check if a specific driver is marked as favorite
     */
    @GetMapping("/{driverId}/status")
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<Boolean> isFavoriteDriver(
            @PathVariable UUID driverId,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.debug("Checking if driver {} is favorite for rider: {}", driverId, riderId);
        
        boolean isFavorite = favoriteDriverService.isFavoriteDriver(riderId, driverId);
        
        return ResponseEntity.ok(isFavorite);
    }
    
    /**
     * Get favorite driver count for the authenticated rider
     */
    @GetMapping("/count")
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<Integer> getFavoriteDriverCount(
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.debug("Getting favorite driver count for rider: {}", riderId);
        
        int count = favoriteDriverService.getFavoriteDriverCount(riderId);
        
        return ResponseEntity.ok(count);
    }
    
    /**
     * Enable notifications for a specific favorite driver
     */
    @PutMapping("/{driverId}/notifications/enable")
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<Void> enableNotifications(
            @PathVariable UUID driverId,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Enabling notifications for rider {} and driver {}", riderId, driverId);
        
        favoriteDriverService.enableNotifications(riderId, driverId);
        
        return ResponseEntity.ok().build();
    }
    
    /**
     * Disable notifications for a specific favorite driver
     */
    @PutMapping("/{driverId}/notifications/disable")
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<Void> disableNotifications(
            @PathVariable UUID driverId,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Disabling notifications for rider {} and driver {}", riderId, driverId);
        
        favoriteDriverService.disableNotifications(riderId, driverId);
        
        return ResponseEntity.ok().build();
    }
}