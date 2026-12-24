package com.officemate.modules.ride.dto;

import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Request DTO for creating a new ride offer.
 * Contains all necessary information for a driver to create a ride.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RideOfferRequest {
    
    @NotNull(message = "Start latitude is required")
    @DecimalMin(value = "-90.0", message = "Start latitude must be between -90 and 90")
    @DecimalMax(value = "90.0", message = "Start latitude must be between -90 and 90")
    private BigDecimal startLatitude;
    
    @NotNull(message = "Start longitude is required")
    @DecimalMin(value = "-180.0", message = "Start longitude must be between -180 and 180")
    @DecimalMax(value = "180.0", message = "Start longitude must be between -180 and 180")
    private BigDecimal startLongitude;
    
    @NotBlank(message = "Start address is required")
    @Size(max = 500, message = "Start address must not exceed 500 characters")
    private String startAddress;
    
    @NotNull(message = "End latitude is required")
    @DecimalMin(value = "-90.0", message = "End latitude must be between -90 and 90")
    @DecimalMax(value = "90.0", message = "End latitude must be between -90 and 90")
    private BigDecimal endLatitude;
    
    @NotNull(message = "End longitude is required")
    @DecimalMin(value = "-180.0", message = "End longitude must be between -180 and 180")
    @DecimalMax(value = "180.0", message = "End longitude must be between -180 and 180")
    private BigDecimal endLongitude;
    
    @NotBlank(message = "End address is required")
    @Size(max = 500, message = "End address must not exceed 500 characters")
    private String endAddress;
    
    @NotNull(message = "Departure time is required")
    @Future(message = "Departure time must be in the future")
    private LocalDateTime departureTime;
    
    @NotNull(message = "Available seats is required")
    @Min(value = 1, message = "Available seats must be at least 1")
    @Max(value = 6, message = "Available seats must not exceed 6")
    private Integer availableSeats;
    
    @NotNull(message = "Maximum detour distance is required")
    @DecimalMin(value = "0.0", message = "Maximum detour distance must be non-negative")
    @DecimalMax(value = "0.5", message = "Maximum detour distance cannot exceed 0.5km")
    private BigDecimal maxDetourKm;
    
    @Size(max = 1000, message = "Notes must not exceed 1000 characters")
    private String notes;
    
    // Optional: Route preference ID if creating from stored preference
    private String routePreferenceId;
}