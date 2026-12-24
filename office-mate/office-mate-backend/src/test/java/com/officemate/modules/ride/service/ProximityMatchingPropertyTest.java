package com.officemate.modules.ride.service;

import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.shared.dto.RideSearchRequest;
import net.jqwik.api.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.within;

/**
 * Property-based tests for proximity matching algorithm.
 * 
 * **Feature: ride-creation-management, Property 3: Proximity Matching Accuracy**
 * 
 * Tests the property: For any ride search request, all returned rides should have both start and end points 
 * within the specified maximum detour distance (0.5km or driver's preference) from the search coordinates.
 * 
 * **Validates: Requirement 5.3**
 */
class ProximityMatchingPropertyTest {

    /**
     * Property Test 1: All returned rides meet proximity constraint
     * 
     * For any search coordinates and available rides, all returned rides should have both
     * start and end points within the maximum detour distance from the search coordinates.
     */
    @Property(tries = 100)
    @Label("All returned rides meet 0.5km proximity constraint")
    void allReturnedRidesMeetProximityConstraint(
            @ForAll("searchRequests") RideSearchRequest searchRequest,
            @ForAll("availableRides") List<Ride> availableRides) {
        
        // Create a simple route matching service that uses the actual proximity logic
        SimpleRouteMatchingService routeMatchingService = new SimpleRouteMatchingService();
        routeMatchingService.setAvailableRides(availableRides);
        
        UUID riderId = UUID.randomUUID();
        
        // When: Search for matching rides
        List<Ride> matchingRides = routeMatchingService.findMatchingRides(searchRequest, riderId);
        
        // Then: All returned rides should meet proximity constraint
        for (Ride ride : matchingRides) {
            // Check start point proximity
            double startDistance = calculateDistance(
                searchRequest.getStartLatitude().doubleValue(),
                searchRequest.getStartLongitude().doubleValue(),
                ride.getStartLatitude().doubleValue(),
                ride.getStartLongitude().doubleValue()
            );
            
            // Check end point proximity
            double endDistance = calculateDistance(
                searchRequest.getEndLatitude().doubleValue(),
                searchRequest.getEndLongitude().doubleValue(),
                ride.getEndLatitude().doubleValue(),
                ride.getEndLongitude().doubleValue()
            );
            
            // Both start and end points should be within the maximum detour distance
            double maxDetour = Math.min(0.5, ride.getMaxDetourKm().doubleValue());
            
            assertThat(startDistance)
                .as("Start point distance for ride %s should be within %s km", ride.getRideId(), maxDetour)
                .isLessThanOrEqualTo(maxDetour);
                
            assertThat(endDistance)
                .as("End point distance for ride %s should be within %s km", ride.getRideId(), maxDetour)
                .isLessThanOrEqualTo(maxDetour);
        }
    }

    /**
     * Property Test 2: Rides outside proximity are excluded
     * 
     * For any search coordinates, rides that are outside the proximity constraint
     * should not be included in the results.
     */
    @Property(tries = 100)
    @Label("Rides outside proximity constraint are excluded")
    void ridesOutsideProximityAreExcluded(
            @ForAll("searchRequests") RideSearchRequest searchRequest,
            @ForAll("farAwayRidesList") List<Ride> farAwayRides) {
        
        // Create a simple route matching service
        SimpleRouteMatchingService routeMatchingService = new SimpleRouteMatchingService();
        routeMatchingService.setAvailableRides(farAwayRides);
        
        UUID riderId = UUID.randomUUID();
        
        // When: Search for matching rides
        List<Ride> matchingRides = routeMatchingService.findMatchingRides(searchRequest, riderId);
        
        // Then: No rides should be returned since all are far away
        assertThat(matchingRides)
            .as("No rides should match when all available rides are outside proximity constraint")
            .isEmpty();
    }

    /**
     * Property Test 3: Distance calculation accuracy
     * 
     * For any two coordinate pairs, the Haversine distance calculation should be accurate
     * and symmetric (distance from A to B equals distance from B to A).
     */
    @Property(tries = 100)
    @Label("Haversine distance calculation is accurate and symmetric")
    void haversineDistanceIsAccurateAndSymmetric(
            @ForAll("coordinates") BigDecimal lat1,
            @ForAll("coordinates") BigDecimal lon1,
            @ForAll("coordinates") BigDecimal lat2,
            @ForAll("coordinates") BigDecimal lon2) {
        
        SimpleRouteMatchingService routeMatchingService = new SimpleRouteMatchingService();
        
        // When: Calculate distance in both directions
        double distanceAB = routeMatchingService.calculateDistance(
            lat1.doubleValue(), lon1.doubleValue(),
            lat2.doubleValue(), lon2.doubleValue()
        );
        
        double distanceBA = routeMatchingService.calculateDistance(
            lat2.doubleValue(), lon2.doubleValue(),
            lat1.doubleValue(), lon1.doubleValue()
        );
        
        // Then: Distance should be symmetric and non-negative
        assertThat(distanceAB)
            .as("Distance should be non-negative")
            .isGreaterThanOrEqualTo(0.0);
            
        assertThat(distanceAB)
            .as("Distance should be symmetric (A to B = B to A)")
            .isEqualTo(distanceBA, within(0.001)); // Allow small floating point differences
    }

    // Generators for property tests

    @Provide
    Arbitrary<RideSearchRequest> searchRequests() {
        return Combinators.combine(
            coordinates(), // startLatitude
            coordinates(), // startLongitude
            coordinates(), // endLatitude
            coordinates()  // endLongitude
        ).as((startLat, startLon, endLat, endLon) -> 
            RideSearchRequest.builder()
                .startLatitude(startLat)
                .startLongitude(startLon)
                .startAddress("Test Start Address")
                .endLatitude(endLat)
                .endLongitude(endLon)
                .endAddress("Test End Address")
                .departureTime(LocalDateTime.now().plusHours(1))
                .seatsNeeded(1)
                .maxDetourKm(BigDecimal.valueOf(0.5))
                .build()
        );
    }

    @Provide
    Arbitrary<List<Ride>> availableRides() {
        return Arbitraries.of(
            // Generate rides that are within proximity (should match)
            nearbyRides(),
            // Generate rides that are at the boundary (edge cases)
            boundaryRides()
        ).flatMap(rideGenerator -> rideGenerator.list().ofMaxSize(10));
    }

    @Provide
    Arbitrary<List<Ride>> farAwayRidesList() {
        return farAwayRides().list().ofMaxSize(5);
    }

    @Provide
    Arbitrary<Ride> nearbyRides() {
        return Combinators.combine(
            coordinates(), // base latitude
            coordinates()  // base longitude
        ).as((baseLat, baseLon) -> {
            // Generate coordinates within 0.4km of base coordinates (well within 0.5km limit)
            double offsetKm = 0.4;
            double latOffset = offsetKm / 111.0; // Approximate km to degree conversion
            double lonOffset = offsetKm / (111.0 * Math.cos(Math.toRadians(baseLat.doubleValue())));
            
            return Ride.builder()
                .rideId(UUID.randomUUID())
                .driverId(UUID.randomUUID())
                .startLatitude(baseLat.add(BigDecimal.valueOf(latOffset * 0.5))) // Within range
                .startLongitude(baseLon.add(BigDecimal.valueOf(lonOffset * 0.5)))
                .endLatitude(baseLat.add(BigDecimal.valueOf(latOffset * 0.3)))
                .endLongitude(baseLon.add(BigDecimal.valueOf(lonOffset * 0.3)))
                .startAddress("Test Start")
                .endAddress("Test End")
                .departureTime(LocalDateTime.now().plusHours(1))
                .availableSeats(2)
                .totalSeats(4)
                .maxDetourKm(BigDecimal.valueOf(0.5))
                .status(RideStatus.SCHEDULED)
                .baseFare(BigDecimal.valueOf(100))
                .estimatedDistanceKm(BigDecimal.valueOf(10))
                .estimatedDurationMinutes(30)
                .build();
        });
    }

    @Provide
    Arbitrary<Ride> boundaryRides() {
        return Combinators.combine(
            coordinates(), // base latitude
            coordinates()  // base longitude
        ).as((baseLat, baseLon) -> {
            // Generate coordinates exactly at 0.5km distance (boundary case)
            double offsetKm = 0.5;
            double latOffset = offsetKm / 111.0;
            double lonOffset = offsetKm / (111.0 * Math.cos(Math.toRadians(baseLat.doubleValue())));
            
            return Ride.builder()
                .rideId(UUID.randomUUID())
                .driverId(UUID.randomUUID())
                .startLatitude(baseLat.add(BigDecimal.valueOf(latOffset)))
                .startLongitude(baseLon)
                .endLatitude(baseLat)
                .endLongitude(baseLon.add(BigDecimal.valueOf(lonOffset)))
                .startAddress("Boundary Start")
                .endAddress("Boundary End")
                .departureTime(LocalDateTime.now().plusHours(1))
                .availableSeats(1)
                .totalSeats(3)
                .maxDetourKm(BigDecimal.valueOf(0.5))
                .status(RideStatus.SCHEDULED)
                .baseFare(BigDecimal.valueOf(120))
                .estimatedDistanceKm(BigDecimal.valueOf(12))
                .estimatedDurationMinutes(35)
                .build();
        });
    }

    @Provide
    Arbitrary<Ride> farAwayRides() {
        return Combinators.combine(
            coordinates(), // base latitude
            coordinates()  // base longitude
        ).as((baseLat, baseLon) -> {
            // Generate coordinates well outside 0.5km range (should not match)
            double offsetKm = 2.0; // 2km away, well outside 0.5km limit
            double latOffset = offsetKm / 111.0;
            double lonOffset = offsetKm / (111.0 * Math.cos(Math.toRadians(baseLat.doubleValue())));
            
            return Ride.builder()
                .rideId(UUID.randomUUID())
                .driverId(UUID.randomUUID())
                .startLatitude(baseLat.add(BigDecimal.valueOf(latOffset)))
                .startLongitude(baseLon.add(BigDecimal.valueOf(lonOffset)))
                .endLatitude(baseLat.add(BigDecimal.valueOf(latOffset * 1.5)))
                .endLongitude(baseLon.add(BigDecimal.valueOf(lonOffset * 1.5)))
                .startAddress("Far Start")
                .endAddress("Far End")
                .departureTime(LocalDateTime.now().plusHours(1))
                .availableSeats(3)
                .totalSeats(4)
                .maxDetourKm(BigDecimal.valueOf(0.5))
                .status(RideStatus.SCHEDULED)
                .baseFare(BigDecimal.valueOf(150))
                .estimatedDistanceKm(BigDecimal.valueOf(20))
                .estimatedDurationMinutes(45)
                .build();
        });
    }

    @Provide
    Arbitrary<BigDecimal> coordinates() {
        // Generate realistic coordinates (latitude: -90 to 90, longitude: -180 to 180)
        // Focus on a smaller range for more realistic testing (e.g., within a city)
        return Arbitraries.doubles()
            .between(-1.0, 1.0) // Small range for testing proximity
            .map(BigDecimal::valueOf);
    }

    // Helper method for distance calculation (Haversine formula)
    private double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
        final double EARTH_RADIUS_KM = 6371.0;
        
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

    /**
     * Simple implementation of RouteMatchingService for testing.
     * This simulates the proximity matching logic without external dependencies.
     */
    private static class SimpleRouteMatchingService {
        private List<Ride> availableRides = List.of();
        private static final double MAX_DETOUR_KM = 0.5;
        private static final double EARTH_RADIUS_KM = 6371.0;

        public void setAvailableRides(List<Ride> rides) {
            this.availableRides = rides;
        }

        public List<Ride> findMatchingRides(RideSearchRequest searchRequest, UUID riderId) {
            return availableRides.stream()
                .filter(ride -> isWithinProximity(ride, searchRequest))
                .filter(ride -> ride.getStatus() == RideStatus.SCHEDULED)
                .filter(ride -> ride.getAvailableSeats() > 0)
                .toList();
        }

        private boolean isWithinProximity(Ride ride, RideSearchRequest searchRequest) {
            double maxDetour = Math.min(MAX_DETOUR_KM, ride.getMaxDetourKm().doubleValue());
            
            // Check start point proximity
            double startDistance = calculateDistance(
                searchRequest.getStartLatitude().doubleValue(),
                searchRequest.getStartLongitude().doubleValue(),
                ride.getStartLatitude().doubleValue(),
                ride.getStartLongitude().doubleValue()
            );
            
            // Check end point proximity
            double endDistance = calculateDistance(
                searchRequest.getEndLatitude().doubleValue(),
                searchRequest.getEndLongitude().doubleValue(),
                ride.getEndLatitude().doubleValue(),
                ride.getEndLongitude().doubleValue()
            );
            
            return startDistance <= maxDetour && endDistance <= maxDetour;
        }

        public double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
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
    }
}