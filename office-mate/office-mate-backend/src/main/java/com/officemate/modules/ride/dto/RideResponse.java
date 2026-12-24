package com.officemate.modules.ride.dto;

import com.officemate.modules.ride.enums.RideStatus;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

/**
 * Response DTO for ride information.
 * Contains comprehensive ride details for API responses.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RideResponse {
    
    private UUID rideId;
    private UUID driverId;
    private String driverName;
    private String driverPhoneNumber;
    
    // Route Information
    private BigDecimal startLatitude;
    private BigDecimal startLongitude;
    private String startAddress;
    private BigDecimal endLatitude;
    private BigDecimal endLongitude;
    private String endAddress;
    
    // Timing
    private LocalDateTime departureTime;
    private LocalDateTime actualStartTime;
    private LocalDateTime actualEndTime;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
    
    // Capacity and Constraints
    private Integer availableSeats;
    private Integer totalSeats;
    private Integer confirmedBookings;
    private BigDecimal maxDetourKm;
    
    // Status and Fare
    private RideStatus status;
    private BigDecimal baseFare;
    private BigDecimal estimatedDistanceKm;
    private Integer estimatedDurationMinutes;
    
    // Vehicle Information (from driver profile)
    private String vehicleType;
    private String vehicleModel;
    private String vehicleColor;
    private String licensePlate;
    
    // Driver Rating Information
    private BigDecimal driverRating;
    private Integer totalCompletedRides;
    
    // Cancellation Information
    private String cancellationReason;
    private LocalDateTime cancelledAt;
    private UUID cancelledBy;
    
    // Additional Information
    private String notes;
    private boolean isFavoriteDriver;
    
    // Booking Information (if applicable)
    private List<RideBookingResponse> bookings;
    
    // Calculated fields
    private boolean isBookable;
    private boolean isActive;
    private boolean isFinished;
    private boolean canBeCancelled;
}