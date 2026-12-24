package com.officemate.modules.ride.service;

import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.entity.RideBooking;
import com.officemate.modules.ride.enums.BookingStatus;
import com.officemate.modules.ride.enums.RideStatus;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Unit tests for BookingService cancellation functionality.
 * Tests the cancellation fee calculation logic.
 */
class BookingServiceCancellationTest {

    private BookingServiceImpl bookingService;

    @BeforeEach
    void setUp() {
        bookingService = new BookingServiceImpl(
            null, null, null, null, null, null, null, null, null, null
        );
    }

    @Test
    @DisplayName("Should calculate 20% fee for cancellation more than 2 hours before departure")
    void testCancellationFee_MoreThan2Hours() {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusHours(3);
        RideBooking booking = createTestBooking(departureTime, new BigDecimal("100.00"));

        // When
        BigDecimal cancellationFee = bookingService.calculateCancellationFee(booking);

        // Then
        assertEquals(0, new BigDecimal("20.00").compareTo(cancellationFee));
    }

    @Test
    @DisplayName("Should calculate 50% fee for cancellation between 30 minutes and 2 hours before departure")
    void testCancellationFee_Between30MinutesAnd2Hours() {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusMinutes(90); // 1.5 hours
        RideBooking booking = createTestBooking(departureTime, new BigDecimal("100.00"));

        // When
        BigDecimal cancellationFee = bookingService.calculateCancellationFee(booking);

        // Then
        assertEquals(0, new BigDecimal("50.00").compareTo(cancellationFee));
    }

    @Test
    @DisplayName("Should calculate 100% fee for cancellation less than 30 minutes before departure")
    void testCancellationFee_LessThan30Minutes() {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusMinutes(15);
        RideBooking booking = createTestBooking(departureTime, new BigDecimal("100.00"));

        // When
        BigDecimal cancellationFee = bookingService.calculateCancellationFee(booking);

        // Then
        assertEquals(new BigDecimal("100.00"), cancellationFee);
    }

    @Test
    @DisplayName("Should return zero fee for cancellation after departure time")
    void testCancellationFee_AfterDeparture() {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().minusHours(1);
        RideBooking booking = createTestBooking(departureTime, new BigDecimal("100.00"));

        // When
        BigDecimal cancellationFee = bookingService.calculateCancellationFee(booking);

        // Then
        assertEquals(BigDecimal.ZERO, cancellationFee);
    }

    @Test
    @DisplayName("Should return zero fee when ride or departure time is null")
    void testCancellationFee_NullRideOrDepartureTime() {
        // Given
        RideBooking booking = RideBooking.builder()
            .bookingId(UUID.randomUUID())
            .riderId(UUID.randomUUID())
            .fareAmount(new BigDecimal("100.00"))
            .status(BookingStatus.CONFIRMED)
            .ride(null) // null ride
            .build();

        // When
        BigDecimal cancellationFee = bookingService.calculateCancellationFee(booking);

        // Then
        assertEquals(BigDecimal.ZERO, cancellationFee);
    }

    @Test
    @DisplayName("Should handle edge case at exactly 2 hours before departure")
    void testCancellationFee_Exactly2Hours() {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusHours(2);
        RideBooking booking = createTestBooking(departureTime, new BigDecimal("100.00"));

        // When
        BigDecimal cancellationFee = bookingService.calculateCancellationFee(booking);

        // Then
        // At exactly 2 hours (120 minutes), should be 50% fee
        assertEquals(0, new BigDecimal("50.00").compareTo(cancellationFee));
    }

    @Test
    @DisplayName("Should handle edge case at exactly 30 minutes before departure")
    void testCancellationFee_Exactly30Minutes() {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusMinutes(30);
        RideBooking booking = createTestBooking(departureTime, new BigDecimal("100.00"));

        // When
        BigDecimal cancellationFee = bookingService.calculateCancellationFee(booking);

        // Then
        // At exactly 30 minutes, should be 100% fee
        assertEquals(new BigDecimal("100.00"), cancellationFee);
    }

    private RideBooking createTestBooking(LocalDateTime departureTime, BigDecimal fareAmount) {
        Ride ride = Ride.builder()
            .rideId(UUID.randomUUID())
            .driverId(UUID.randomUUID())
            .departureTime(departureTime)
            .status(RideStatus.SCHEDULED)
            .availableSeats(3)
            .totalSeats(4)
            .baseFare(new BigDecimal("90.00"))
            .build();

        return RideBooking.builder()
            .bookingId(UUID.randomUUID())
            .ride(ride)
            .riderId(UUID.randomUUID())
            .fareAmount(fareAmount)
            .status(BookingStatus.CONFIRMED)
            .build();
    }
}