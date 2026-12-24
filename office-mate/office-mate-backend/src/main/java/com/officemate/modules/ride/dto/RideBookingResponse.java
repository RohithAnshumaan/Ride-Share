package com.officemate.modules.ride.dto;

import com.officemate.modules.ride.enums.BookingStatus;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Response DTO for ride booking information.
 * Contains comprehensive booking details for API responses.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RideBookingResponse {
    
    private UUID bookingId;
    private UUID rideId;
    private UUID riderId;
    private String riderName;
    private String riderPhoneNumber;
    
    // Pickup and Dropoff Information
    private BigDecimal pickupLatitude;
    private BigDecimal pickupLongitude;
    private String pickupAddress;
    private BigDecimal dropoffLatitude;
    private BigDecimal dropoffLongitude;
    private String dropoffAddress;
    
    // Status and Timing
    private BookingStatus status;
    private LocalDateTime createdAt;
    private LocalDateTime confirmedAt;
    private LocalDateTime pickedUpAt;
    private LocalDateTime droppedOffAt;
    private LocalDateTime updatedAt;
    
    // Fare and Distance Information
    private BigDecimal fareAmount;
    private BigDecimal pickupDetourKm;
    private BigDecimal dropoffDetourKm;
    private BigDecimal totalDetourKm;
    
    // Rider Information
    private String riderNotes;
    private String preferredSeat;
    private BigDecimal riderRating;
    
    // Cancellation Information
    private String cancellationReason;
    private LocalDateTime cancelledAt;
    private UUID cancelledBy;
    
    // Ride Information (basic details)
    private LocalDateTime rideDepartureTime;
    private String rideStartAddress;
    private String rideEndAddress;
    private String driverName;
    private String vehicleInfo;
    
    // Calculated fields
    private boolean isActive;
    private boolean isCompleted;
    private boolean canBeCancelled;
    private BigDecimal cancellationFee;
}