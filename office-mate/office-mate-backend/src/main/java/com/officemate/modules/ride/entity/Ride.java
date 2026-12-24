package com.officemate.modules.ride.entity;

import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.shared.entity.AuditableEntity;
import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/**
 * Entity representing a ride offer created by a driver.
 * Contains all ride details including route, timing, capacity, and status.
 */
@Entity
@Table(name = "rides", indexes = {
    @Index(name = "idx_rides_driver_departure", columnList = "driver_id, departure_time"),
    @Index(name = "idx_rides_status_departure", columnList = "status, departure_time"),
    @Index(name = "idx_rides_coordinates", columnList = "start_latitude, start_longitude, end_latitude, end_longitude")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Ride extends AuditableEntity {
    
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "ride_id")
    private UUID rideId;
    
    @Column(name = "driver_id", nullable = false)
    private UUID driverId;
    
    // Route Information
    @Column(name = "start_latitude", nullable = false, precision = 10, scale = 8)
    private BigDecimal startLatitude;
    
    @Column(name = "start_longitude", nullable = false, precision = 11, scale = 8)
    private BigDecimal startLongitude;
    
    @Column(name = "start_address", nullable = false, length = 500)
    private String startAddress;
    
    @Column(name = "end_latitude", nullable = false, precision = 10, scale = 8)
    private BigDecimal endLatitude;
    
    @Column(name = "end_longitude", nullable = false, precision = 11, scale = 8)
    private BigDecimal endLongitude;
    
    @Column(name = "end_address", nullable = false, length = 500)
    private String endAddress;
    
    // Timing
    @Column(name = "departure_time", nullable = false)
    private LocalDateTime departureTime;
    
    @Column(name = "actual_start_time")
    private LocalDateTime actualStartTime;
    
    @Column(name = "actual_end_time")
    private LocalDateTime actualEndTime;
    
    // Capacity and Constraints
    @Column(name = "available_seats", nullable = false)
    private Integer availableSeats;
    
    @Column(name = "total_seats", nullable = false)
    private Integer totalSeats;
    
    @Column(name = "max_detour_km", nullable = false, precision = 3, scale = 2)
    private BigDecimal maxDetourKm;
    
    // Status and Fare
    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 20)
    private RideStatus status;
    
    @Column(name = "base_fare", precision = 10, scale = 2)
    private BigDecimal baseFare;
    
    @Column(name = "estimated_distance_km", precision = 6, scale = 2)
    private BigDecimal estimatedDistanceKm;
    
    @Column(name = "estimated_duration_minutes")
    private Integer estimatedDurationMinutes;
    
    // Additional Information
    @Column(name = "notes", length = 1000)
    private String notes;
    
    // Cancellation Information
    @Column(name = "cancellation_reason", length = 500)
    private String cancellationReason;
    
    @Column(name = "cancelled_at")
    private LocalDateTime cancelledAt;
    
    @Column(name = "cancelled_by")
    private UUID cancelledBy;
    
    // Relationships
    @OneToMany(mappedBy = "ride", cascade = CascadeType.ALL, fetch = FetchType.LAZY)
    @Builder.Default
    private List<RideBooking> bookings = new ArrayList<>();
    
    // Business Methods
    
    /**
     * Checks if the ride has available seats for booking
     */
    public boolean hasAvailableSeats() {
        return availableSeats != null && availableSeats > 0;
    }
    
    /**
     * Reserves a seat for a booking (decreases available seats)
     */
    public void reserveSeat() {
        if (availableSeats == null || availableSeats <= 0) {
            throw new IllegalStateException("No available seats to reserve");
        }
        availableSeats--;
    }
    
    /**
     * Releases a seat from a cancelled booking (increases available seats)
     */
    public void releaseSeat() {
        if (availableSeats == null) {
            availableSeats = 0;
        }
        if (totalSeats == null || availableSeats >= totalSeats) {
            throw new IllegalStateException("Cannot release more seats than total capacity");
        }
        availableSeats++;
    }
    
    /**
     * Checks if the ride is available for booking
     */
    public boolean isBookable() {
        return status == RideStatus.SCHEDULED && 
               hasAvailableSeats() && 
               departureTime != null && 
               departureTime.isAfter(LocalDateTime.now().plusMinutes(30));
    }
    
    /**
     * Checks if the ride is in an active state
     */
    public boolean isActive() {
        return status != null && status.isActive();
    }
    
    /**
     * Checks if the ride is finished (completed or cancelled)
     */
    public boolean isFinished() {
        return status != null && status.isFinished();
    }
    
    /**
     * Checks if the ride can be cancelled
     */
    public boolean canBeCancelled() {
        return status != null && status.isCancellable();
    }
    
    /**
     * Gets the count of confirmed bookings
     */
    public long getConfirmedBookingsCount() {
        if (bookings == null) {
            return 0;
        }
        return bookings.stream()
                .filter(booking -> booking.getStatus() != null && booking.getStatus().isActive())
                .count();
    }
    
    /**
     * Calculates the number of seats currently reserved
     */
    public int getReservedSeats() {
        if (totalSeats == null || availableSeats == null) {
            return 0;
        }
        return totalSeats - availableSeats;
    }
}