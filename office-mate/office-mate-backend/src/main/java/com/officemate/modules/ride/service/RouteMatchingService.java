package com.officemate.modules.ride.service;

import com.officemate.modules.ride.entity.Ride;
import com.officemate.shared.dto.RideSearchRequest;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

/**
 * Service interface for route matching and proximity calculations.
 * Handles ride search, detour validation, and gender preference filtering.
 */
public interface RouteMatchingService {
    
    // Search and Matching
    
    /**
     * Finds matching rides based on search criteria.
     * 
     * @param searchRequest The search criteria
     * @param riderId The ID of the rider searching
     * @return List of matching rides
     */
    List<Ride> findMatchingRides(RideSearchRequest searchRequest, UUID riderId);
    
    /**
     * Finds matching rides from a rider's route preference.
     * 
     * @param riderId The ID of the rider
     * @param routeType The type of route preference
     * @return List of matching rides
     */
    List<Ride> findMatchingRidesFromPreference(UUID riderId, String routeType);
    
    /**
     * Suggests rides for a user based on their preferences.
     * 
     * @param userId The ID of the user
     * @return List of suggested rides
     */
    List<Ride> suggestRidesForUser(UUID userId);
    
    // Validation
    
    /**
     * Validates if a booking is valid for a ride based on detour distances.
     * 
     * @param ride The ride to validate against
     * @param pickupLat Pickup latitude
     * @param pickupLon Pickup longitude
     * @param dropoffLat Dropoff latitude
     * @param dropoffLon Dropoff longitude
     * @param riderId The ID of the rider
     * @return true if booking is valid, false otherwise
     */
    boolean isValidBookingForRide(Ride ride, BigDecimal pickupLat, BigDecimal pickupLon,
                                 BigDecimal dropoffLat, BigDecimal dropoffLon, UUID riderId);
    
    /**
     * Calculates the detour distance for pickup or dropoff.
     * 
     * @param ride The ride
     * @param fromLat Starting latitude
     * @param fromLon Starting longitude
     * @param toLat Ending latitude
     * @param toLon Ending longitude
     * @return Detour distance in kilometers
     */
    BigDecimal calculateDetourDistance(Ride ride, BigDecimal fromLat, BigDecimal fromLon,
                                      BigDecimal toLat, BigDecimal toLon);
    
    // Preference Matching
    
    /**
     * Checks if a ride matches gender preferences.
     * 
     * @param ride The ride to check
     * @param riderProfile The rider's profile
     * @return true if preferences match, false otherwise
     */
    boolean matchesGenderPreferences(Ride ride, Object riderProfile);
    
    /**
     * Checks gender compatibility between driver and rider.
     * 
     * @param driverId The ID of the driver
     * @param riderId The ID of the rider
     * @return true if compatible, false otherwise
     */
    boolean checkGenderCompatibility(UUID driverId, UUID riderId);
    
    /**
     * Checks gender compatibility for a specific ride booking.
     * This includes checking existing bookings for ONE_FEMALE_MAXIMUM preference.
     * 
     * @param ride The ride to check
     * @param riderId The ID of the rider attempting to book
     * @return true if compatible, false otherwise
     */
    boolean checkGenderCompatibilityForBooking(Ride ride, UUID riderId);
    
    // Distance Calculations
    
    /**
     * Calculates distance between two points using Haversine formula.
     * 
     * @param lat1 First point latitude
     * @param lon1 First point longitude
     * @param lat2 Second point latitude
     * @param lon2 Second point longitude
     * @return Distance in kilometers
     */
    double calculateDistance(double lat1, double lon1, double lat2, double lon2);
    
    /**
     * Checks if two points are within proximity.
     * 
     * @param lat1 First point latitude
     * @param lon1 First point longitude
     * @param lat2 Second point latitude
     * @param lon2 Second point longitude
     * @param maxDistanceKm Maximum distance in kilometers
     * @return true if within proximity, false otherwise
     */
    boolean isWithinProximity(BigDecimal lat1, BigDecimal lon1, 
                             BigDecimal lat2, BigDecimal lon2, double maxDistanceKm);
    
    // Favorite Driver Support
    
    /**
     * Checks if a driver is marked as favorite by a rider.
     * 
     * @param riderId The ID of the rider
     * @param driverId The ID of the driver
     * @return true if driver is favorite, false otherwise
     */
    boolean isFavoriteDriver(UUID riderId, UUID driverId);
    
    /**
     * Gets the list of favorite driver IDs for a rider.
     * 
     * @param riderId The ID of the rider
     * @return List of favorite driver IDs
     */
    List<UUID> getFavoriteDriverIds(UUID riderId);
    
    /**
     * Searches for rides and returns them with favorite driver prioritization.
     * This is the main search method that should be used by controllers.
     * 
     * @param searchRequest The search criteria
     * @param riderId The ID of the rider searching
     * @return List of matching rides with favorite driver prioritization applied
     */
    List<Ride> searchRidesWithFavoritePrioritization(RideSearchRequest searchRequest, UUID riderId);
}