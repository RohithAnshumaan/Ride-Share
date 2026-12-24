package com.officemate.modules.ride.repository;

import com.officemate.modules.ride.entity.RideBooking;
import com.officemate.modules.ride.enums.BookingStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Repository interface for RideBooking entity operations.
 * Provides data access methods for booking management.
 */
@Repository
public interface RideBookingRepository extends JpaRepository<RideBooking, UUID> {
    
    // Basic queries
    
    /**
     * Find all bookings for a specific ride
     */
    @Query("SELECT rb FROM RideBooking rb JOIN FETCH rb.ride WHERE rb.ride.rideId = :rideId ORDER BY rb.createdAt")
    List<RideBooking> findByRideIdWithRide(@Param("rideId") UUID rideId);
    
    /**
     * Find all bookings for a specific rider
     */
    List<RideBooking> findByRiderIdOrderByCreatedAtDesc(UUID riderId);
    
    /**
     * Find bookings by rider and status
     */
    List<RideBooking> findByRiderIdAndStatusOrderByCreatedAtDesc(UUID riderId, BookingStatus status);
    
    /**
     * Find active bookings for a rider
     */
    @Query("SELECT rb FROM RideBooking rb WHERE rb.riderId = :riderId AND rb.status IN ('CONFIRMED', 'PICKED_UP') ORDER BY rb.createdAt DESC")
    List<RideBooking> findActiveBookingsByRider(@Param("riderId") UUID riderId);
    
    // Driver-specific queries
    
    /**
     * Find pending bookings for rides owned by a driver
     */
    @Query("SELECT rb FROM RideBooking rb JOIN rb.ride r WHERE r.driverId = :driverId AND rb.status = 'PENDING' ORDER BY rb.createdAt")
    List<RideBooking> findPendingBookingsForDriver(@Param("driverId") UUID driverId);
    
    /**
     * Find all bookings for rides owned by a driver
     */
    @Query("SELECT rb FROM RideBooking rb JOIN rb.ride r WHERE r.driverId = :driverId ORDER BY rb.createdAt DESC")
    List<RideBooking> findBookingsForDriver(@Param("driverId") UUID driverId);
    
    /**
     * Find confirmed bookings for a specific ride
     */
    @Query("SELECT rb FROM RideBooking rb WHERE rb.ride.rideId = :rideId AND rb.status = 'CONFIRMED' ORDER BY rb.confirmedAt")
    List<RideBooking> findConfirmedBookingsByRide(@Param("rideId") UUID rideId);
    
    // Validation queries
    
    /**
     * Check if rider already has a booking for a specific ride
     */
    @Query("SELECT COUNT(rb) > 0 FROM RideBooking rb WHERE rb.riderId = :riderId AND rb.ride.rideId = :rideId AND rb.status NOT IN ('REJECTED', 'CANCELLED')")
    boolean existsByRiderIdAndRideId(@Param("riderId") UUID riderId, @Param("rideId") UUID rideId);
    
    /**
     * Check if rider already has a booking for a specific ride (alternative method name)
     */
    @Query("SELECT COUNT(rb) > 0 FROM RideBooking rb WHERE rb.ride.rideId = :rideId AND rb.riderId = :riderId AND rb.status NOT IN ('REJECTED', 'CANCELLED')")
    boolean existsByRideRideIdAndRiderId(@Param("rideId") UUID rideId, @Param("riderId") UUID riderId);
    
    /**
     * Find all bookings for a specific ride ordered by creation date
     */
    @Query("SELECT rb FROM RideBooking rb WHERE rb.ride.rideId = :rideId ORDER BY rb.createdAt DESC")
    List<RideBooking> findByRideRideIdOrderByCreatedAtDesc(@Param("rideId") UUID rideId);
    
    /**
     * Check if rider has any active bookings (to prevent double booking)
     */
    @Query("SELECT COUNT(rb) > 0 FROM RideBooking rb JOIN rb.ride r WHERE rb.riderId = :riderId " +
           "AND rb.status IN ('CONFIRMED', 'PICKED_UP') " +
           "AND r.departureTime BETWEEN :startTime AND :endTime")
    boolean hasActiveBookingsInTimeRange(@Param("riderId") UUID riderId, 
                                        @Param("startTime") LocalDateTime startTime, 
                                        @Param("endTime") LocalDateTime endTime);
    
    // Status-specific queries
    
    /**
     * Find bookings by status and creation date range
     */
    @Query("SELECT rb FROM RideBooking rb WHERE rb.status = :status AND rb.createdAt BETWEEN :startDate AND :endDate ORDER BY rb.createdAt DESC")
    List<RideBooking> findByStatusAndCreatedAtBetween(@Param("status") BookingStatus status,
                                                     @Param("startDate") LocalDateTime startDate,
                                                     @Param("endDate") LocalDateTime endDate);
    
    /**
     * Find expired pending bookings (older than 30 minutes)
     */
    @Query("SELECT rb FROM RideBooking rb WHERE rb.status = 'PENDING' AND rb.createdAt < :expiredTime")
    List<RideBooking> findExpiredPendingBookings(@Param("expiredTime") LocalDateTime expiredTime);
    
    // Analytics queries
    
    /**
     * Count bookings by status for a rider
     */
    @Query("SELECT COUNT(rb) FROM RideBooking rb WHERE rb.riderId = :riderId AND rb.status = :status")
    long countByRiderIdAndStatus(@Param("riderId") UUID riderId, @Param("status") BookingStatus status);
    
    /**
     * Count bookings for driver's rides by status
     */
    @Query("SELECT COUNT(rb) FROM RideBooking rb JOIN rb.ride r WHERE r.driverId = :driverId AND rb.status = :status")
    long countByDriverIdAndStatus(@Param("driverId") UUID driverId, @Param("status") BookingStatus status);
    
    /**
     * Find booking with ride details (for detailed view)
     */
    @Query("SELECT rb FROM RideBooking rb JOIN FETCH rb.ride WHERE rb.bookingId = :bookingId")
    Optional<RideBooking> findByIdWithRide(@Param("bookingId") UUID bookingId);
    
    /**
     * Find recent bookings for a rider (last 30 days)
     */
    @Query("SELECT rb FROM RideBooking rb WHERE rb.riderId = :riderId AND rb.createdAt > :since ORDER BY rb.createdAt DESC")
    List<RideBooking> findRecentBookingsByRider(@Param("riderId") UUID riderId, @Param("since") LocalDateTime since);
    
    /**
     * Find bookings requiring action (pending > 30 minutes)
     */
    @Query("SELECT rb FROM RideBooking rb JOIN FETCH rb.ride r WHERE rb.status = 'PENDING' " +
           "AND rb.createdAt < :reminderTime AND r.driverId = :driverId ORDER BY rb.createdAt")
    List<RideBooking> findBookingsRequiringDriverAction(@Param("driverId") UUID driverId, 
                                                        @Param("reminderTime") LocalDateTime reminderTime);
    
    /**
     * Count confirmed female bookings for a specific ride
     * Used for gender preference validation (ONE_FEMALE_MAXIMUM)
     */
    @Query("SELECT COUNT(rb) FROM RideBooking rb " +
           "JOIN RiderProfile rp ON rb.riderId = rp.riderId " +
           "JOIN UserProfile up ON rp.riderId = up.userId " +
           "WHERE rb.ride.rideId = :rideId " +
           "AND rb.status = 'CONFIRMED' " +
           "AND up.gender = 'FEMALE'")
    long countConfirmedFemaleBookingsByRide(@Param("rideId") UUID rideId);
}