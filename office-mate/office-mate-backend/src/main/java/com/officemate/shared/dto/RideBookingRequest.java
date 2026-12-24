package com.officemate.shared.dto;

import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Request DTO for creating a new ride booking.
 * Contains pickup/dropoff information and rider preferences.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RideBookingRequest {
    
    @NotNull(message = "Ride ID is required")
    private UUID rideId;
    
    @NotNull(message = "Pickup latitude is required")
    @DecimalMin(value = "-90.0", message = "Pickup latitude must be between -90 and 90")
    @DecimalMax(value = "90.0", message = "Pickup latitude must be between -90 and 90")
    private BigDecimal pickupLatitude;
    
    @NotNull(message = "Pickup longitude is required")
    @DecimalMin(value = "-180.0", message = "Pickup longitude must be between -180 and 180")
    @DecimalMax(value = "180.0", message = "Pickup longitude must be between -180 and 180")
    private BigDecimal pickupLongitude;
    
    @NotBlank(message = "Pickup address is required")
    @Size(max = 500, message = "Pickup address must not exceed 500 characters")
    private String pickupAddress;
    
    @NotNull(message = "Dropoff latitude is required")
    @DecimalMin(value = "-90.0", message = "Dropoff latitude must be between -90 and 90")
    @DecimalMax(value = "90.0", message = "Dropoff latitude must be between -90 and 90")
    private BigDecimal dropoffLatitude;
    
    @NotNull(message = "Dropoff longitude is required")
    @DecimalMin(value = "-180.0", message = "Dropoff longitude must be between -180 and 180")
    @DecimalMax(value = "180.0", message = "Dropoff longitude must be between -180 and 180")
    private BigDecimal dropoffLongitude;
    
    @NotBlank(message = "Dropoff address is required")
    @Size(max = 500, message = "Dropoff address must not exceed 500 characters")
    private String dropoffAddress;
    
    @Size(max = 500, message = "Rider notes must not exceed 500 characters")
    private String riderNotes;
    
    @Size(max = 50, message = "Preferred seat must not exceed 50 characters")
    private String preferredSeat;
    
    // Optional: Route preference ID if creating from stored preference
    private String routePreferenceId;
}