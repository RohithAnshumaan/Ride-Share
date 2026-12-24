package com.officemate.modules.ride.service;

import com.officemate.modules.profile.model.RoutePreference;
import com.officemate.modules.profile.service.RoutePreferencesService;
import com.officemate.modules.profile.service.UserProfileService;
import com.officemate.modules.ride.dto.RideBookingResponse;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.entity.RideBooking;
import com.officemate.modules.ride.enums.BookingStatus;
import com.officemate.modules.ride.exception.RideException;
import com.officemate.modules.ride.repository.RideBookingRepository;
import com.officemate.modules.ride.repository.RideRepository;
import com.officemate.modules.wallet.service.WalletService;
import com.officemate.modules.wallet.service.WalletOperationsService;
import com.officemate.shared.dto.RideBookingRequest;
import com.officemate.shared.dto.WalletOperationRequest;
import com.officemate.shared.dto.WalletResponse;
import com.officemate.shared.service.AuditService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Implementation of BookingService interface.
 * Handles ride booking creation, approval/rejection workflow, and cancellation processing.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class BookingServiceImpl implements BookingService {
    
    private final RideBookingRepository rideBookingRepository;
    private final RideRepository rideRepository;
    private final RouteMatchingService routeMatchingService;
    private final FareCalculationService fareCalculationService;
    private final WalletService walletService;
    private final WalletOperationsService walletOperationsService;
    private final UserProfileService userProfileService;
    private final RoutePreferencesService routePreferencesService;
    private final RideValidationService rideValidationService;
    private final AuditService auditService;
    
    @Override
    @Transactional
    public RideBookingResponse createBooking(RideBookingRequest request, UUID riderId) {
        log.info("Creating booking for rider: {} on ride: {}", riderId, request.getRideId());
        
        // Validate the booking request
        rideValidationService.validateBookingRequest(request, riderId);
        
        // Fetch the ride
        Ride ride = rideRepository.findByIdWithBookings(request.getRideId())
            .orElseThrow(() -> new RideException.RideNotFound(request.getRideId().toString()));
        
        // Check if rider can book this ride
        if (!canBookRide(riderId, request.getRideId())) {
            throw new RideException.RideNotBookable("Rider cannot book this ride due to preferences or constraints");
        }
        
        // Validate detour distances
        rideValidationService.validateDetourDistance(
            ride, 
            request.getPickupLatitude(), request.getPickupLongitude(),
            request.getDropoffLatitude(), request.getDropoffLongitude()
        );
        
        // Calculate detour distances
        BigDecimal pickupDetour = routeMatchingService.calculateDetourDistance(
            ride, 
            request.getPickupLatitude(), request.getPickupLongitude(),
            ride.getStartLatitude(), ride.getStartLongitude()
        );
        
        BigDecimal dropoffDetour = routeMatchingService.calculateDetourDistance(
            ride,
            ride.getEndLatitude(), ride.getEndLongitude(),
            request.getDropoffLatitude(), request.getDropoffLongitude()
        );
        
        BigDecimal totalDetour = pickupDetour.add(dropoffDetour);
        
        // Calculate fare including detour charges
        BigDecimal fareAmount = fareCalculationService.calculateBookingFare(
            ride.getBaseFare(), totalDetour
        );
        
        // Create booking entity
        RideBooking booking = RideBooking.builder()
            .ride(ride)
            .riderId(riderId)
            .pickupLatitude(request.getPickupLatitude())
            .pickupLongitude(request.getPickupLongitude())
            .pickupAddress(request.getPickupAddress())
            .dropoffLatitude(request.getDropoffLatitude())
            .dropoffLongitude(request.getDropoffLongitude())
            .dropoffAddress(request.getDropoffAddress())
            .status(BookingStatus.PENDING)
            .fareAmount(fareAmount)
            .pickupDetourKm(pickupDetour)
            .dropoffDetourKm(dropoffDetour)
            .totalDetourKm(totalDetour)
            .riderNotes(request.getRiderNotes())
            .preferredSeat(request.getPreferredSeat())
            .build();
        
        // Save booking
        booking = rideBookingRepository.save(booking);
        
        // Log audit event
        auditService.logProfileChange(
            riderId, "RideBooking", booking.getBookingId().toString(),
            "status", null, "PENDING", "Booking request created"
        );
        
        log.info("Created booking with ID: {} for rider: {} on ride: {}", 
            booking.getBookingId(), riderId, request.getRideId());
        
        return convertToBookingResponse(booking);
    }
    
    @Override
    @Transactional
    public RideBookingResponse createBookingFromPreference(UUID riderId, UUID rideId) {
        log.info("Creating booking from preference for rider: {} on ride: {}", riderId, rideId);
        
        // Fetch the ride
        Ride ride = rideRepository.findById(rideId)
            .orElseThrow(() -> new RideException.RideNotFound(rideId.toString()));
        
        // Determine route type based on ride timing (simple heuristic)
        String routeType = determineRouteType(ride.getDepartureTime());
        
        // Retrieve route preference
        RoutePreference preference = routePreferencesService.getDriverRoutePreferences(riderId, routeType);
        if (preference == null) {
            throw new RideException.RideNotFound("Route preference not found for rider: " + riderId + ", type: " + routeType);
        }
        
        // Create request from preference
        RideBookingRequest request = RideBookingRequest.builder()
            .rideId(rideId)
            .pickupLatitude(BigDecimal.valueOf(preference.getStartLatitude()))
            .pickupLongitude(BigDecimal.valueOf(preference.getStartLongitude()))
            .pickupAddress(preference.getStartAddress())
            .dropoffLatitude(BigDecimal.valueOf(preference.getEndLatitude()))
            .dropoffLongitude(BigDecimal.valueOf(preference.getEndLongitude()))
            .dropoffAddress(preference.getEndAddress())
            .routePreferenceId(routeType)
            .build();
        
        return createBooking(request, riderId);
    }
    
    @Override
    @Transactional
    public RideBookingResponse confirmBooking(UUID bookingId, UUID driverId) {
        log.info("Confirming booking: {} by driver: {}", bookingId, driverId);
        
        RideBooking booking = rideBookingRepository.findByIdWithRide(bookingId)
            .orElseThrow(() -> new RideException.BookingNotFound(bookingId.toString()));
        
        // Verify driver ownership
        if (!booking.getRide().getDriverId().equals(driverId)) {
            throw new RideException.UnauthorizedRideAccess(driverId.toString(), booking.getRide().getRideId().toString());
        }
        
        // Check if booking is pending
        if (booking.getStatus() != BookingStatus.PENDING) {
            throw new RideException.BookingNotFound("Booking is not in pending status: " + booking.getStatus());
        }
        
        // Check seat availability
        if (!booking.getRide().hasAvailableSeats()) {
            throw new RideException.InsufficientSeats("No available seats in ride");
        }
        
        // Confirm booking and reserve seat
        booking.confirm();
        booking.getRide().reserveSeat();
        
        booking = rideBookingRepository.save(booking);
        
        // Log audit event
        auditService.logProfileChange(
            driverId, "RideBooking", bookingId.toString(),
            "status", "PENDING", "CONFIRMED", "Booking confirmed by driver"
        );
        
        log.info("Confirmed booking: {} by driver: {}", bookingId, driverId);
        
        return convertToBookingResponse(booking);
    }
    
    @Override
    @Transactional
    public RideBookingResponse rejectBooking(UUID bookingId, UUID driverId, String reason) {
        log.info("Rejecting booking: {} by driver: {}", bookingId, driverId);
        
        RideBooking booking = rideBookingRepository.findByIdWithRide(bookingId)
            .orElseThrow(() -> new RideException.BookingNotFound(bookingId.toString()));
        
        // Verify driver ownership
        if (!booking.getRide().getDriverId().equals(driverId)) {
            throw new RideException.UnauthorizedRideAccess(driverId.toString(), booking.getRide().getRideId().toString());
        }
        
        // Check if booking is pending
        if (booking.getStatus() != BookingStatus.PENDING) {
            throw new RideException.BookingNotFound("Booking is not in pending status: " + booking.getStatus());
        }
        
        // Reject booking
        booking.reject(reason);
        
        booking = rideBookingRepository.save(booking);
        
        // Log audit event
        auditService.logProfileChange(
            driverId, "RideBooking", bookingId.toString(),
            "status", "PENDING", "REJECTED", "Booking rejected: " + reason
        );
        
        log.info("Rejected booking: {} by driver: {}", bookingId, driverId);
        
        return convertToBookingResponse(booking);
    }
    
    @Override
    @Transactional
    public RideBookingResponse cancelBooking(UUID bookingId, UUID riderId, String reason) {
        log.info("Cancelling booking: {} by rider: {}", bookingId, riderId);
        
        RideBooking booking = rideBookingRepository.findByIdWithRide(bookingId)
            .orElseThrow(() -> new RideException.BookingNotFound(bookingId.toString()));
        
        // Verify rider ownership
        if (!booking.getRiderId().equals(riderId)) {
            throw new RideException.UnauthorizedRideAccess(riderId.toString(), bookingId.toString());
        }
        
        // Check if booking can be cancelled
        if (!booking.canBeCancelled()) {
            throw new RideException.CancellationNotAllowed("Booking cannot be cancelled in current status: " + booking.getStatus());
        }
        
        // Calculate cancellation fee
        BigDecimal cancellationFee = calculateCancellationFee(booking);
        
        // Process cancellation fee if applicable
        if (cancellationFee.compareTo(BigDecimal.ZERO) > 0) {
            try {
                // Create wallet operation request for cancellation fee
                WalletOperationRequest walletRequest = WalletOperationRequest.builder()
                    .amount(cancellationFee)
                    .description("Cancellation fee for booking " + bookingId)
                    .build();
                
                // Deduct cancellation fee from rider's wallet
                walletOperationsService.withdrawFunds(riderId, walletRequest);
                
                log.info("Cancellation fee of {} charged to rider: {}", cancellationFee, riderId);
            } catch (Exception e) {
                log.error("Failed to charge cancellation fee for rider: {}, booking: {}", riderId, bookingId, e);
                throw new RideException.CancellationNotAllowed("Failed to process cancellation fee: " + e.getMessage());
            }
        }
        
        // Release seat if booking was confirmed
        if (booking.getStatus() == BookingStatus.CONFIRMED) {
            booking.getRide().releaseSeat();
        }
        
        // Cancel booking
        booking.cancel(riderId, reason);
        
        booking = rideBookingRepository.save(booking);
        
        // Log audit event
        auditService.logProfileChange(
            riderId, "RideBooking", bookingId.toString(),
            "status", booking.getStatus().toString(), "CANCELLED", "Booking cancelled: " + reason
        );
        
        // TODO: Notify driver of cancellation (would integrate with notification service)
        log.info("Driver notification needed for ride: {} - booking cancelled by rider", booking.getRide().getRideId());
        
        log.info("Cancelled booking: {} by rider: {} with fee: {}", bookingId, riderId, cancellationFee);
        
        return convertToBookingResponse(booking);
    }
    
    @Override
    @Transactional
    public RideBookingResponse markPickedUp(UUID bookingId, UUID driverId) {
        log.info("Marking booking as picked up: {} by driver: {}", bookingId, driverId);
        
        RideBooking booking = rideBookingRepository.findByIdWithRide(bookingId)
            .orElseThrow(() -> new RideException.BookingNotFound(bookingId.toString()));
        
        // Verify driver ownership
        if (!booking.getRide().getDriverId().equals(driverId)) {
            throw new RideException.UnauthorizedRideAccess(driverId.toString(), booking.getRide().getRideId().toString());
        }
        
        // Mark as picked up
        booking.markPickedUp();
        
        booking = rideBookingRepository.save(booking);
        
        // Log audit event
        auditService.logProfileChange(
            driverId, "RideBooking", bookingId.toString(),
            "status", "CONFIRMED", "PICKED_UP", "Rider picked up"
        );
        
        log.info("Marked booking as picked up: {} by driver: {}", bookingId, driverId);
        
        return convertToBookingResponse(booking);
    }
    
    @Override
    @Transactional
    public RideBookingResponse markDroppedOff(UUID bookingId, UUID driverId) {
        log.info("Marking booking as dropped off: {} by driver: {}", bookingId, driverId);
        
        RideBooking booking = rideBookingRepository.findByIdWithRide(bookingId)
            .orElseThrow(() -> new RideException.BookingNotFound(bookingId.toString()));
        
        // Verify driver ownership
        if (!booking.getRide().getDriverId().equals(driverId)) {
            throw new RideException.UnauthorizedRideAccess(driverId.toString(), booking.getRide().getRideId().toString());
        }
        
        // Mark as dropped off
        booking.markDroppedOff();
        
        booking = rideBookingRepository.save(booking);
        
        // Log audit event
        auditService.logProfileChange(
            driverId, "RideBooking", bookingId.toString(),
            "status", "PICKED_UP", "DROPPED_OFF", "Rider dropped off"
        );
        
        log.info("Marked booking as dropped off: {} by driver: {}", bookingId, driverId);
        
        return convertToBookingResponse(booking);
    }
    
    @Override
    @Transactional
    public RideBookingResponse markNoShow(UUID bookingId, UUID driverId) {
        log.info("Marking booking as no-show: {} by driver: {}", bookingId, driverId);
        
        RideBooking booking = rideBookingRepository.findByIdWithRide(bookingId)
            .orElseThrow(() -> new RideException.BookingNotFound(bookingId.toString()));
        
        // Verify driver ownership
        if (!booking.getRide().getDriverId().equals(driverId)) {
            throw new RideException.UnauthorizedRideAccess(driverId.toString(), booking.getRide().getRideId().toString());
        }
        
        // Mark as no-show and release seat
        booking.setStatus(BookingStatus.NO_SHOW);
        booking.getRide().releaseSeat();
        
        booking = rideBookingRepository.save(booking);
        
        // Log audit event
        auditService.logProfileChange(
            driverId, "RideBooking", bookingId.toString(),
            "status", "CONFIRMED", "NO_SHOW", "Rider no-show"
        );
        
        log.info("Marked booking as no-show: {} by driver: {}", bookingId, driverId);
        
        return convertToBookingResponse(booking);
    }
    
    @Override
    @Transactional(readOnly = true)
    public List<RideBookingResponse> getRideBookings(UUID rideId, UUID driverId) {
        log.debug("Retrieving bookings for ride: {} by driver: {}", rideId, driverId);
        
        // Verify ride exists and driver ownership
        Ride ride = rideRepository.findById(rideId)
            .orElseThrow(() -> new RideException.RideNotFound(rideId.toString()));
        
        if (!ride.getDriverId().equals(driverId)) {
            throw new RideException.UnauthorizedRideAccess(driverId.toString(), rideId.toString());
        }
        
        List<RideBooking> bookings = rideBookingRepository.findByRideRideIdOrderByCreatedAtDesc(rideId);
        
        return bookings.stream()
            .map(this::convertToBookingResponse)
            .collect(Collectors.toList());
    }
    
    @Override
    @Transactional(readOnly = true)
    public List<RideBookingResponse> getRiderBookings(UUID riderId) {
        log.debug("Retrieving bookings for rider: {}", riderId);
        
        List<RideBooking> bookings = rideBookingRepository.findByRiderIdOrderByCreatedAtDesc(riderId);
        
        return bookings.stream()
            .map(this::convertToBookingResponse)
            .collect(Collectors.toList());
    }
    
    @Override
    @Transactional(readOnly = true)
    public List<RideBookingResponse> getActiveBookings(UUID riderId) {
        log.debug("Retrieving active bookings for rider: {}", riderId);
        
        List<RideBooking> activeBookings = rideBookingRepository.findActiveBookingsByRider(riderId);
        
        return activeBookings.stream()
            .map(this::convertToBookingResponse)
            .collect(Collectors.toList());
    }
    
    @Override
    @Transactional(readOnly = true)
    public List<RideBookingResponse> getRiderBookingHistory(UUID riderId, int limit, int offset) {
        log.debug("Retrieving booking history for rider: {} with limit: {} and offset: {}", riderId, limit, offset);
        
        // For now, we'll use the existing method and apply pagination in memory
        // In a production system, you'd want to implement proper database pagination
        List<RideBooking> allBookings = rideBookingRepository.findByRiderIdOrderByCreatedAtDesc(riderId);
        
        // Apply pagination
        List<RideBooking> paginatedBookings = allBookings.stream()
            .skip(offset)
            .limit(limit)
            .collect(Collectors.toList());
        
        return paginatedBookings.stream()
            .map(this::convertToBookingResponse)
            .collect(Collectors.toList());
    }
    
    @Override
    @Transactional(readOnly = true)
    public List<RideBookingResponse> getPendingBookingsForDriver(UUID driverId) {
        log.debug("Retrieving pending bookings for driver: {}", driverId);
        
        List<RideBooking> pendingBookings = rideBookingRepository.findPendingBookingsForDriver(driverId);
        
        return pendingBookings.stream()
            .map(this::convertToBookingResponse)
            .collect(Collectors.toList());
    }
    
    @Override
    @Transactional(readOnly = true)
    public boolean canBookRide(UUID riderId, UUID rideId) {
        log.debug("Checking if rider: {} can book ride: {}", riderId, rideId);
        
        // Fetch ride
        Ride ride = rideRepository.findById(rideId)
            .orElseThrow(() -> new RideException.RideNotFound(rideId.toString()));
        
        // Check if ride is bookable
        if (!ride.isBookable()) {
            return false;
        }
        
        // Check if rider already has a booking for this ride
        if (rideBookingRepository.existsByRideRideIdAndRiderId(rideId, riderId)) {
            return false;
        }
        
        // Check gender preferences using RouteMatchingService
        return routeMatchingService.checkGenderCompatibility(ride.getDriverId(), riderId);
    }
    
    @Override
    public BigDecimal calculateCancellationFee(RideBooking booking) {
        if (booking.getRide() == null || booking.getRide().getDepartureTime() == null) {
            return BigDecimal.ZERO;
        }
        
        LocalDateTime now = LocalDateTime.now();
        LocalDateTime departureTime = booking.getRide().getDepartureTime();
        
        // If departure time has passed, no fee
        if (now.isAfter(departureTime)) {
            return BigDecimal.ZERO;
        }
        
        long minutesBeforeDeparture = Duration.between(now, departureTime).toMinutes();
        BigDecimal fareAmount = booking.getFareAmount();
        
        if (minutesBeforeDeparture > 120) { // More than 2 hours
            return fareAmount.multiply(BigDecimal.valueOf(0.20)); // 20%
        } else if (minutesBeforeDeparture > 30) { // Between 30 minutes and 2 hours
            return fareAmount.multiply(BigDecimal.valueOf(0.50)); // 50%
        } else { // Less than 30 minutes
            return fareAmount; // 100%
        }
    }
    
    // Helper methods
    
    private String determineRouteType(LocalDateTime departureTime) {
        int hour = departureTime.getHour();
        // Simple heuristic: morning hours (6-12) = HOME_TO_WORK, evening hours (15-21) = WORK_TO_HOME
        if (hour >= 6 && hour < 12) {
            return "HOME_TO_WORK";
        } else {
            return "WORK_TO_HOME";
        }
    }
    
    private RideBookingResponse convertToBookingResponse(RideBooking booking) {
        // This is a basic conversion - in a real implementation, you'd fetch rider details, etc.
        return RideBookingResponse.builder()
            .bookingId(booking.getBookingId())
            .rideId(booking.getRide().getRideId())
            .riderId(booking.getRiderId())
            .pickupLatitude(booking.getPickupLatitude())
            .pickupLongitude(booking.getPickupLongitude())
            .pickupAddress(booking.getPickupAddress())
            .dropoffLatitude(booking.getDropoffLatitude())
            .dropoffLongitude(booking.getDropoffLongitude())
            .dropoffAddress(booking.getDropoffAddress())
            .status(booking.getStatus())
            .createdAt(booking.getCreatedAt())
            .confirmedAt(booking.getConfirmedAt())
            .pickedUpAt(booking.getPickedUpAt())
            .droppedOffAt(booking.getDroppedOffAt())
            .updatedAt(booking.getUpdatedAt())
            .fareAmount(booking.getFareAmount())
            .pickupDetourKm(booking.getPickupDetourKm())
            .dropoffDetourKm(booking.getDropoffDetourKm())
            .totalDetourKm(booking.getTotalDetourKm())
            .riderNotes(booking.getRiderNotes())
            .preferredSeat(booking.getPreferredSeat())
            .cancellationReason(booking.getCancellationReason())
            .cancelledAt(booking.getCancelledAt())
            .cancelledBy(booking.getCancelledBy())
            .rideDepartureTime(booking.getRide().getDepartureTime())
            .rideStartAddress(booking.getRide().getStartAddress())
            .rideEndAddress(booking.getRide().getEndAddress())
            .isActive(booking.isActive())
            .isCompleted(booking.isCompleted())
            .canBeCancelled(booking.canBeCancelled())
            .cancellationFee(calculateCancellationFee(booking))
            .build();
    }
}