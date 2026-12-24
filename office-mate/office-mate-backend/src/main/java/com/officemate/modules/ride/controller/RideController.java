package com.officemate.modules.ride.controller;

import com.officemate.modules.ride.dto.RideOfferRequest;
import com.officemate.modules.ride.dto.RideResponse;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.service.RideService;
import com.officemate.modules.ride.service.RouteMatchingService;
import com.officemate.shared.dto.RideSearchRequest;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import jakarta.validation.Valid;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

/**
 * REST Controller for ride management operations.
 * Handles ride creation, search, and lifecycle management.
 */
@RestController
@RequestMapping("/api/rides")
@RequiredArgsConstructor
public class RideController {
    
    private static final Logger log = LoggerFactory.getLogger(RideController.class);
    
    private final RideService rideService;
    private final RouteMatchingService routeMatchingService;
    
    /**
     * Create a new ride offer
     */
    @PostMapping("/offer")
    @PreAuthorize("hasRole('DRIVER')")
    public ResponseEntity<RideResponse> createRideOffer(
            @Valid @RequestBody RideOfferRequest request,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Creating ride offer for driver: {}", driverId);
        
        RideResponse response = rideService.createRideOffer(request, driverId);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }
    
    /**
     * Create ride from stored route preference
     */
    @PostMapping("/offer/from-preference")
    @PreAuthorize("hasRole('DRIVER')")
    public ResponseEntity<RideResponse> createRideFromPreference(
            @RequestParam String routeType,
            @RequestParam LocalDateTime departureTime,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Creating ride from preference for driver: {}, routeType: {}", driverId, routeType);
        
        RideResponse response = rideService.createRideFromPreference(driverId, routeType, departureTime);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }
    
    /**
     * Get ride details by ID
     */
    @GetMapping("/{rideId}")
    @PreAuthorize("hasAnyRole('DRIVER', 'RIDER')")
    public ResponseEntity<RideResponse> getRideById(
            @PathVariable UUID rideId,
            Authentication authentication) {
        
        UUID userId = UUID.fromString(authentication.getName());
        log.debug("Getting ride details for rideId: {}, userId: {}", rideId, userId);
        
        RideResponse response = rideService.getRideById(rideId, userId);
        return ResponseEntity.ok(response);
    }
    
    /**
     * Search for available rides with favorite driver prioritization
     */
    @PostMapping("/search")
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<List<RideResponse>> searchRides(
            @Valid @RequestBody RideSearchRequest request,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Searching rides for rider: {} with criteria: start={}, end={}, departure={}", 
            riderId, request.getStartAddress(), request.getEndAddress(), request.getDepartureTime());
        
        // Use RouteMatchingService to find rides with favorite driver prioritization
        List<Ride> matchingRides = routeMatchingService.findMatchingRides(request, riderId);
        
        // Convert to response DTOs with favorite driver indicators
        List<RideResponse> rideResponses = rideService.convertToRideResponses(matchingRides, riderId);
        
        log.info("Found {} matching rides for rider: {}, including {} from favorite drivers", 
            rideResponses.size(), riderId, 
            rideResponses.stream().mapToLong(r -> r.isFavoriteDriver() ? 1 : 0).sum());
        
        return ResponseEntity.ok(rideResponses);
    }
    
    /**
     * Search for rides using stored route preference with favorite driver prioritization
     */
    @PostMapping("/search/from-preference")
    @PreAuthorize("hasRole('RIDER')")
    public ResponseEntity<List<RideResponse>> searchRidesFromPreference(
            @RequestParam String routeType,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Searching rides from preference for rider: {}, routeType: {}", riderId, routeType);
        
        // Use RouteMatchingService to find rides from preference with favorite prioritization
        List<Ride> matchingRides = routeMatchingService.findMatchingRidesFromPreference(riderId, routeType);
        
        // Convert to response DTOs with favorite driver indicators
        List<RideResponse> rideResponses = rideService.convertToRideResponses(matchingRides, riderId);
        
        log.info("Found {} matching rides from preference for rider: {}, including {} from favorite drivers", 
            rideResponses.size(), riderId, 
            rideResponses.stream().mapToLong(r -> r.isFavoriteDriver() ? 1 : 0).sum());
        
        return ResponseEntity.ok(rideResponses);
    }
    
    /**
     * Get driver's rides with optional status filter
     */
    @GetMapping("/my-rides")
    @PreAuthorize("hasRole('DRIVER')")
    public ResponseEntity<List<RideResponse>> getMyRides(
            @RequestParam(required = false) String status,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.debug("Getting rides for driver: {}, status: {}", driverId, status);
        
        List<RideResponse> rides;
        if (status != null) {
            rides = rideService.getDriverRides(driverId, 
                com.officemate.modules.ride.enums.RideStatus.valueOf(status.toUpperCase()));
        } else {
            rides = rideService.getActiveRides(driverId);
        }
        
        return ResponseEntity.ok(rides);
    }
    
    /**
     * Cancel a ride
     */
    @PutMapping("/{rideId}/cancel")
    @PreAuthorize("hasRole('DRIVER')")
    public ResponseEntity<RideResponse> cancelRide(
            @PathVariable UUID rideId,
            @RequestParam(required = false) String reason,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Cancelling ride: {} by driver: {}", rideId, driverId);
        
        String cancellationReason = reason != null ? reason : "Driver cancelled";
        RideResponse response = rideService.cancelRide(rideId, driverId, cancellationReason);
        
        return ResponseEntity.ok(response);
    }
    
    /**
     * Update ride status
     */
    @PutMapping("/{rideId}/status")
    @PreAuthorize("hasRole('DRIVER')")
    public ResponseEntity<RideResponse> updateRideStatus(
            @PathVariable UUID rideId,
            @RequestParam String status,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Updating ride status: {} to {} by driver: {}", rideId, status, driverId);
        
        com.officemate.modules.ride.enums.RideStatus rideStatus = 
            com.officemate.modules.ride.enums.RideStatus.valueOf(status.toUpperCase());
        
        RideResponse response = rideService.updateRideStatus(rideId, rideStatus, driverId);
        return ResponseEntity.ok(response);
    }
    
    /**
     * Get upcoming rides (public endpoint for general search)
     */
    @GetMapping("/upcoming")
    @PreAuthorize("hasAnyRole('DRIVER', 'RIDER', 'ADMIN')")
    public ResponseEntity<List<RideResponse>> getUpcomingRides() {
        log.debug("Getting upcoming rides");
        
        List<RideResponse> rides = rideService.getUpcomingRides();
        return ResponseEntity.ok(rides);
    }
}