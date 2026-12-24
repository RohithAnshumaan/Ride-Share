package com.officemate.modules.ride.entity;

import com.officemate.shared.entity.AuditableEntity;
import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Entity representing a favorite driver relationship.
 * Links riders to their preferred drivers for prioritized search results.
 */
@Entity
@Table(name = "favorite_drivers", 
       indexes = {
           @Index(name = "idx_favorites_rider", columnList = "rider_id"),
           @Index(name = "idx_favorites_driver", columnList = "driver_id")
       },
       uniqueConstraints = {
           @UniqueConstraint(name = "uk_rider_driver", columnNames = {"rider_id", "driver_id"})
       })
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class FavoriteDriver extends AuditableEntity {
    
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "favorite_id")
    private UUID favoriteId;
    
    @Column(name = "rider_id", nullable = false)
    private UUID riderId;
    
    @Column(name = "driver_id", nullable = false)
    private UUID driverId;
    
    @Column(name = "added_at", nullable = false)
    @Builder.Default
    private LocalDateTime addedAt = LocalDateTime.now();
    
    @Column(name = "notify_on_rides")
    @Builder.Default
    private boolean notifyOnRides = true;
    
    // Business Methods
    
    /**
     * Checks if notifications are enabled for this favorite driver.
     */
    public boolean shouldNotify() {
        return notifyOnRides;
    }
    
    /**
     * Enables notifications for this favorite driver.
     */
    public void enableNotifications() {
        this.notifyOnRides = true;
    }
    
    /**
     * Disables notifications for this favorite driver.
     */
    public void disableNotifications() {
        this.notifyOnRides = false;
    }
}