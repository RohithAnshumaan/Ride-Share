package com.officemate.shared.dto;

import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Request DTO for searching rides.
 * Contains search criteria including location, timing, and preferences.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RideSearchRequest {
    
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
    private LocalDateTime departureTime;
    
    @Min(value = 1, message = "Seats needed must be at least 1")
    @Max(value = 6, message = "Seats needed must not exceed 6")
    @Builder.Default
    private Integer seatsNeeded = 1;
    
    @DecimalMin(value = "0.0", message = "Maximum detour must be non-negative")
    @DecimalMax(value = "0.5", message = "Maximum detour cannot exceed 0.5km")
    @Builder.Default
    private BigDecimal maxDetourKm = BigDecimal.valueOf(0.5);
    
    // Optional: Route preference ID if searching from stored preference
    private String routePreferenceId;
    
    // Search preferences
    @Builder.Default
    private boolean favoritesOnly = false;
    @Builder.Default
    private boolean includeFullRides = false;
}