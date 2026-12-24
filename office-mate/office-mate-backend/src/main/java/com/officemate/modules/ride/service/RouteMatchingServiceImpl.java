package com.officemate.modules.ride.service;

import com.officemate.modules.profile.entity.DriverProfile;
import com.officemate.modules.profile.entity.RiderProfile;
import com.officemate.modules.profile.model.RoutePreference;
import com.officemate.modules.profile.repository.DriverProfileRepository;
import com.officemate.modules.profile.repository.RiderProfileRepository;
import com.officemate.modules.profile.service.RoutePreferencesService;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.repository.FavoriteDriverRepository;
import com.officemate.modules.ride.repository.RideBookingRepository;
import com.officemate.modules.ride.repository.RideRepository;
import com.officemate.shared.dto.RideSearchRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Implementation of RouteMatchingService interface.
 * Handles route matching and proximity calculations.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class RouteMatchingServiceImpl implements RouteMatchingService {
    
    private final RideRepository rideRepository;
    private final RoutePreferencesService routePreferencesService;
    private final DriverProfileRepository driverProfileRepository;
    private final RiderProfileRepository riderProfileRepository;
    private final FavoriteDriverRepository favoriteDriverRepository;
    private final RideBookingRepository rideBookingRepository;
    
    private static final double EARTH_RADIUS_KM = 6371.0;
    private static final double MAX_DETOUR_KM = 0.5;
    
    @Override
    public List<Ride> findMatchingRides(RideSearchRequest searchRequest, UUID riderId) {
        log.debug("Finding matching rides for rider: {}", riderId);
        
        if (!(searchRequest instanceof RideSearchRequest)) {
            log.warn("Invalid search request type for rider: {}", riderId);
            return List.of();
        }
        
        RideSearchRequest request = (RideSearchRequest) searchRequest;
        
        // Get rider profile for gender preferences
        RiderProfile riderProfile = riderProfileRepository.findById(riderId).orElse(null);
        if (riderProfile == null) {
            log.warn("Rider profile not found for: {}", riderId);
            return List.of();
        }
        
        // Get favorite drivers for prioritization
        List<UUID> favoriteDrivers = favoriteDriverRepository.findFavoriteDriverIds(riderId);
        log.debug("Found {} favorite drivers for rider: {}", favoriteDrivers.size(), riderId);
        
        // Use proximity search to find rides within detour distance
        List<Ride> candidateRides = rideRepository.findRidesWithinProximity(
            request.getStartLatitude(), request.getStartLongitude(),
            request.getEndLatitude(), request.getEndLongitude(),
            MAX_DETOUR_KM, LocalDateTime.now()
        );
        
        log.debug("Found {} candidate rides within proximity for rider: {}", candidateRides.size(), riderId);
        
        // Filter by time window (±2 hours from requested departure) and gender preferences
        LocalDateTime startTime = request.getDepartureTime().minusHours(2);
        LocalDateTime endTime = request.getDepartureTime().plusHours(2);
        
        List<Ride> matchingRides = candidateRides.stream()
            .filter(ride -> ride.getDepartureTime().isAfter(startTime) && 
                           ride.getDepartureTime().isBefore(endTime))
            .filter(ride -> matchesGenderPreferences(ride, riderProfile))
            .sorted(createRideComparator(favoriteDrivers, request.getDepartureTime()))
            .limit(20) // Limit to top 20 results
            .collect(Collectors.toList());
        
        // Log favorite driver prioritization results
        long favoriteRidesCount = matchingRides.stream()
            .filter(ride -> favoriteDrivers.contains(ride.getDriverId()))
            .count();
        
        log.info("Returning {} matching rides for rider: {}, including {} from favorite drivers", 
            matchingRides.size(), riderId, favoriteRidesCount);
        
        return matchingRides;
    }
    
    @Override
    public List<Ride> findMatchingRidesFromPreference(UUID riderId, String routeType) {
        log.debug("Finding matching rides from preference for rider: {}, routeType: {}", riderId, routeType);
        
        // Retrieve route preference
        RoutePreference preference = routePreferencesService.getDriverRoutePreferences(riderId, routeType);
        if (preference == null) {
            log.warn("Route preference not found for rider: {}, type: {}", riderId, routeType);
            return List.of();
        }
        
        // Create search request from preference
        RideSearchRequest searchRequest = RideSearchRequest.builder()
            .startLatitude(BigDecimal.valueOf(preference.getStartLatitude()))
            .startLongitude(BigDecimal.valueOf(preference.getStartLongitude()))
            .startAddress(preference.getStartAddress())
            .endLatitude(BigDecimal.valueOf(preference.getEndLatitude()))
            .endLongitude(BigDecimal.valueOf(preference.getEndLongitude()))
            .endAddress(preference.getEndAddress())
            .departureTime(LocalDateTime.now().plusHours(1)) // Default to 1 hour from now
            .routePreferenceId(routeType)
            .build();
        
        return findMatchingRides(searchRequest, riderId);
    }
    
    @Override
    public List<Ride> suggestRidesForUser(UUID userId) {
        log.debug("Suggesting rides for user: {}", userId);
        // TODO: Implement ride suggestions based on user history and preferences
        return List.of();
    }
    
    @Override
    public boolean isValidBookingForRide(Ride ride, BigDecimal pickupLat, BigDecimal pickupLon,
                                        BigDecimal dropoffLat, BigDecimal dropoffLon, UUID riderId) {
        // Check detour distances
        BigDecimal pickupDetour = calculateDetourDistance(ride, pickupLat, pickupLon, 
            ride.getStartLatitude(), ride.getStartLongitude());
        BigDecimal dropoffDetour = calculateDetourDistance(ride, ride.getEndLatitude(), ride.getEndLongitude(),
            dropoffLat, dropoffLon);
        
        double maxDetour = ride.getMaxDetourKm().doubleValue();
        
        return pickupDetour.doubleValue() <= maxDetour && dropoffDetour.doubleValue() <= maxDetour;
    }
    
    @Override
    public BigDecimal calculateDetourDistance(Ride ride, BigDecimal fromLat, BigDecimal fromLon,
                                             BigDecimal toLat, BigDecimal toLon) {
        double distance = calculateDistance(
            fromLat.doubleValue(), fromLon.doubleValue(),
            toLat.doubleValue(), toLon.doubleValue()
        );
        return BigDecimal.valueOf(distance);
    }
    
    @Override
    public boolean matchesGenderPreferences(Ride ride, Object riderProfile) {
        log.debug("Checking gender preferences for ride: {}", ride.getRideId());
        
        if (!(riderProfile instanceof RiderProfile)) {
            return true; // Default to allow if profile type is unknown
        }
        
        RiderProfile rider = (RiderProfile) riderProfile;
        
        return checkGenderCompatibility(ride.getDriverId(), rider.getRiderId());
    }
    
    @Override
    public boolean checkGenderCompatibility(UUID driverId, UUID riderId) {
        log.debug("Checking gender compatibility between driver: {} and rider: {}", driverId, riderId);
        
        try {
            // Get rider profile to check their gender preferences
            RiderProfile riderProfile = riderProfileRepository.findById(riderId).orElse(null);
            
            if (riderProfile == null) {
                log.debug("No rider profile found for: {}, allowing match", riderId);
                return true; // Allow if no rider profile (no restrictions)
            }
            
            // Get driver profile for checking both rider and driver preferences
            DriverProfile driverProfile = driverProfileRepository.findByIdWithUserProfile(driverId).orElse(null);
            if (driverProfile == null || driverProfile.getUserProfile() == null) {
                log.warn("Driver profile or user profile not found for driver: {}", driverId);
                return false; // Cannot match without driver profile
            }
            
            String driverGender = driverProfile.getUserProfile().getGender();
            String riderGender = riderProfile.getUserProfile() != null ? riderProfile.getUserProfile().getGender() : null;
            
            log.debug("Driver gender: {}, Rider gender: {}", driverGender, riderGender);
            
            // Check rider's gender preference for drivers
            if (riderProfile.hasGenderPreference()) {
                String riderGenderPref = riderProfile.getGenderPreference().toString();
                log.debug("Rider has gender preference: {}", riderGenderPref);
                
                // Check if rider prefers female drivers only
                if ("FEMALE_ONLY".equals(riderGenderPref) && !"FEMALE".equals(driverGender)) {
                    log.debug("Rider prefers female drivers only, but driver is: {}", driverGender);
                    return false;
                }
                
                // Check male rider preferences for female passengers
                if ("MALE".equals(riderGender)) {
                    if ("MALE_SINGLE_FEMALE".equals(riderGenderPref) || "MALE_ALL_FEMALE".equals(riderGenderPref)) {
                        // These preferences are about other passengers, not the driver
                        // For now, we don't enforce passenger composition in search
                        log.debug("Male rider has passenger preference: {}, not enforced in search", riderGenderPref);
                    }
                }
            }
            
            // Check driver's gender preference for riders
            if (driverProfile.hasGenderPreference()) {
                String driverGenderPref = driverProfile.getGenderPreference().toString();
                log.debug("Driver has gender preference: {}", driverGenderPref);
                
                // Check if driver prefers female riders only
                if ("FEMALE_RIDERS_ONLY".equals(driverGenderPref) && !"FEMALE".equals(riderGender)) {
                    log.debug("Driver prefers female riders only, but rider is: {}", riderGender);
                    return false;
                }
                
                // Check "one female rider maximum" preference
                if ("ONE_FEMALE_MAXIMUM".equals(driverGenderPref) && "FEMALE".equals(riderGender)) {
                    log.debug("Driver has ONE_FEMALE_MAXIMUM preference and rider is female - allowing in search, will validate during booking");
                    // Allow in search results - the actual validation will happen during booking
                    // when we can check against a specific ride
                }
            }
            
            log.debug("Gender compatibility check passed for driver: {} and rider: {}", driverId, riderId);
            return true; // Compatible if no restrictions apply
        } catch (Exception e) {
            log.error("Error checking gender compatibility for driver: {} and rider: {}", driverId, riderId, e);
            return false; // Default to not compatible on error
        }
    }
    
    @Override
    public boolean checkGenderCompatibilityForBooking(Ride ride, UUID riderId) {
        log.debug("Checking gender compatibility for booking - ride: {}, rider: {}", ride.getRideId(), riderId);
        
        try {
            // First check basic gender compatibility
            if (!checkGenderCompatibility(ride.getDriverId(), riderId)) {
                log.debug("Basic gender compatibility failed for ride: {} and rider: {}", ride.getRideId(), riderId);
                return false;
            }
            
            // Get rider profile to check gender
            RiderProfile riderProfile = riderProfileRepository.findById(riderId).orElse(null);
            if (riderProfile == null || riderProfile.getUserProfile() == null) {
                log.debug("No rider profile found for: {}, allowing booking", riderId);
                return true; // Allow if no rider profile
            }
            
            String riderGender = riderProfile.getUserProfile().getGender();
            
            // Get driver profile to check ONE_FEMALE_MAXIMUM preference
            DriverProfile driverProfile = driverProfileRepository.findByIdWithUserProfile(ride.getDriverId()).orElse(null);
            if (driverProfile == null || !driverProfile.hasGenderPreference()) {
                log.debug("No driver profile or gender preference, allowing booking");
                return true; // No restrictions
            }
            
            // Check ONE_FEMALE_MAXIMUM preference specifically
            if ("ONE_FEMALE_MAXIMUM".equals(driverProfile.getGenderPreference().toString()) && "FEMALE".equals(riderGender)) {
                // Check if there's already a confirmed female booking for this ride
                long existingFemaleBookings = rideBookingRepository.countConfirmedFemaleBookingsByRide(ride.getRideId());
                
                if (existingFemaleBookings >= 1) {
                    log.debug("Driver has ONE_FEMALE_MAXIMUM preference and there are already {} female bookings", existingFemaleBookings);
                    return false;
                }
                
                log.debug("Driver has ONE_FEMALE_MAXIMUM preference but no existing female bookings, allowing");
            }
            
            return true;
        } catch (Exception e) {
            log.error("Error checking gender compatibility for booking - ride: {}, rider: {}", ride.getRideId(), riderId, e);
            return false; // Default to not compatible on error
        }
    }
    
    @Override
    public double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
        // Haversine formula implementation
        double lat1Rad = Math.toRadians(lat1);
        double lon1Rad = Math.toRadians(lon1);
        double lat2Rad = Math.toRadians(lat2);
        double lon2Rad = Math.toRadians(lon2);
        
        double deltaLat = lat2Rad - lat1Rad;
        double deltaLon = lon2Rad - lon1Rad;
        
        double a = Math.sin(deltaLat / 2) * Math.sin(deltaLat / 2) +
                   Math.cos(lat1Rad) * Math.cos(lat2Rad) *
                   Math.sin(deltaLon / 2) * Math.sin(deltaLon / 2);
        
        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        
        return EARTH_RADIUS_KM * c;
    }
    
    @Override
    public boolean isWithinProximity(BigDecimal lat1, BigDecimal lon1, 
                                    BigDecimal lat2, BigDecimal lon2, double maxDistanceKm) {
        double distance = calculateDistance(
            lat1.doubleValue(), lon1.doubleValue(),
            lat2.doubleValue(), lon2.doubleValue()
        );
        return distance <= maxDistanceKm;
    }
    
    @Override
    public boolean isFavoriteDriver(UUID riderId, UUID driverId) {
        log.debug("Checking if driver {} is favorite for rider: {}", driverId, riderId);
        return favoriteDriverRepository.existsByRiderIdAndDriverId(riderId, driverId);
    }
    
    @Override
    public List<UUID> getFavoriteDriverIds(UUID riderId) {
        log.debug("Getting favorite driver IDs for rider: {}", riderId);
        return favoriteDriverRepository.findFavoriteDriverIds(riderId);
    }
    
    @Override
    public List<Ride> searchRidesWithFavoritePrioritization(RideSearchRequest searchRequest, UUID riderId) {
        log.info("Searching rides with favorite prioritization for rider: {}", riderId);
        
        // Use the existing findMatchingRides method which already includes favorite prioritization
        List<Ride> matchingRides = findMatchingRides(searchRequest, riderId);
        
        // Log the prioritization results
        List<UUID> favoriteDrivers = getFavoriteDriverIds(riderId);
        long favoriteRidesCount = matchingRides.stream()
            .filter(ride -> favoriteDrivers.contains(ride.getDriverId()))
            .count();
        
        log.info("Search completed for rider: {}. Found {} total rides, {} from favorite drivers", 
            riderId, matchingRides.size(), favoriteRidesCount);
        
        if (favoriteRidesCount > 0) {
            log.debug("Favorite drivers found in results: {}", 
                matchingRides.stream()
                    .filter(ride -> favoriteDrivers.contains(ride.getDriverId()))
                    .map(ride -> ride.getDriverId())
                    .collect(Collectors.toList()));
        }
        
        return matchingRides;
    }
    
    // Helper methods
    
    private Comparator<Ride> createRideComparator(List<UUID> favoriteDrivers, LocalDateTime requestedDepartureTime) {
        return (ride1, ride2) -> {
            // 1. Prioritize favorite drivers (highest priority)
            boolean ride1IsFavorite = favoriteDrivers.contains(ride1.getDriverId());
            boolean ride2IsFavorite = favoriteDrivers.contains(ride2.getDriverId());
            
            if (ride1IsFavorite && !ride2IsFavorite) {
                log.debug("Prioritizing ride {} from favorite driver over ride {}", 
                    ride1.getRideId(), ride2.getRideId());
                return -1;
            }
            if (!ride1IsFavorite && ride2IsFavorite) {
                log.debug("Prioritizing ride {} from favorite driver over ride {}", 
                    ride2.getRideId(), ride1.getRideId());
                return 1;
            }
            
            // 2. Prioritize by departure time proximity (secondary priority)
            long ride1TimeDiff = Math.abs(java.time.Duration.between(requestedDepartureTime, ride1.getDepartureTime()).toMinutes());
            long ride2TimeDiff = Math.abs(java.time.Duration.between(requestedDepartureTime, ride2.getDepartureTime()).toMinutes());
            
            int timeComparison = Long.compare(ride1TimeDiff, ride2TimeDiff);
            if (timeComparison != 0) return timeComparison;
            
            // 3. Prioritize by available seats (more seats = better, tertiary priority)
            return Integer.compare(ride2.getAvailableSeats(), ride1.getAvailableSeats());
        };
    }
}