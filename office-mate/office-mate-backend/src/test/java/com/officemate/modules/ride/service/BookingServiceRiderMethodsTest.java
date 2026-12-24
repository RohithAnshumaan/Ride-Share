package com.officemate.modules.ride.service;

import com.officemate.modules.ride.dto.RideBookingResponse;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.entity.RideBooking;
import com.officemate.modules.ride.enums.BookingStatus;
import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.modules.ride.repository.RideBookingRepository;
import com.officemate.modules.ride.repository.RideRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

/**
 * Test class for rider booking management methods in BookingService.
 * Tests the newly implemented methods: getActiveBookings and getRiderBookingHistory.
 */
@ExtendWith(MockitoExtension.class)
class BookingServiceRiderMethodsTest {

    @Mock
    private RideBookingRepository rideBookingRepository;

    @Mock
    private RideRepository rideRepository;

    @Mock
    private RouteMatchingService routeMatchingService;

    @Mock
    private FareCalculationService fareCalculationService;

    @InjectMocks
    private BookingServiceImpl bookingService;

    private UUID riderId;
    private UUID driverId;
    private Ride testRide;
    private RideBooking confirmedBooking;
    private RideBooking pendingBooking;
    private RideBooking completedBooking;

    @BeforeEach
    void setUp() {
        riderId = UUID.randomUUID();
        driverId = UUID.randomUUID();

        // Create test ride
        testRide = Ride.builder()
            .rideId(UUID.randomUUID())
            .driverId(driverId)
            .startLatitude(new BigDecimal("37.7749"))
            .startLongitude(new BigDecimal("-122.4194"))
            .startAddress("San Francisco, CA")
            .endLatitude(new BigDecimal("37.7849"))
            .endLongitude(new BigDecimal("-122.4094"))
            .endAddress("San Francisco Downtown, CA")
            .departureTime(LocalDateTime.now().plusHours(2))
            .availableSeats(3)
            .totalSeats(4)
            .maxDetourKm(new BigDecimal("0.5"))
            .status(RideStatus.SCHEDULED)
            .baseFare(new BigDecimal("25.00"))
            .build();

        // Create test bookings with different statuses
        confirmedBooking = RideBooking.builder()
            .bookingId(UUID.randomUUID())
            .ride(testRide)
            .riderId(riderId)
            .pickupLatitude(new BigDecimal("37.7750"))
            .pickupLongitude(new BigDecimal("-122.4195"))
            .pickupAddress("Near San Francisco, CA")
            .dropoffLatitude(new BigDecimal("37.7850"))
            .dropoffLongitude(new BigDecimal("-122.4095"))
            .dropoffAddress("Near San Francisco Downtown, CA")
            .status(BookingStatus.CONFIRMED)
            .fareAmount(new BigDecimal("27.50"))
            .confirmedAt(LocalDateTime.now().minusHours(1))
            .build();

        pendingBooking = RideBooking.builder()
            .bookingId(UUID.randomUUID())
            .ride(testRide)
            .riderId(riderId)
            .pickupLatitude(new BigDecimal("37.7751"))
            .pickupLongitude(new BigDecimal("-122.4196"))
            .pickupAddress("Another location in San Francisco, CA")
            .dropoffLatitude(new BigDecimal("37.7851"))
            .dropoffLongitude(new BigDecimal("-122.4096"))
            .dropoffAddress("Another destination in San Francisco, CA")
            .status(BookingStatus.PENDING)
            .fareAmount(new BigDecimal("28.00"))
            .build();

        completedBooking = RideBooking.builder()
            .bookingId(UUID.randomUUID())
            .ride(testRide)
            .riderId(riderId)
            .pickupLatitude(new BigDecimal("37.7752"))
            .pickupLongitude(new BigDecimal("-122.4197"))
            .pickupAddress("Completed pickup location")
            .dropoffLatitude(new BigDecimal("37.7852"))
            .dropoffLongitude(new BigDecimal("-122.4097"))
            .dropoffAddress("Completed dropoff location")
            .status(BookingStatus.DROPPED_OFF)
            .fareAmount(new BigDecimal("26.00"))
            .confirmedAt(LocalDateTime.now().minusHours(3))
            .pickedUpAt(LocalDateTime.now().minusHours(2))
            .droppedOffAt(LocalDateTime.now().minusHours(1))
            .build();
    }

    @Test
    void getActiveBookings_ShouldReturnOnlyActiveBookings() {
        // Arrange
        List<RideBooking> activeBookings = Arrays.asList(confirmedBooking);
        when(rideBookingRepository.findActiveBookingsByRider(riderId)).thenReturn(activeBookings);

        // Act
        List<RideBookingResponse> result = bookingService.getActiveBookings(riderId);

        // Assert
        assertNotNull(result);
        assertEquals(1, result.size());
        assertEquals(confirmedBooking.getBookingId(), result.get(0).getBookingId());
        assertEquals(BookingStatus.CONFIRMED, result.get(0).getStatus());
        assertTrue(result.get(0).isActive());
    }

    @Test
    void getActiveBookings_ShouldReturnEmptyListWhenNoActiveBookings() {
        // Arrange
        when(rideBookingRepository.findActiveBookingsByRider(riderId)).thenReturn(Arrays.asList());

        // Act
        List<RideBookingResponse> result = bookingService.getActiveBookings(riderId);

        // Assert
        assertNotNull(result);
        assertTrue(result.isEmpty());
    }

    @Test
    void getRiderBookingHistory_ShouldReturnPaginatedResults() {
        // Arrange
        List<RideBooking> allBookings = Arrays.asList(confirmedBooking, pendingBooking, completedBooking);
        when(rideBookingRepository.findByRiderIdOrderByCreatedAtDesc(riderId)).thenReturn(allBookings);

        // Act - Get first 2 bookings
        List<RideBookingResponse> result = bookingService.getRiderBookingHistory(riderId, 2, 0);

        // Assert
        assertNotNull(result);
        assertEquals(2, result.size());
        assertEquals(confirmedBooking.getBookingId(), result.get(0).getBookingId());
        assertEquals(pendingBooking.getBookingId(), result.get(1).getBookingId());
    }

    @Test
    void getRiderBookingHistory_ShouldReturnCorrectOffsetResults() {
        // Arrange
        List<RideBooking> allBookings = Arrays.asList(confirmedBooking, pendingBooking, completedBooking);
        when(rideBookingRepository.findByRiderIdOrderByCreatedAtDesc(riderId)).thenReturn(allBookings);

        // Act - Skip first booking, get next 2
        List<RideBookingResponse> result = bookingService.getRiderBookingHistory(riderId, 2, 1);

        // Assert
        assertNotNull(result);
        assertEquals(2, result.size());
        assertEquals(pendingBooking.getBookingId(), result.get(0).getBookingId());
        assertEquals(completedBooking.getBookingId(), result.get(1).getBookingId());
    }

    @Test
    void getRiderBookingHistory_ShouldHandleEmptyResults() {
        // Arrange
        when(rideBookingRepository.findByRiderIdOrderByCreatedAtDesc(riderId)).thenReturn(Arrays.asList());

        // Act
        List<RideBookingResponse> result = bookingService.getRiderBookingHistory(riderId, 10, 0);

        // Assert
        assertNotNull(result);
        assertTrue(result.isEmpty());
    }

    @Test
    void getRiderBookingHistory_ShouldHandleOffsetBeyondResults() {
        // Arrange
        List<RideBooking> allBookings = Arrays.asList(confirmedBooking);
        when(rideBookingRepository.findByRiderIdOrderByCreatedAtDesc(riderId)).thenReturn(allBookings);

        // Act - Offset beyond available results
        List<RideBookingResponse> result = bookingService.getRiderBookingHistory(riderId, 10, 5);

        // Assert
        assertNotNull(result);
        assertTrue(result.isEmpty());
    }

    @Test
    void getRiderBookings_ShouldReturnAllBookings() {
        // Arrange
        List<RideBooking> allBookings = Arrays.asList(confirmedBooking, pendingBooking, completedBooking);
        when(rideBookingRepository.findByRiderIdOrderByCreatedAtDesc(riderId)).thenReturn(allBookings);

        // Act
        List<RideBookingResponse> result = bookingService.getRiderBookings(riderId);

        // Assert
        assertNotNull(result);
        assertEquals(3, result.size());
        assertEquals(confirmedBooking.getBookingId(), result.get(0).getBookingId());
        assertEquals(pendingBooking.getBookingId(), result.get(1).getBookingId());
        assertEquals(completedBooking.getBookingId(), result.get(2).getBookingId());
    }
}