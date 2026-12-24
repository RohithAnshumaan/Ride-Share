package com.officemate.modules.ride.service;

import com.officemate.modules.profile.model.RoutePreference;
import com.officemate.modules.profile.service.DriverProfileService;
import com.officemate.modules.profile.service.RoutePreferencesService;
import com.officemate.modules.profile.service.UserProfileService;
import com.officemate.modules.ride.dto.RideOfferRequest;
import com.officemate.modules.ride.dto.RideResponse;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.modules.ride.exception.RideException;
import com.officemate.modules.ride.repository.RideRepository;
import com.officemate.shared.service.AuditService;
import com.officemate.shared.service.CancellationTrackingService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Implementation of RideService interface.
 * Handles ride creation, lifecycle management, and retrieval operations.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class RideServiceImpl implements RideService {

    private final RideRepository rideRepository;
    private final RoutePreferencesService routePreferencesService;
    private final DriverProfileService driverProfileService;
    private final FareCalculationService fareCalculationService;
    private final RideValidationService rideValidationService;
    private final CancellationTrackingService cancellationTrackingService;
    private final AuditService auditService;
    private final FavoriteDriverService favoriteDriverService;
    private final com.officemate.modules.wallet.service.WalletOperationsService walletOperationsService;

    @Override
    @Transactional
    public RideResponse createRideOffer(RideOfferRequest request, UUID driverId) {
        log.info("Creating ride offer for driver: {}", driverId);

        // Validate driver permissions
        rideValidationService.validateRideCreationPermissions(driverId);

        // Validate the request
        rideValidationService.validateRideOffer(request, driverId);

        // Check for conflicting rides
        if (rideValidationService.hasConflictingRides(driverId, request.getDepartureTime(), null)) {
            throw new RideException.ConflictingRide("Driver has conflicting rides at the requested time");
        }

        // Calculate base fare
        BigDecimal distance = calculateDistance(
            request.getStartLatitude(), request.getStartLongitude(),
            request.getEndLatitude(), request.getEndLongitude()
        );
        BigDecimal baseFare = fareCalculationService.calculateBaseFare(distance, request.getDepartureTime());

        // Create ride entity
        Ride ride = Ride.builder()
            .driverId(driverId)
            .startLatitude(request.getStartLatitude())
            .startLongitude(request.getStartLongitude())
            .startAddress(request.getStartAddress())
            .endLatitude(request.getEndLatitude())
            .endLongitude(request.getEndLongitude())
            .endAddress(request.getEndAddress())
            .departureTime(request.getDepartureTime())
            .availableSeats(request.getAvailableSeats())
            .totalSeats(request.getAvailableSeats())
            .maxDetourKm(request.getMaxDetourKm())
            .status(RideStatus.SCHEDULED)
            .baseFare(baseFare)
            .estimatedDistanceKm(distance)
            .estimatedDurationMinutes(calculateEstimatedDuration(distance))
            .notes(request.getNotes())
            .build();

        // Save ride
        ride = rideRepository.save(ride);

        // Log audit event
        auditService.logProfileChange(
            driverId, "Ride", ride.getRideId().toString(),
            "status", null, "SCHEDULED", "Ride offer created"
        );

        log.info("Created ride offer with ID: {} for driver: {}", ride.getRideId(), driverId);

        return convertToRideResponse(ride);
    }

    @Override
    @Transactional
    public RideResponse createRideFromPreference(UUID driverId, String routeType, LocalDateTime departureTime) {
        log.info("Creating ride from preference for driver: {}, routeType: {}", driverId, routeType);

        // Retrieve route preference
        RoutePreference preference = routePreferencesService.getDriverRoutePreferences(driverId, routeType);
        if (preference == null) {
            throw new RideException.RideNotFound("Route preference not found for driver: " + driverId + ", type: " + routeType);
        }

        // Get driver profile for default seat capacity
        var driverProfile = driverProfileService.getDriverProfile(driverId);
        int defaultSeats = Math.max(1, driverProfile.getVehicleCapacity() - 1); // Vehicle capacity minus driver seat

        // Create request from preference
        RideOfferRequest request = RideOfferRequest.builder()
            .startLatitude(BigDecimal.valueOf(preference.getStartLatitude()))
            .startLongitude(BigDecimal.valueOf(preference.getStartLongitude()))
            .startAddress(preference.getStartAddress())
            .endLatitude(BigDecimal.valueOf(preference.getEndLatitude()))
            .endLongitude(BigDecimal.valueOf(preference.getEndLongitude()))
            .endAddress(preference.getEndAddress())
            .departureTime(departureTime)
            .availableSeats(defaultSeats)
            .maxDetourKm(BigDecimal.valueOf(0.5)) // Default max detour
            .routePreferenceId(routeType)
            .build();

        return createRideOffer(request, driverId);
    }

    @Override
    @Transactional
    public RideResponse updateRideStatus(UUID rideId, RideStatus newStatus, UUID driverId) {
        log.info("Updating ride status for ride: {}, new status: {}", rideId, newStatus);

        Ride ride = rideRepository.findById(rideId)
            .orElseThrow(() -> new RideException.RideNotFound(rideId.toString()));

        // Verify driver ownership
        if (!ride.getDriverId().equals(driverId)) {
            throw new RideException.UnauthorizedRideAccess(driverId.toString(), rideId.toString());
        }

        // Validate status transition
        validateStatusTransition(ride.getStatus(), newStatus);

        RideStatus oldStatus = ride.getStatus();
        ride.setStatus(newStatus);

        // Set timing fields based on status
        switch (newStatus) {
            case EN_ROUTE_TO_PICKUP:
                // Only set start time if it hasn't been set yet (for first pickup)
                if (ride.getActualStartTime() == null) {
                    ride.setActualStartTime(LocalDateTime.now());
                }
                break;
            case COMPLETED:
                ride.setActualEndTime(LocalDateTime.now());
                break;
        }

        ride = rideRepository.save(ride);

        // Log audit event
        auditService.logProfileChange(
            driverId, "Ride", rideId.toString(),
            "status", oldStatus.toString(), newStatus.toString(), "Status updated by driver"
        );

        log.info("Updated ride status for ride: {} from {} to {}", rideId, oldStatus, newStatus);

        return convertToRideResponse(ride);
    }

    @Override
    @Transactional
    public RideResponse cancelRide(UUID rideId, UUID driverId, String reason) {
        log.info("Cancelling ride: {} by driver: {}", rideId, driverId);

        Ride ride = rideRepository.findByIdWithBookings(rideId)
            .orElseThrow(() -> new RideException.RideNotFound(rideId.toString()));

        // Verify driver ownership
        if (!ride.getDriverId().equals(driverId)) {
            throw new RideException.UnauthorizedRideAccess(driverId.toString(), rideId.toString());
        }

        // Check if ride can be cancelled
        if (!ride.canBeCancelled()) {
            throw new RideException.CancellationNotAllowed("Ride cannot be cancelled in current status: " + ride.getStatus());
        }

        // Calculate timing and affected riders
        long minutesBeforeRide = java.time.Duration.between(LocalDateTime.now(), ride.getDepartureTime()).toMinutes();
        int affectedRiders = (int) ride.getBookings().stream()
            .filter(booking -> booking.getStatus().isActive())
            .count();

        // Calculate and process driver cancellation penalty
        BigDecimal cancellationPenalty = calculateDriverCancellationPenalty(ride, minutesBeforeRide);
        if (cancellationPenalty.compareTo(BigDecimal.ZERO) > 0) {
            processDriverCancellationPenalty(driverId, rideId, cancellationPenalty, minutesBeforeRide);
        }

        // Log driver cancellation
        cancellationTrackingService.logCancellation(
            driverId, rideId, "DRIVER", reason, (int) minutesBeforeRide, 
            String.format("Cancelled ride with %d confirmed bookings. Penalty: %s", affectedRiders, cancellationPenalty)
        );

        // Update ride status
        ride.setStatus(RideStatus.CANCELLED);
        ride.setCancellationReason(reason);
        ride.setCancelledAt(LocalDateTime.now());
        ride.setCancelledBy(driverId);

        // Cancel all active bookings
        ride.getBookings().stream()
            .filter(booking -> booking.getStatus().isActive())
            .forEach(booking -> booking.cancel(driverId, "Ride cancelled by driver: " + reason));

        ride = rideRepository.save(ride);

        // Log audit event
        auditService.logProfileChange(
            driverId, "Ride", rideId.toString(),
            "status", "SCHEDULED", "CANCELLED",
            String.format("Ride cancelled: %s. Penalty: %s", reason, cancellationPenalty)
        );

        log.info("Cancelled ride: {} with {} affected bookings and penalty: {}", rideId, affectedRiders, cancellationPenalty);

        return convertToRideResponse(ride);
    }

    @Override
    @Transactional(readOnly = true)
    public RideResponse getRideById(UUID rideId, UUID userId) {
        log.debug("Retrieving ride: {} for user: {}", rideId, userId);

        Ride ride = rideRepository.findByIdWithBookings(rideId)
            .orElseThrow(() -> new RideException.RideNotFound(rideId.toString()));

        // Check if user has access to detailed information
        boolean hasDetailedAccess = ride.getDriverId().equals(userId) ||
            ride.getBookings().stream().anyMatch(booking -> booking.getRiderId().equals(userId));

        RideResponse response = convertToRideResponse(ride);

        // Include booking details only if user has access
        if (!hasDetailedAccess) {
            response.setBookings(null);
        }

        return response;
    }

    @Override
    @Transactional(readOnly = true)
    public List<RideResponse> getDriverRides(UUID driverId, RideStatus status) {
        log.debug("Retrieving rides for driver: {}, status: {}", driverId, status);

        List<Ride> rides;
        if (status != null) {
            rides = rideRepository.findByDriverIdAndStatusOrderByDepartureTimeDesc(driverId, status);
        } else {
            rides = rideRepository.findByDriverIdOrderByDepartureTimeDesc(driverId);
        }

        return rides.stream()
            .map(this::convertToRideResponse)
            .collect(Collectors.toList());
    }

    @Override
    @Transactional(readOnly = true)
    public List<RideResponse> getActiveRides(UUID driverId) {
        log.debug("Retrieving active rides for driver: {}", driverId);

        List<Ride> activeRides = rideRepository.findActiveRidesByDriverId(driverId);

        return activeRides.stream()
            .map(this::convertToRideResponse)
            .collect(Collectors.toList());
    }

    @Override
    @Transactional(readOnly = true)
    public List<RideResponse> getUpcomingRides() {
        log.debug("Retrieving upcoming rides");

        List<Ride> upcomingRides = rideRepository.findUpcomingRides(LocalDateTime.now());

        return upcomingRides.stream()
            .map(this::convertToRideResponse)
            .collect(Collectors.toList());
    }

    // Helper methods

    private BigDecimal calculateDistance(BigDecimal lat1, BigDecimal lon1, BigDecimal lat2, BigDecimal lon2) {
        // Todo: Use external API like gmaps to calculate distance

        // Haversine formula implementation
        double earthRadius = 6371.0; // Earth radius in kilometers

        double lat1Rad = Math.toRadians(lat1.doubleValue());
        double lon1Rad = Math.toRadians(lon1.doubleValue());
        double lat2Rad = Math.toRadians(lat2.doubleValue());
        double lon2Rad = Math.toRadians(lon2.doubleValue());

        double deltaLat = lat2Rad - lat1Rad;
        double deltaLon = lon2Rad - lon1Rad;

        double a = Math.sin(deltaLat / 2) * Math.sin(deltaLat / 2) +
                   Math.cos(lat1Rad) * Math.cos(lat2Rad) *
                   Math.sin(deltaLon / 2) * Math.sin(deltaLon / 2);

        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

        return BigDecimal.valueOf(earthRadius * c);
    }

    private Integer calculateEstimatedDuration(BigDecimal distanceKm) {
        // Assume average speed of 30 km/h in city traffic
        double averageSpeedKmh = 30.0;
        double durationHours = distanceKm.doubleValue() / averageSpeedKmh;
        return (int) Math.ceil(durationHours * 60); // Convert to minutes and round up
    }

    private void validateStatusTransition(RideStatus currentStatus, RideStatus newStatus) {
        // Define valid status transitions
        boolean isValidTransition = switch (currentStatus) {
            case SCHEDULED -> newStatus == RideStatus.EN_ROUTE_TO_PICKUP || newStatus == RideStatus.CANCELLED;
            case EN_ROUTE_TO_PICKUP -> newStatus == RideStatus.ARRIVED_AT_PICKUP || newStatus == RideStatus.CANCELLED;
            case ARRIVED_AT_PICKUP -> newStatus == RideStatus.IN_PROGRESS || 
                                      newStatus == RideStatus.EN_ROUTE_TO_PICKUP || // Multi-stop: Driving to next pickup
                                      newStatus == RideStatus.CANCELLED;
            case IN_PROGRESS -> newStatus == RideStatus.COMPLETED ||
                                newStatus == RideStatus.EN_ROUTE_TO_PICKUP ||   // Multi-stop: Driving to pickup from en-route
                                newStatus == RideStatus.ARRIVED_AT_PICKUP;      // Multi-stop: Arrived at subsequent pickup
            case COMPLETED, CANCELLED -> false; // Terminal states
        };

        if (!isValidTransition) {
            throw new RideException.InvalidRideStatus(currentStatus.toString(), "transition to " + newStatus);
        }
    }

    private RideResponse convertToRideResponse(Ride ride) {
        return convertToRideResponse(ride, null);
    }

    /**
     * Converts a Ride entity to RideResponse DTO with favorite driver information.
     *
     * @param ride The ride entity to convert
     * @param riderId The ID of the rider (for favorite driver check), null if not applicable
     * @return RideResponse DTO with favorite driver information
     */
    private RideResponse convertToRideResponse(Ride ride, UUID riderId) {
        // Check if driver is favorite (only if riderId is provided)
        boolean isFavoriteDriver = false;
        if (riderId != null) {
            try {
                isFavoriteDriver = favoriteDriverService.isFavoriteDriver(riderId, ride.getDriverId());
            } catch (Exception e) {
                log.warn("Error checking favorite driver status for rider: {} and driver: {}",
                    riderId, ride.getDriverId(), e);
                // Default to false on error
            }
        }

        return RideResponse.builder()
            .rideId(ride.getRideId())
            .driverId(ride.getDriverId())
            .startLatitude(ride.getStartLatitude())
            .startLongitude(ride.getStartLongitude())
            .startAddress(ride.getStartAddress())
            .endLatitude(ride.getEndLatitude())
            .endLongitude(ride.getEndLongitude())
            .endAddress(ride.getEndAddress())
            .departureTime(ride.getDepartureTime())
            .actualStartTime(ride.getActualStartTime())
            .actualEndTime(ride.getActualEndTime())
            .createdAt(ride.getCreatedAt())
            .updatedAt(ride.getUpdatedAt())
            .availableSeats(ride.getAvailableSeats())
            .totalSeats(ride.getTotalSeats())
            .confirmedBookings((int) ride.getConfirmedBookingsCount())
            .maxDetourKm(ride.getMaxDetourKm())
            .status(ride.getStatus())
            .baseFare(ride.getBaseFare())
            .estimatedDistanceKm(ride.getEstimatedDistanceKm())
            .estimatedDurationMinutes(ride.getEstimatedDurationMinutes())
            .cancellationReason(ride.getCancellationReason())
            .cancelledAt(ride.getCancelledAt())
            .cancelledBy(ride.getCancelledBy())
            .notes(ride.getNotes())
            .isFavoriteDriver(isFavoriteDriver)
            .isBookable(ride.isBookable())
            .isActive(ride.isActive())
            .isFinished(ride.isFinished())
            .canBeCancelled(ride.canBeCancelled())
            .build();
    }

    /**
     * Converts a list of rides to RideResponse DTOs with favorite driver information.
     *
     * @param rides List of ride entities
     * @param riderId The ID of the rider (for favorite driver check)
     * @return List of RideResponse DTOs with favorite driver information
     */
    public List<RideResponse> convertToRideResponses(List<Ride> rides, UUID riderId) {
        log.debug("Converting {} rides to responses for rider: {}", rides.size(), riderId);

        return rides.stream()
            .map(ride -> convertToRideResponse(ride, riderId))
            .collect(Collectors.toList());
    }

    /**
     * Calculate driver cancellation penalty based on timing and estimated earnings.
     * Requirements 10.2, 10.3: 20% penalty if >2 hours before, 50% if <2 hours before departure.
     *
     * @param ride The ride being cancelled
     * @param minutesBeforeRide Minutes before departure time
     * @return Penalty amount to charge the driver
     */
    private BigDecimal calculateDriverCancellationPenalty(Ride ride, long minutesBeforeRide) {
        // Calculate estimated earnings from this ride
        BigDecimal estimatedEarnings = calculateEstimatedEarnings(ride);

        // If departure time has passed, no penalty
        if (minutesBeforeRide <= 0) {
            return BigDecimal.ZERO;
        }

        // Apply penalty based on timing
        if (minutesBeforeRide > 120) { // More than 2 hours
            return estimatedEarnings.multiply(BigDecimal.valueOf(0.20)); // 20%
        } else { // Less than 2 hours
            return estimatedEarnings.multiply(BigDecimal.valueOf(0.50)); // 50%
        }
    }

    /**
     * Calculate estimated earnings for a ride based on base fare and confirmed bookings.
     * 
     * @param ride The ride to calculate earnings for
     * @return Estimated earnings amount
     */
    private BigDecimal calculateEstimatedEarnings(Ride ride) {
        // Start with base fare
        BigDecimal estimatedEarnings = ride.getBaseFare();

        // Add earnings from confirmed bookings (detour charges)
        BigDecimal detourEarnings = ride.getBookings().stream()
            .filter(booking -> booking.getStatus().isActive())
            .map(booking -> {
                // Calculate detour charges for this booking
                BigDecimal totalDetour = booking.getTotalDetourKm();
                if (totalDetour != null && totalDetour.compareTo(BigDecimal.ZERO) > 0) {
                    // Detour charge: 10 Rs per 0.5km unit
                    return totalDetour.divide(BigDecimal.valueOf(0.5), 0, java.math.RoundingMode.UP)
                        .multiply(BigDecimal.valueOf(10));
                }
                return BigDecimal.ZERO;
            })
            .reduce(BigDecimal.ZERO, BigDecimal::add);

        estimatedEarnings = estimatedEarnings.add(detourEarnings);

        log.debug("Calculated estimated earnings for ride {}: base fare {} + detour earnings {} = total {}",
            ride.getRideId(), ride.getBaseFare(), detourEarnings, estimatedEarnings);

        return estimatedEarnings;
    }

    /**
     * Process driver cancellation penalty by deducting from driver's wallet.
     *
     * @param driverId The driver's ID
     * @param rideId The ride ID being cancelled
     * @param penaltyAmount The penalty amount to charge
     * @param minutesBeforeRide Minutes before departure
     */
    private void processDriverCancellationPenalty(UUID driverId, UUID rideId, BigDecimal penaltyAmount, long minutesBeforeRide) {
        try {
            // Create wallet operation request for cancellation penalty
            com.officemate.shared.dto.WalletOperationRequest walletRequest =
                com.officemate.shared.dto.WalletOperationRequest.builder()
                    .amount(penaltyAmount)
                    .description(String.format("Driver cancellation penalty for ride %s (%d minutes before departure)",
                        rideId, minutesBeforeRide))
                    .build();

            // Deduct penalty from driver's wallet
            walletOperationsService.withdrawFunds(driverId, walletRequest);

            log.info("Driver cancellation penalty of {} charged to driver: {} for ride: {}",
                penaltyAmount, driverId, rideId);

        } catch (Exception e) {
            log.error("Failed to process driver cancellation penalty for driver: {}, ride: {}, amount: {}",
                driverId, rideId, penaltyAmount, e);
            // Don't throw exception - cancellation should still proceed even if penalty fails
            // In production, this might trigger an alert for manual processing
        }
    }
}
