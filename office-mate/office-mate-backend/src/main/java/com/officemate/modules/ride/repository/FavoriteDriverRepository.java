package com.officemate.modules.ride.repository;

import com.officemate.modules.ride.entity.FavoriteDriver;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Repository interface for FavoriteDriver entity operations.
 * Provides data access methods for favorite driver management.
 */
@Repository
public interface FavoriteDriverRepository extends JpaRepository<FavoriteDriver, UUID> {
    
    // Basic queries
    
    /**
     * Find all favorite drivers for a specific rider
     */
    List<FavoriteDriver> findByRiderIdOrderByAddedAtDesc(UUID riderId);
    
    /**
     * Find all riders who have marked a specific driver as favorite
     */
    List<FavoriteDriver> findByDriverIdOrderByAddedAtDesc(UUID driverId);
    
    /**
     * Find a specific favorite relationship
     */
    Optional<FavoriteDriver> findByRiderIdAndDriverId(UUID riderId, UUID driverId);
    
    /**
     * Check if a favorite relationship exists
     */
    boolean existsByRiderIdAndDriverId(UUID riderId, UUID driverId);
    
    /**
     * Count favorite drivers for a rider
     */
    long countByRiderId(UUID riderId);
    
    /**
     * Count riders who have marked a driver as favorite
     */
    long countByDriverId(UUID driverId);
    
    // Notification queries
    
    /**
     * Find riders who have marked a driver as favorite and want notifications
     */
    @Query("SELECT fd FROM FavoriteDriver fd WHERE fd.driverId = :driverId AND fd.notifyOnRides = true")
    List<FavoriteDriver> findRidersToNotifyForDriver(@Param("driverId") UUID driverId);
    
    /**
     * Find favorite drivers for a rider with notifications enabled
     */
    @Query("SELECT fd FROM FavoriteDriver fd WHERE fd.riderId = :riderId AND fd.notifyOnRides = true ORDER BY fd.addedAt DESC")
    List<FavoriteDriver> findNotificationEnabledFavorites(@Param("riderId") UUID riderId);
    
    // Bulk operations
    
    /**
     * Delete all favorite relationships for a rider
     */
    void deleteByRiderId(UUID riderId);
    
    /**
     * Delete all favorite relationships for a driver
     */
    void deleteByDriverId(UUID driverId);
    
    /**
     * Delete a specific favorite relationship
     */
    void deleteByRiderIdAndDriverId(UUID riderId, UUID driverId);
    
    // Analytics queries
    
    /**
     * Find most favorited drivers (top 10)
     */
    @Query("SELECT fd.driverId, COUNT(fd) as favoriteCount FROM FavoriteDriver fd " +
           "GROUP BY fd.driverId ORDER BY favoriteCount DESC")
    List<Object[]> findMostFavoritedDrivers();
    
    /**
     * Find riders with most favorite drivers
     */
    @Query("SELECT fd.riderId, COUNT(fd) as favoriteCount FROM FavoriteDriver fd " +
           "GROUP BY fd.riderId ORDER BY favoriteCount DESC")
    List<Object[]> findRidersWithMostFavorites();
    
    /**
     * Get favorite driver IDs for a rider (for quick lookup)
     */
    @Query("SELECT fd.driverId FROM FavoriteDriver fd WHERE fd.riderId = :riderId")
    List<UUID> findFavoriteDriverIds(@Param("riderId") UUID riderId);
}