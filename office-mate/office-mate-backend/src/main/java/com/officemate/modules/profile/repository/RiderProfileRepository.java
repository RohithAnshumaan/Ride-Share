package com.officemate.modules.profile.repository;

import com.officemate.modules.profile.entity.RiderProfile;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for RiderProfile entity.
 * Provides CRUD operations and custom queries for rider profile management.
 */
@Repository
public interface RiderProfileRepository extends JpaRepository<RiderProfile, UUID> {

    /**
     * Finds a rider profile by rider ID with UserProfile eagerly loaded
     * 
     * @param riderId The rider's unique identifier
     * @return Optional containing the rider profile if found
     */
    @Query("SELECT rp FROM RiderProfile rp JOIN FETCH rp.userProfile WHERE rp.riderId = :riderId")
    Optional<RiderProfile> findByIdWithUserProfile(@Param("riderId") UUID riderId);

    /**
     * Checks if a rider profile exists for the given user ID
     * 
     * @param riderId The rider's unique identifier
     * @return true if rider profile exists
     */
    boolean existsByRiderId(UUID riderId);
}
