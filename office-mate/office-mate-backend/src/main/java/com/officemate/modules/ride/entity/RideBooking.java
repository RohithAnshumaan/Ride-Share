package com.officemate.modules.ride.entity;

import com.officemate.modules.ride.enums.BookingStatus;
import com.officemate.shared.entity.AuditableEntity;
import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Entity representing a booking request/confirmation for a ride.
 * Contains rider details, pickup/dropoff information, and booking status.
 */
@Entity
@Table(name = "ride_bookings", indexes = {
    @Index(name = "idx_bookings_rider_status", columnList = "rider_id, status"),
    @Index(name = "idx_bookings_ride_status", columnList = "ride_id, status"),
    @Index(name = "idx_bookings_created_at", columnList = "created_at")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class RideBooking extends AuditableEntity {
    
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "booking_id")
    private UUID bookingId;
    
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "ride_id", nullable = false)
    private Ride ride;
    
    @Column(name = "rider_id", nullable = false)
    private UUID riderId;
    
    // Pickup Information
    @Column(name = "pickup_latitude", nullable = false, precision = 10, scale = 8)
    private BigDecimal pickupLatitude;
    
    @Column(name = "pickup_longitude", nullable = false, precision = 11, scale = 8)
    private BigDecimal pickupLongitude;
    
    @Column(name = "pickup_address", nullable = false, length = 500)
    private String pickupAddress;
    
    // Dropoff Information
    @Column(name = "dropoff_latitude", nullable = false, precision = 10, scale = 8)
    private BigDecimal dropoffLatitude;
    
    @Column(name = "dropoff_longitude", nullable = false, precision = 11, scale = 8)
    private BigDecimal dropoffLongitude;
    
    @Column(name = "dropoff_address", nullable = false, length = 500)
    private String dropoffAddress;
    
    // Status and Timing
    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 20)
    private BookingStatus status;
    
    @Column(name = "confirmed_at")
    private LocalDateTime confirmedAt;
    
    @Column(name = "picked_up_at")
    private LocalDateTime pickedUpAt;
    
    @Column(name = "dropped_off_at")
    private LocalDateTime droppedOffAt;
    
    // Fare and Detour Information
    @Column(name = "fare_amount", nullable = false, precision = 10, scale = 2)
    private BigDecimal fareAmount;
    
    @Column(name = "pickup_detour_km", precision = 4, scale = 3)
    private BigDecimal pickupDetourKm;
    
    @Column(name = "dropoff_detour_km", precision = 4, scale = 3)
    private BigDecimal dropoffDetourKm;
    
    @Column(name = "total_detour_km", precision = 4, scale = 3)
    private BigDecimal totalDetourKm;
    
    // Additional Information
    @Column(name = "rider_notes", length = 500)
    private String riderNotes;
    
    @Column(name = "preferred_seat", length = 50)
    private String preferredSeat;
    
    // Cancellation Information
    @Column(name = "cancellation_reason", length = 500)
    private String cancellationReason;
    
    @Column(name = "cancelled_at")
    private LocalDateTime cancelledAt;
    
    @Column(name = "cancelled_by")
    private UUID cancelledBy;
    
    // Business Methods
    
    /**
     * Checks if the booking is confirmed and active
     */
    public boolean isConfirmed() {
        return status == BookingStatus.CONFIRMED;
    }
    
    /**
     * Checks if the booking is pending driver approval
     */
    public boolean isPending() {
        return status == BookingStatus.PENDING;
    }
    
    /**
     * Checks if the booking is completed successfully
     */
    public boolean isCompleted() {
        return status != null && status.isCompleted();
    }
    
    /**
     * Checks if the booking is in an active state
     */
    public boolean isActive() {
        return status != null && status.isActive();
    }
    
    /**
     * Checks if the booking is finished
     */
    public boolean isFinished() {
        return status != null && status.isFinished();
    }
    
    /**
     * Checks if the booking can be cancelled
     */
    public boolean canBeCancelled() {
        return status != null && status.isCancellable();
    }
    
    /**
     * Marks the booking as picked up
     */
    public void markPickedUp() {
        if (status != BookingStatus.CONFIRMED) {
            throw new IllegalStateException("Can only pick up confirmed bookings");
        }
        status = BookingStatus.PICKED_UP;
        pickedUpAt = LocalDateTime.now();
    }
    
    /**
     * Marks the booking as dropped off
     */
    public void markDroppedOff() {
        if (status != BookingStatus.PICKED_UP) {
            throw new IllegalStateException("Can only drop off picked up bookings");
        }
        status = BookingStatus.DROPPED_OFF;
        droppedOffAt = LocalDateTime.now();
    }
    
    /**
     * Calculates the total detour distance
     */
    public BigDecimal getTotalDetourDistance() {
        BigDecimal pickup = pickupDetourKm != null ? pickupDetourKm : BigDecimal.ZERO;
        BigDecimal dropoff = dropoffDetourKm != null ? dropoffDetourKm : BigDecimal.ZERO;
        return pickup.add(dropoff);
    }
    
    /**
     * Confirms the booking
     */
    public void confirm() {
        if (status != BookingStatus.PENDING) {
            throw new IllegalStateException("Can only confirm pending bookings");
        }
        status = BookingStatus.CONFIRMED;
        confirmedAt = LocalDateTime.now();
    }
    
    /**
     * Rejects the booking
     */
    public void reject(String reason) {
        if (status != BookingStatus.PENDING) {
            throw new IllegalStateException("Can only reject pending bookings");
        }
        status = BookingStatus.REJECTED;
        cancellationReason = reason;
        cancelledAt = LocalDateTime.now();
    }
    
    /**
     * Cancels the booking
     */
    public void cancel(UUID cancelledBy, String reason) {
        if (!canBeCancelled()) {
            throw new IllegalStateException("Booking cannot be cancelled in current status: " + status);
        }
        status = BookingStatus.CANCELLED;
        this.cancelledBy = cancelledBy;
        cancellationReason = reason;
        cancelledAt = LocalDateTime.now();
    }
}