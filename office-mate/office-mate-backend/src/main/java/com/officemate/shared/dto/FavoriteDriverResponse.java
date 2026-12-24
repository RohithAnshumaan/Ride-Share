package com.officemate.shared.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * Response DTO for favorite driver information.
 * Contains driver details and favorite relationship metadata.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FavoriteDriverResponse {
    
    /**
     * Unique driver identifier
     */
    private String driverId;
    
    /**
     * Driver's full name
     */
    private String driverName;
    
    /**
     * Driver's profile picture URL (if available)
     */
    private String profilePictureUrl;
    
    /**
     * Driver's average rating
     */
    private Double averageRating;
    
    /**
     * Total number of completed rides by driver
     */
    private Integer totalRides;
    
    /**
     * Vehicle information
     */
    private VehicleInfoDTO vehicleInfo;
    
    /**
     * When this driver was added to favorites
     */
    private LocalDateTime addedAt;
    
    /**
     * Whether notifications are enabled for this favorite driver
     */
    private boolean notificationsEnabled;
    
    /**
     * Whether this driver is currently active/available
     */
    private boolean isActive;
}