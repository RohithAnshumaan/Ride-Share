package com.officemate.modules.ride.repository;

import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.enums.RideStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Repository interface for Ride entity operations.
 * Provides data access methods for ride management.
 */
@Repository
public interface RideRepository extends JpaRepository<Ride, UUID> {
    
    // Basic queries
    
    /**
     * Find all rides by driver ID
     */
    List<Ride> findByDriverIdOrderByDepartureTimeDesc(UUID driverId);
    
    /**
     * Find rides by driver ID and status
     */
    List<Ride> findByDriverIdAndStatusOrderByDepartureTimeDesc(UUID driverId, RideStatus status);
    
    /**
     * Find active rides for a driver
     */
    @Query("SELECT r FROM Ride r WHERE r.driverId = :driverId AND r.status IN ('EN_ROUTE_TO_PICKUP', 'ARRIVED_AT_PICKUP', 'IN_PROGRESS') ORDER BY r.departureTime")
    List<Ride> findActiveRidesByDriverId(@Param("driverId") UUID driverId);
    
    /**
     * Find upcoming rides (scheduled status, future departure)
     */
    @Query("SELECT r FROM Ride r WHERE r.status = 'SCHEDULED' AND r.departureTime > :now ORDER BY r.departureTime")
    List<Ride> findUpcomingRides(@Param("now") LocalDateTime now);
    
    // Conflict detection queries
    
    /**
     * Find conflicting rides for a driver within a time window
     */
    @Query("SELECT r FROM Ride r WHERE r.driverId = :driverId " +
           "AND r.status NOT IN ('COMPLETED', 'CANCELLED') " +
           "AND ((r.departureTime BETWEEN :startTime AND :endTime) " +
           "OR (r.actualEndTime IS NULL AND r.departureTime < :endTime AND r.departureTime > :startTime))")
    List<Ride> findConflictingRides(@Param("driverId") UUID driverId, 
                                   @Param("startTime") LocalDateTime startTime, 
                                   @Param("endTime") LocalDateTime endTime);
    
    /**
     * Check if driver has any active rides
     */
    @Query("SELECT COUNT(r) > 0 FROM Ride r WHERE r.driverId = :driverId AND r.status IN ('EN_ROUTE_TO_PICKUP', 'ARRIVED_AT_PICKUP', 'IN_PROGRESS')")
    boolean hasActiveRides(@Param("driverId") UUID driverId);
    
    // Proximity search queries
    
    /**
     * Find rides within proximity of given coordinates
     * Uses Haversine formula for distance calculation
     */
    @Query(value = "SELECT r.* FROM rides r WHERE r.status = 'SCHEDULED' " +
           "AND r.departure_time > :now " +
           "AND r.available_seats > 0 " +
           "AND (6371 * acos(cos(radians(:startLat)) * cos(radians(r.start_latitude)) * " +
           "cos(radians(r.start_longitude) - radians(:startLon)) + " +
           "sin(radians(:startLat)) * sin(radians(r.start_latitude)))) <= :maxDistanceKm " +
           "AND (6371 * acos(cos(radians(:endLat)) * cos(radians(r.end_latitude)) * " +
           "cos(radians(r.end_longitude) - radians(:endLon)) + " +
           "sin(radians(:endLat)) * sin(radians(r.end_latitude)))) <= :maxDistanceKm " +
           "ORDER BY r.departure_time", 
           nativeQuery = true)
    List<Ride> findRidesWithinProximity(@Param("startLat") BigDecimal startLat,
                                       @Param("startLon") BigDecimal startLon,
                                       @Param("endLat") BigDecimal endLat,
                                       @Param("endLon") BigDecimal endLon,
                                       @Param("maxDistanceKm") double maxDistanceKm,
                                       @Param("now") LocalDateTime now);
    
    /**
     * Find rides by driver with available seats
     */
    @Query("SELECT r FROM Ride r WHERE r.driverId = :driverId AND r.availableSeats > 0 AND r.status = 'SCHEDULED' ORDER BY r.departureTime")
    List<Ride> findAvailableRidesByDriver(@Param("driverId") UUID driverId);
    
    // Analytics queries
    
    /**
     * Count rides by status for a driver
     */
    @Query("SELECT COUNT(r) FROM Ride r WHERE r.driverId = :driverId AND r.status = :status")
    long countByDriverIdAndStatus(@Param("driverId") UUID driverId, @Param("status") RideStatus status);
    
    /**
     * Find rides created in date range
     */
    @Query("SELECT r FROM Ride r WHERE r.createdAt BETWEEN :startDate AND :endDate ORDER BY r.createdAt DESC")
    List<Ride> findRidesCreatedBetween(@Param("startDate") LocalDateTime startDate, 
                                      @Param("endDate") LocalDateTime endDate);
    
    /**
     * Find rides departing in time range
     */
    @Query("SELECT r FROM Ride r WHERE r.departureTime BETWEEN :startTime AND :endTime ORDER BY r.departureTime")
    List<Ride> findRidesDepartingBetween(@Param("startTime") LocalDateTime startTime, 
                                        @Param("endTime") LocalDateTime endTime);
    
    /**
     * Find ride with bookings (for detailed view)
     */
    @Query("SELECT r FROM Ride r LEFT JOIN FETCH r.bookings WHERE r.rideId = :rideId")
    Optional<Ride> findByIdWithBookings(@Param("rideId") UUID rideId);
}