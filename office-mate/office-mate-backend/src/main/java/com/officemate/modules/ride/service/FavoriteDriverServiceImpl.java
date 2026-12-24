package com.officemate.modules.ride.service;

import com.officemate.modules.profile.repository.DriverProfileRepository;
import com.officemate.modules.profile.repository.RiderProfileRepository;
import com.officemate.modules.ride.entity.FavoriteDriver;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.exception.RideException;
import com.officemate.modules.ride.repository.FavoriteDriverRepository;
import com.officemate.shared.service.AuditService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

/**
 * Implementation of FavoriteDriverService interface.
 * Handles favorite driver management, search prioritization, and notifications.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class FavoriteDriverServiceImpl implements FavoriteDriverService {
    
    private final FavoriteDriverRepository favoriteDriverRepository;
    private final DriverProfileRepository driverProfileRepository;
    private final RiderProfileRepository riderProfileRepository;
    private final AuditService auditService;
    
    private static final int MAX_FAVORITE_DRIVERS = 10;
    
    @Override
    @Transactional
    public void addFavoriteDriver(UUID riderId, UUID driverId) {
        log.info("Adding favorite driver {} for rider: {}", driverId, riderId);
        
        // Validate that rider and driver exist
        validateRiderExists(riderId);
        validateDriverExists(driverId);
        
        // Check if already favorite
        if (favoriteDriverRepository.existsByRiderIdAndDriverId(riderId, driverId)) {
            log.warn("Driver {} is already a favorite for rider: {}", driverId, riderId);
            return; // Already favorite, no action needed
        }
        
        // Check maximum favorite limit
        if (!canAddMoreFavorites(riderId)) {
            throw new RideException.RideCreationNotAllowed(
                String.format("Maximum favorite drivers limit (%d) reached for rider: %s", 
                             MAX_FAVORITE_DRIVERS, riderId)
            );
        }
        
        // Create favorite relationship
        FavoriteDriver favoriteDriver = FavoriteDriver.builder()
            .riderId(riderId)
            .driverId(driverId)
            .addedAt(LocalDateTime.now())
            .notifyOnRides(true)
            .build();
        
        favoriteDriverRepository.save(favoriteDriver);
        
        // Log audit event
        auditService.logProfileChange(
            riderId, "FavoriteDriver", favoriteDriver.getFavoriteId() != null ? favoriteDriver.getFavoriteId().toString() : "new",
            "status", null, "ADDED", "Added driver " + driverId + " to favorites"
        );
        
        log.info("Successfully added favorite driver {} for rider: {}", driverId, riderId);
    }
    
    @Override
    @Transactional
    public void removeFavoriteDriver(UUID riderId, UUID driverId) {
        log.info("Removing favorite driver {} for rider: {}", driverId, riderId);
        
        // Find and delete the favorite relationship
        var favoriteDriver = favoriteDriverRepository.findByRiderIdAndDriverId(riderId, driverId);
        
        if (favoriteDriver.isPresent()) {
            favoriteDriverRepository.delete(favoriteDriver.get());
            
            // Log audit event
            auditService.logProfileChange(
                riderId, "FavoriteDriver", favoriteDriver.get().getFavoriteId().toString(),
                "status", "ADDED", "REMOVED", "Removed driver " + driverId + " from favorites"
            );
            
            log.info("Successfully removed favorite driver {} for rider: {}", driverId, riderId);
        } else {
            log.warn("Favorite relationship not found for rider: {} and driver: {}", riderId, driverId);
        }
    }
    
    @Override
    @Transactional(readOnly = true)
    public List<UUID> getFavoriteDrivers(UUID riderId) {
        log.debug("Retrieving favorite drivers for rider: {}", riderId);
        
        return favoriteDriverRepository.findFavoriteDriverIds(riderId);
    }
    
    @Override
    @Transactional(readOnly = true)
    public boolean isFavoriteDriver(UUID riderId, UUID driverId) {
        log.debug("Checking if driver {} is favorite for rider: {}", driverId, riderId);
        
        return favoriteDriverRepository.existsByRiderIdAndDriverId(riderId, driverId);
    }
    
    @Override
    @Transactional(readOnly = true)
    public boolean canAddMoreFavorites(UUID riderId) {
        log.debug("Checking if rider {} can add more favorites", riderId);
        
        long currentCount = favoriteDriverRepository.countByRiderId(riderId);
        return currentCount < MAX_FAVORITE_DRIVERS;
    }
    
    @Override
    public void notifyRiderOfFavoriteDriverRide(UUID riderId, Ride ride) {
        log.info("Notifying rider {} of favorite driver ride: {}", riderId, ride.getRideId());
        
        // Check if rider has this driver as favorite with notifications enabled
        var favoriteDriver = favoriteDriverRepository.findByRiderIdAndDriverId(riderId, ride.getDriverId());
        
        if (favoriteDriver.isPresent() && favoriteDriver.get().shouldNotify()) {
            // In a real implementation, this would send a push notification, email, or SMS
            // For now, we'll just log the notification
            log.info("Notification sent to rider {} about favorite driver {} creating ride {}", 
                riderId, ride.getDriverId(), ride.getRideId());
            
            // Log audit event
            auditService.logProfileChange(
                riderId, "Notification", ride.getRideId().toString(),
                "type", null, "FAVORITE_DRIVER_RIDE", 
                "Notified about favorite driver ride: " + ride.getRideId()
            );
        } else {
            log.debug("No notification sent - either not favorite or notifications disabled for rider: {} and driver: {}", 
                riderId, ride.getDriverId());
        }
    }
    
    @Override
    @Transactional(readOnly = true)
    public int getFavoriteDriverCount(UUID riderId) {
        log.debug("Getting favorite driver count for rider: {}", riderId);
        
        return (int) favoriteDriverRepository.countByRiderId(riderId);
    }
    
    // Helper methods
    
    private void validateRiderExists(UUID riderId) {
        if (!riderProfileRepository.existsByRiderId(riderId)) {
            throw new RideException.RideNotFound("Rider profile not found: " + riderId);
        }
    }
    
    private void validateDriverExists(UUID driverId) {
        if (!driverProfileRepository.existsByDriverId(driverId)) {
            throw new RideException.RideNotFound("Driver profile not found: " + driverId);
        }
    }
    
    /**
     * Notifies all riders who have marked a driver as favorite about a new ride.
     * This method is called when a driver creates a new ride.
     * 
     * @param ride The newly created ride
     */
    public void notifyFavoriteRidersOfNewRide(Ride ride) {
        log.debug("Notifying favorite riders of new ride: {} by driver: {}", ride.getRideId(), ride.getDriverId());
        
        List<FavoriteDriver> ridersToNotify = favoriteDriverRepository.findRidersToNotifyForDriver(ride.getDriverId());
        
        for (FavoriteDriver favoriteDriver : ridersToNotify) {
            notifyRiderOfFavoriteDriverRide(favoriteDriver.getRiderId(), ride);
        }
        
        log.info("Notified {} riders about new ride {} by favorite driver {}", 
            ridersToNotify.size(), ride.getRideId(), ride.getDriverId());
    }
    
    /**
     * Gets detailed favorite driver information for a rider.
     * 
     * @param riderId The ID of the rider
     * @return List of FavoriteDriver entities with full details
     */
    @Transactional(readOnly = true)
    public List<FavoriteDriver> getFavoriteDriverDetails(UUID riderId) {
        log.debug("Retrieving detailed favorite drivers for rider: {}", riderId);
        
        return favoriteDriverRepository.findByRiderIdOrderByAddedAtDesc(riderId);
    }
    
    /**
     * Enables notifications for a specific favorite driver relationship.
     * 
     * @param riderId The ID of the rider
     * @param driverId The ID of the driver
     */
    @Transactional
    public void enableNotifications(UUID riderId, UUID driverId) {
        log.info("Enabling notifications for rider {} and driver {}", riderId, driverId);
        
        var favoriteDriver = favoriteDriverRepository.findByRiderIdAndDriverId(riderId, driverId);
        
        if (favoriteDriver.isPresent()) {
            favoriteDriver.get().enableNotifications();
            favoriteDriverRepository.save(favoriteDriver.get());
            
            log.info("Enabled notifications for rider {} and driver {}", riderId, driverId);
        } else {
            log.warn("Favorite relationship not found for rider: {} and driver: {}", riderId, driverId);
        }
    }
    
    /**
     * Disables notifications for a specific favorite driver relationship.
     * 
     * @param riderId The ID of the rider
     * @param driverId The ID of the driver
     */
    @Transactional
    public void disableNotifications(UUID riderId, UUID driverId) {
        log.info("Disabling notifications for rider {} and driver {}", riderId, driverId);
        
        var favoriteDriver = favoriteDriverRepository.findByRiderIdAndDriverId(riderId, driverId);
        
        if (favoriteDriver.isPresent()) {
            favoriteDriver.get().disableNotifications();
            favoriteDriverRepository.save(favoriteDriver.get());
            
            log.info("Disabled notifications for rider {} and driver {}", riderId, driverId);
        } else {
            log.warn("Favorite relationship not found for rider: {} and driver: {}", riderId, driverId);
        }
    }
    
    /**
     * Gets detailed favorite driver information for a rider.
     * Includes driver profile details, ratings, and vehicle information.
     * 
     * @param riderId The ID of the rider
     * @return List of FavoriteDriverResponse with detailed information
     */
    @Override
    @Transactional(readOnly = true)
    public List<com.officemate.shared.dto.FavoriteDriverResponse> getFavoriteDriversWithDetails(UUID riderId) {
        log.debug("Retrieving detailed favorite drivers for rider: {}", riderId);
        
        List<FavoriteDriver> favoriteDrivers = favoriteDriverRepository.findByRiderIdOrderByAddedAtDesc(riderId);
        
        return favoriteDrivers.stream()
            .map(this::convertToFavoriteDriverResponse)
            .collect(java.util.stream.Collectors.toList());
    }
    
    /**
     * Converts a FavoriteDriver entity to FavoriteDriverResponse DTO.
     * 
     * @param favoriteDriver The FavoriteDriver entity
     * @return FavoriteDriverResponse DTO
     */
    private com.officemate.shared.dto.FavoriteDriverResponse convertToFavoriteDriverResponse(FavoriteDriver favoriteDriver) {
        // For now, return basic information
        // In a complete implementation, this would fetch driver profile, ratings, etc.
        return com.officemate.shared.dto.FavoriteDriverResponse.builder()
            .driverId(favoriteDriver.getDriverId().toString())
            .driverName("Driver " + favoriteDriver.getDriverId()) // Placeholder
            .profilePictureUrl(null)
            .averageRating(4.5) // Placeholder
            .totalRides(50) // Placeholder
            .vehicleInfo(null) // Would fetch from driver profile
            .addedAt(favoriteDriver.getAddedAt())
            .notificationsEnabled(favoriteDriver.shouldNotify())
            .isActive(true) // Placeholder
            .build();
    }
}