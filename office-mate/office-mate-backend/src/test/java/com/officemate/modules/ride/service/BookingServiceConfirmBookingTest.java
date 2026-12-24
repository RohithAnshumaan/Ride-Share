package com.officemate.modules.ride.service;

import com.officemate.modules.ride.dto.RideBookingResponse;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.entity.RideBooking;
import com.officemate.modules.ride.enums.BookingStatus;
import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.modules.ride.exception.RideException;
import com.officemate.modules.ride.repository.RideBookingRepository;
import com.officemate.modules.ride.repository.RideRepository;
import com.officemate.shared.service.AuditService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

/**
 * Test class for BookingService confirmBooking method.
 * Validates the booking confirmation workflow.
 */
@ExtendWith(MockitoExtension.class)
class BookingServiceConfirmBookingTest {

    @Mock
    private RideBookingRepository rideBookingRepository;
    
    @Mock
    private RideRepository rideRepository;
    
    @Mock
    private RouteMatchingService routeMatchingService;
    
    @Mock
    private FareCalculationService fareCalculationService;
    
    @Mock
    private AuditService auditService;

    @InjectMocks
    private BookingServiceImpl bookingService;

    private UUID bookingId;
    private UUID driverId;
    private UUID riderId;
    private UUID rideId;
    private RideBooking mockBooking;
    private Ride mockRide;

    @BeforeEach
    void setUp() {
        bookingId = UUID.randomUUID();
        driverId = UUID.randomUUID();
        riderId = UUID.randomUUID();
        rideId = UUID.randomUUID();

        // Create mock ride
        mockRide = Ride.builder()
            .rideId(rideId)
            .driverId(driverId)
            .startLatitude(BigDecimal.valueOf(37.7749))
            .startLongitude(BigDecimal.valueOf(-122.4194))
            .endLatitude(BigDecimal.valueOf(37.7849))
            .endLongitude(BigDecimal.valueOf(-122.4094))
            .departureTime(LocalDateTime.now().plusHours(2))
            .availableSeats(3)
            .totalSeats(4)
            .status(RideStatus.SCHEDULED)
            .baseFare(BigDecimal.valueOf(100.00))
            .build();

        // Create mock booking
        mockBooking = RideBooking.builder()
            .bookingId(bookingId)
            .ride(mockRide)
            .riderId(riderId)
            .pickupLatitude(BigDecimal.valueOf(37.7749))
            .pickupLongitude(BigDecimal.valueOf(-122.4194))
            .dropoffLatitude(BigDecimal.valueOf(37.7849))
            .dropoffLongitude(BigDecimal.valueOf(-122.4094))
            .status(BookingStatus.PENDING)
            .fareAmount(BigDecimal.valueOf(110.00))
            .build();
    }

    @Test
    void confirmBooking_Success() {
        // Arrange
        when(rideBookingRepository.findByIdWithRide(bookingId))
            .thenReturn(Optional.of(mockBooking));
        when(rideBookingRepository.save(any(RideBooking.class)))
            .thenReturn(mockBooking);

        // Act
        RideBookingResponse result = bookingService.confirmBooking(bookingId, driverId);

        // Assert
        assertNotNull(result);
        assertEquals(bookingId, result.getBookingId());
        assertEquals(BookingStatus.CONFIRMED, mockBooking.getStatus());
        assertEquals(2, mockRide.getAvailableSeats()); // Should decrease by 1
        
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository).save(mockBooking);
        verify(auditService).logProfileChange(
            eq(driverId), eq("RideBooking"), eq(bookingId.toString()),
            eq("status"), eq("PENDING"), eq("CONFIRMED"), eq("Booking confirmed by driver")
        );
    }

    @Test
    void confirmBooking_BookingNotFound() {
        // Arrange
        when(rideBookingRepository.findByIdWithRide(bookingId))
            .thenReturn(Optional.empty());

        // Act & Assert
        assertThrows(RideException.BookingNotFound.class, () -> 
            bookingService.confirmBooking(bookingId, driverId));
        
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository, never()).save(any());
    }

    @Test
    void confirmBooking_UnauthorizedDriver() {
        // Arrange
        UUID wrongDriverId = UUID.randomUUID();
        when(rideBookingRepository.findByIdWithRide(bookingId))
            .thenReturn(Optional.of(mockBooking));

        // Act & Assert
        assertThrows(RideException.UnauthorizedRideAccess.class, () -> 
            bookingService.confirmBooking(bookingId, wrongDriverId));
        
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository, never()).save(any());
    }

    @Test
    void confirmBooking_BookingNotPending() {
        // Arrange
        mockBooking.setStatus(BookingStatus.CONFIRMED);
        when(rideBookingRepository.findByIdWithRide(bookingId))
            .thenReturn(Optional.of(mockBooking));

        // Act & Assert
        assertThrows(RideException.BookingNotFound.class, () -> 
            bookingService.confirmBooking(bookingId, driverId));
        
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository, never()).save(any());
    }

    @Test
    void confirmBooking_NoAvailableSeats() {
        // Arrange
        mockRide.setAvailableSeats(0);
        when(rideBookingRepository.findByIdWithRide(bookingId))
            .thenReturn(Optional.of(mockBooking));

        // Act & Assert
        assertThrows(RideException.InsufficientSeats.class, () -> 
            bookingService.confirmBooking(bookingId, driverId));
        
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository, never()).save(any());
    }
}