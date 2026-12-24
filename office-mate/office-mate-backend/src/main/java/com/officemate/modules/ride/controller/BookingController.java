package com.officemate.modules.ride.controller;

import com.officemate.modules.ride.dto.RideBookingResponse;
import com.officemate.modules.ride.service.BookingService;
import com.officemate.shared.dto.RideBookingRequest;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;

/**
 * REST Controller for ride booking operations.
 * Handles booking creation, approval/rejection, and cancellation workflows.
 */
@RestController
@RequestMapping("/api/rides/bookings")
public class BookingController {
    
    private static final Logger log = LoggerFactory.getLogger(BookingController.class);
    private final BookingService bookingService;
    
    public BookingController(BookingService bookingService) {
        this.bookingService = bookingService;
    }
    
    /**
     * Create a new booking request
     */
    @PostMapping
    public ResponseEntity<RideBookingResponse> createBooking(
            @Valid @RequestBody RideBookingRequest request,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Creating booking for rider: {} on ride: {}", riderId, request.getRideId());
        
        RideBookingResponse response = bookingService.createBooking(request, riderId);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }
    
    /**
     * Create booking from stored route preference
     */
    @PostMapping("/from-preference")
    public ResponseEntity<RideBookingResponse> createBookingFromPreference(
            @RequestParam UUID rideId,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Creating booking from preference for rider: {} on ride: {}", riderId, rideId);
        
        RideBookingResponse response = bookingService.createBookingFromPreference(riderId, rideId);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }
    
    /**
     * Confirm a pending booking (driver action)
     */
    @PutMapping("/{bookingId}/confirm")
    public ResponseEntity<RideBookingResponse> confirmBooking(
            @PathVariable UUID bookingId,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Confirming booking: {} by driver: {}", bookingId, driverId);
        
        RideBookingResponse response = bookingService.confirmBooking(bookingId, driverId);
        return ResponseEntity.ok(response);
    }
    
    /**
     * Reject a pending booking (driver action)
     */
    @PutMapping("/{bookingId}/reject")
    public ResponseEntity<RideBookingResponse> rejectBooking(
            @PathVariable UUID bookingId,
            @RequestParam(required = false) String reason,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Rejecting booking: {} by driver: {}", bookingId, driverId);
        
        String rejectionReason = reason != null ? reason : "Driver rejected";
        RideBookingResponse response = bookingService.rejectBooking(bookingId, driverId, rejectionReason);
        
        return ResponseEntity.ok(response);
    }
    
    /**
     * Cancel a booking (rider action) - This tests the new cancellation fee functionality
     */
    @PutMapping("/{bookingId}/cancel")
    public ResponseEntity<RideBookingResponse> cancelBooking(
            @PathVariable UUID bookingId,
            @RequestParam(required = false) String reason,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.info("Cancelling booking: {} by rider: {}", bookingId, riderId);
        
        String cancellationReason = reason != null ? reason : "Rider cancelled";
        RideBookingResponse response = bookingService.cancelBooking(bookingId, riderId, cancellationReason);
        
        return ResponseEntity.ok(response);
    }
    
    /**
     * Mark booking as picked up (driver action)
     */
    @PutMapping("/{bookingId}/pickup")
    public ResponseEntity<RideBookingResponse> markPickedUp(
            @PathVariable UUID bookingId,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Marking booking as picked up: {} by driver: {}", bookingId, driverId);
        
        RideBookingResponse response = bookingService.markPickedUp(bookingId, driverId);
        return ResponseEntity.ok(response);
    }
    
    /**
     * Mark booking as dropped off (driver action)
     */
    @PutMapping("/{bookingId}/dropoff")
    public ResponseEntity<RideBookingResponse> markDroppedOff(
            @PathVariable UUID bookingId,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Marking booking as dropped off: {} by driver: {}", bookingId, driverId);
        
        RideBookingResponse response = bookingService.markDroppedOff(bookingId, driverId);
        return ResponseEntity.ok(response);
    }
    
    /**
     * Mark booking as no-show (driver action)
     */
    @PutMapping("/{bookingId}/no-show")
    public ResponseEntity<RideBookingResponse> markNoShow(
            @PathVariable UUID bookingId,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.info("Marking booking as no-show: {} by driver: {}", bookingId, driverId);
        
        RideBookingResponse response = bookingService.markNoShow(bookingId, driverId);
        return ResponseEntity.ok(response);
    }
    
    /**
     * Get bookings for a specific ride (driver view)
     */
    @GetMapping("/ride/{rideId}")
    public ResponseEntity<List<RideBookingResponse>> getRideBookings(
            @PathVariable UUID rideId,
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.debug("Getting bookings for ride: {} by driver: {}", rideId, driverId);
        
        List<RideBookingResponse> bookings = bookingService.getRideBookings(rideId, driverId);
        return ResponseEntity.ok(bookings);
    }
    
    /**
     * Get rider's bookings
     */
    @GetMapping("/my-bookings")
    public ResponseEntity<List<RideBookingResponse>> getMyBookings(
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.debug("Getting bookings for rider: {}", riderId);
        
        List<RideBookingResponse> bookings = bookingService.getRiderBookings(riderId);
        return ResponseEntity.ok(bookings);
    }
    
    /**
     * Get active bookings for rider (CONFIRMED or PICKED_UP status)
     */
    @GetMapping("/active-bookings")
    public ResponseEntity<List<RideBookingResponse>> getActiveBookings(
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.debug("Getting active bookings for rider: {}", riderId);
        
        List<RideBookingResponse> activeBookings = bookingService.getActiveBookings(riderId);
        return ResponseEntity.ok(activeBookings);
    }
    
    /**
     * Get booking history for rider with pagination
     */
    @GetMapping("/history")
    public ResponseEntity<List<RideBookingResponse>> getBookingHistory(
            @RequestParam(defaultValue = "10") int limit,
            @RequestParam(defaultValue = "0") int offset,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.debug("Getting booking history for rider: {} with limit: {} and offset: {}", riderId, limit, offset);
        
        List<RideBookingResponse> bookingHistory = bookingService.getRiderBookingHistory(riderId, limit, offset);
        return ResponseEntity.ok(bookingHistory);
    }
    
    /**
     * Get pending booking requests for driver
     */
    @GetMapping("/pending")
    public ResponseEntity<List<RideBookingResponse>> getPendingBookings(
            Authentication authentication) {
        
        UUID driverId = UUID.fromString(authentication.getName());
        log.debug("Getting pending bookings for driver: {}", driverId);
        
        List<RideBookingResponse> pendingBookings = bookingService.getPendingBookingsForDriver(driverId);
        return ResponseEntity.ok(pendingBookings);
    }
    
    /**
     * Check if rider can book a specific ride
     */
    @GetMapping("/can-book/{rideId}")
    public ResponseEntity<Boolean> canBookRide(
            @PathVariable UUID rideId,
            Authentication authentication) {
        
        UUID riderId = UUID.fromString(authentication.getName());
        log.debug("Checking if rider: {} can book ride: {}", riderId, rideId);
        
        boolean canBook = bookingService.canBookRide(riderId, rideId);
        return ResponseEntity.ok(canBook);
    }
}