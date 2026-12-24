package com.officemate.modules.ride.service;

import com.officemate.modules.ride.entity.Ride;

import java.util.List;
import java.util.UUID;

/**
 * Service interface for managing favorite driver relationships.
 * Handles favorite driver management, search prioritization, and notifications.
 */
public interface FavoriteDriverService {
    
    // Favorite Management
    
    /**
     * Adds a driver to a rider's favorite list.
     * Enforces maximum favorite limit (10 drivers).
     * 
     * @param riderId The ID of the rider
     * @param driverId The ID of the driver to add as favorite
     * @throws com.officemate.modules.ride.exception.RideException.RideCreationNotAllowed if maximum favorites reached
     */
    void addFavoriteDriver(UUID riderId, UUID driverId);
    
    /**
     * Removes a driver from a rider's favorite list.
     * 
     * @param riderId The ID of the rider
     * @param driverId The ID of the driver to remove from favorites
     */
    void removeFavoriteDriver(UUID riderId, UUID driverId);
    
    /**
     * Retrieves all favorite drivers for a rider.
     * 
     * @param riderId The ID of the rider
     * @return List of favorite driver IDs
     */
    List<UUID> getFavoriteDrivers(UUID riderId);
    
    // Validation
    
    /**
     * Checks if a driver is marked as favorite by a rider.
     * 
     * @param riderId The ID of the rider
     * @param driverId The ID of the driver
     * @return true if driver is favorite, false otherwise
     */
    boolean isFavoriteDriver(UUID riderId, UUID driverId);
    
    /**
     * Checks if a rider can add more favorite drivers.
     * Maximum limit is 10 favorite drivers per rider.
     * 
     * @param riderId The ID of the rider
     * @return true if rider can add more favorites, false if limit reached
     */
    boolean canAddMoreFavorites(UUID riderId);
    
    // Notifications
    
    /**
     * Sends notification to rider when a favorite driver creates a matching ride.
     * 
     * @param riderId The ID of the rider to notify
     * @param ride The ride created by the favorite driver
     */
    void notifyRiderOfFavoriteDriverRide(UUID riderId, Ride ride);
    
    /**
     * Gets the count of favorite drivers for a rider.
     * 
     * @param riderId The ID of the rider
     * @return Number of favorite drivers
     */
    int getFavoriteDriverCount(UUID riderId);
    
    /**
     * Gets detailed favorite driver information for a rider.
     * Includes driver profile details, ratings, and vehicle information.
     * 
     * @param riderId The ID of the rider
     * @return List of FavoriteDriverResponse with detailed information
     */
    List<com.officemate.shared.dto.FavoriteDriverResponse> getFavoriteDriversWithDetails(UUID riderId);
    
    /**
     * Enables notifications for a specific favorite driver relationship.
     * 
     * @param riderId The ID of the rider
     * @param driverId The ID of the driver
     */
    void enableNotifications(UUID riderId, UUID driverId);
    
    /**
     * Disables notifications for a specific favorite driver relationship.
     * 
     * @param riderId The ID of the rider
     * @param driverId The ID of the driver
     */
    void disableNotifications(UUID riderId, UUID driverId);
}