package com.officemate.modules.ride.service;

import com.officemate.modules.ride.dto.RideBookingResponse;
import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.entity.RideBooking;
import com.officemate.modules.ride.enums.BookingStatus;
import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.modules.ride.exception.RideException;
import com.officemate.modules.ride.repository.RideBookingRepository;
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
 * Test class for BookingService rejectBooking method.
 * **Feature: ride-creation-management, Property 4.3: Booking rejection workflow**
 * **Validates: Requirements 8.4**
 */
@ExtendWith(MockitoExtension.class)
class BookingServiceRejectBookingTest {

    @Mock
    private RideBookingRepository rideBookingRepository;
    
    @Mock
    private AuditService auditService;
    
    @InjectMocks
    private BookingServiceImpl bookingService;
    
    private UUID bookingId;
    private UUID driverId;
    private UUID riderId;
    private UUID rideId;
    private Ride ride;
    private RideBooking booking;
    
    @BeforeEach
    void setUp() {
        bookingId = UUID.randomUUID();
        driverId = UUID.randomUUID();
        riderId = UUID.randomUUID();
        rideId = UUID.randomUUID();
        
        // Create test ride
        ride = Ride.builder()
            .rideId(rideId)
            .driverId(driverId)
            .startLatitude(BigDecimal.valueOf(12.9716))
            .startLongitude(BigDecimal.valueOf(77.5946))
            .endLatitude(BigDecimal.valueOf(12.9352))
            .endLongitude(BigDecimal.valueOf(77.6245))
            .departureTime(LocalDateTime.now().plusHours(2))
            .availableSeats(3)
            .totalSeats(4)
            .status(RideStatus.SCHEDULED)
            .baseFare(BigDecimal.valueOf(150.00))
            .build();
        
        // Create test booking
        booking = RideBooking.builder()
            .bookingId(bookingId)
            .ride(ride)
            .riderId(riderId)
            .pickupLatitude(BigDecimal.valueOf(12.9716))
            .pickupLongitude(BigDecimal.valueOf(77.5946))
            .pickupAddress("Test Pickup Address")
            .dropoffLatitude(BigDecimal.valueOf(12.9352))
            .dropoffLongitude(BigDecimal.valueOf(77.6245))
            .dropoffAddress("Test Dropoff Address")
            .status(BookingStatus.PENDING)
            .fareAmount(BigDecimal.valueOf(160.00))
            .build();
    }
    
    @Test
    void rejectBooking_Success() {
        // Given
        when(rideBookingRepository.findByIdWithRide(bookingId)).thenReturn(Optional.of(booking));
        when(rideBookingRepository.save(any(RideBooking.class))).thenReturn(booking);
        
        // When
        RideBookingResponse response = bookingService.rejectBooking(bookingId, driverId, "Driver not available");
        
        // Then
        assertNotNull(response);
        assertEquals(bookingId, response.getBookingId());
        assertEquals(BookingStatus.REJECTED, booking.getStatus());
        assertEquals("Driver not available", booking.getCancellationReason());
        assertNotNull(booking.getCancelledAt());
        
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository).save(booking);
        verify(auditService).logProfileChange(
            eq(driverId), eq("RideBooking"), eq(bookingId.toString()),
            eq("status"), eq("PENDING"), eq("REJECTED"), 
            eq("Booking rejected: Driver not available")
        );
    }
    
    @Test
    void rejectBooking_BookingNotFound() {
        // Given
        when(rideBookingRepository.findByIdWithRide(bookingId)).thenReturn(Optional.empty());
        
        // When & Then
        RideException.BookingNotFound exception = assertThrows(
            RideException.BookingNotFound.class,
            () -> bookingService.rejectBooking(bookingId, driverId, "Test reason")
        );
        
        assertTrue(exception.getMessage().contains(bookingId.toString()));
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository, never()).save(any());
        verify(auditService, never()).logProfileChange(any(), any(), any(), any(), any(), any(), any());
    }
    
    @Test
    void rejectBooking_UnauthorizedDriver() {
        // Given
        UUID unauthorizedDriverId = UUID.randomUUID();
        when(rideBookingRepository.findByIdWithRide(bookingId)).thenReturn(Optional.of(booking));
        
        // When & Then
        RideException.UnauthorizedRideAccess exception = assertThrows(
            RideException.UnauthorizedRideAccess.class,
            () -> bookingService.rejectBooking(bookingId, unauthorizedDriverId, "Test reason")
        );
        
        assertTrue(exception.getMessage().contains(unauthorizedDriverId.toString()));
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository, never()).save(any());
        verify(auditService, never()).logProfileChange(any(), any(), any(), any(), any(), any(), any());
    }
    
    @Test
    void rejectBooking_BookingNotPending() {
        // Given
        booking.setStatus(BookingStatus.CONFIRMED);
        when(rideBookingRepository.findByIdWithRide(bookingId)).thenReturn(Optional.of(booking));
        
        // When & Then
        RideException.BookingNotFound exception = assertThrows(
            RideException.BookingNotFound.class,
            () -> bookingService.rejectBooking(bookingId, driverId, "Test reason")
        );
        
        assertTrue(exception.getMessage().contains("not in pending status"));
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository, never()).save(any());
        verify(auditService, never()).logProfileChange(any(), any(), any(), any(), any(), any(), any());
    }
    
    @Test
    void rejectBooking_WithNullReason() {
        // Given
        when(rideBookingRepository.findByIdWithRide(bookingId)).thenReturn(Optional.of(booking));
        when(rideBookingRepository.save(any(RideBooking.class))).thenReturn(booking);
        
        // When
        RideBookingResponse response = bookingService.rejectBooking(bookingId, driverId, null);
        
        // Then
        assertNotNull(response);
        assertEquals(bookingId, response.getBookingId());
        assertEquals(BookingStatus.REJECTED, booking.getStatus());
        assertNull(booking.getCancellationReason());
        assertNotNull(booking.getCancelledAt());
        
        verify(rideBookingRepository).findByIdWithRide(bookingId);
        verify(rideBookingRepository).save(booking);
        verify(auditService).logProfileChange(
            eq(driverId), eq("RideBooking"), eq(bookingId.toString()),
            eq("status"), eq("PENDING"), eq("REJECTED"), 
            eq("Booking rejected: null")
        );
    }
}