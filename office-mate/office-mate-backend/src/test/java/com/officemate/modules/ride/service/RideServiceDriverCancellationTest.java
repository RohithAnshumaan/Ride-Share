package com.officemate.modules.ride.service;

import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.entity.RideBooking;
import com.officemate.modules.ride.enums.BookingStatus;
import com.officemate.modules.ride.enums.RideStatus;
import com.officemate.modules.ride.repository.RideRepository;
import com.officemate.modules.wallet.service.WalletOperationsService;
import com.officemate.shared.dto.WalletOperationRequest;
import com.officemate.shared.service.AuditService;
import com.officemate.shared.service.CancellationTrackingService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;
import static org.junit.jupiter.api.Assertions.*;

/**
 * Unit tests for RideService driver cancellation functionality.
 * Tests the penalty calculation and wallet deduction logic.
 */
@ExtendWith(MockitoExtension.class)
class RideServiceDriverCancellationTest {

    @Mock
    private RideRepository rideRepository;
    
    @Mock
    private WalletOperationsService walletOperationsService;
    
    @Mock
    private CancellationTrackingService cancellationTrackingService;
    
    @Mock
    private AuditService auditService;

    private RideServiceImpl rideService;
    private UUID driverId;
    private UUID rideId;

    @BeforeEach
    void setUp() {
        // Create a minimal RideServiceImpl with only the dependencies we need for testing
        rideService = new RideServiceImpl(
            rideRepository, null, null, null, null, 
            cancellationTrackingService, auditService, null, walletOperationsService
        );
        
        driverId = UUID.randomUUID();
        rideId = UUID.randomUUID();
    }

    @Test
    @DisplayName("Should calculate 20% penalty for driver cancellation more than 2 hours before departure")
    void testDriverCancellationPenalty_MoreThan2Hours() throws Exception {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusHours(3);
        Ride ride = createTestRideWithBookings(departureTime, new BigDecimal("100.00"));
        
        when(rideRepository.findByIdWithBookings(rideId)).thenReturn(Optional.of(ride));
        when(rideRepository.save(any(Ride.class))).thenReturn(ride);
        
        // When
        rideService.cancelRide(rideId, driverId, "Emergency");
        
        // Then
        // Verify wallet operation was called with 20% penalty
        verify(walletOperationsService).withdrawFunds(eq(driverId), argThat(request -> 
            request.getAmount().compareTo(new BigDecimal("20.00")) == 0 && // 20% of 100
            request.getDescription().contains("Driver cancellation penalty")
        ));
        
        // Verify cancellation was logged
        verify(cancellationTrackingService).logCancellation(
            eq(driverId), eq(rideId), eq("DRIVER"), eq("Emergency"), 
            anyInt(), contains("Penalty: 20.00")
        );
    }

    @Test
    @DisplayName("Should calculate 50% penalty for driver cancellation less than 2 hours before departure")
    void testDriverCancellationPenalty_LessThan2Hours() throws Exception {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusMinutes(90); // 1.5 hours
        Ride ride = createTestRideWithBookings(departureTime, new BigDecimal("100.00"));
        
        when(rideRepository.findByIdWithBookings(rideId)).thenReturn(Optional.of(ride));
        when(rideRepository.save(any(Ride.class))).thenReturn(ride);
        
        // When
        rideService.cancelRide(rideId, driverId, "Emergency");
        
        // Then
        // Verify wallet operation was called with 50% penalty
        verify(walletOperationsService).withdrawFunds(eq(driverId), argThat(request -> 
            request.getAmount().compareTo(new BigDecimal("50.00")) == 0 && // 50% of 100
            request.getDescription().contains("Driver cancellation penalty")
        ));
    }

    @Test
    @DisplayName("Should calculate penalty including detour charges from confirmed bookings")
    void testDriverCancellationPenalty_WithDetourCharges() throws Exception {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusHours(3);
        Ride ride = createTestRideWithDetourBookings(departureTime, new BigDecimal("100.00"));
        
        when(rideRepository.findByIdWithBookings(rideId)).thenReturn(Optional.of(ride));
        when(rideRepository.save(any(Ride.class))).thenReturn(ride);
        
        // When
        rideService.cancelRide(rideId, driverId, "Emergency");
        
        // Then
        // Base fare (100) + detour earnings (20) = 120, penalty = 20% = 24
        verify(walletOperationsService).withdrawFunds(eq(driverId), argThat(request -> 
            request.getAmount().compareTo(new BigDecimal("24.00")) == 0 // 20% of 120
        ));
    }

    @Test
    @DisplayName("Should not charge penalty for cancellation after departure time")
    void testDriverCancellationPenalty_AfterDeparture() throws Exception {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().minusHours(1); // Past departure
        Ride ride = createTestRideWithBookings(departureTime, new BigDecimal("100.00"));
        
        when(rideRepository.findByIdWithBookings(rideId)).thenReturn(Optional.of(ride));
        when(rideRepository.save(any(Ride.class))).thenReturn(ride);
        
        // When
        rideService.cancelRide(rideId, driverId, "Emergency");
        
        // Then
        // No wallet operation should be called
        verify(walletOperationsService, never()).withdrawFunds(any(), any());
    }

    @Test
    @DisplayName("Should continue cancellation even if wallet operation fails")
    void testDriverCancellationPenalty_WalletOperationFails() throws Exception {
        // Given
        LocalDateTime departureTime = LocalDateTime.now().plusHours(3);
        Ride ride = createTestRideWithBookings(departureTime, new BigDecimal("100.00"));
        
        when(rideRepository.findByIdWithBookings(rideId)).thenReturn(Optional.of(ride));
        when(rideRepository.save(any(Ride.class))).thenReturn(ride);
        when(walletOperationsService.withdrawFunds(any(), any()))
            .thenThrow(new RuntimeException("Insufficient balance"));
        
        // When & Then
        assertDoesNotThrow(() -> rideService.cancelRide(rideId, driverId, "Emergency"));
        
        // Verify ride was still cancelled
        verify(rideRepository).save(argThat(savedRide -> 
            savedRide.getStatus() == RideStatus.CANCELLED
        ));
    }

    private Ride createTestRideWithBookings(LocalDateTime departureTime, BigDecimal baseFare) {
        RideBooking confirmedBooking = RideBooking.builder()
            .bookingId(UUID.randomUUID())
            .riderId(UUID.randomUUID())
            .status(BookingStatus.CONFIRMED)
            .totalDetourKm(BigDecimal.ZERO)
            .build();

        return Ride.builder()
            .rideId(rideId)
            .driverId(driverId)
            .departureTime(departureTime)
            .status(RideStatus.SCHEDULED)
            .baseFare(baseFare)
            .bookings(List.of(confirmedBooking))
            .build();
    }

    private Ride createTestRideWithDetourBookings(LocalDateTime departureTime, BigDecimal baseFare) {
        // Create booking with 1km total detour (should generate 20 Rs in detour charges)
        RideBooking confirmedBooking = RideBooking.builder()
            .bookingId(UUID.randomUUID())
            .riderId(UUID.randomUUID())
            .status(BookingStatus.CONFIRMED)
            .totalDetourKm(new BigDecimal("1.0")) // 1km detour = 2 units of 0.5km = 20 Rs
            .build();

        return Ride.builder()
            .rideId(rideId)
            .driverId(driverId)
            .departureTime(departureTime)
            .status(RideStatus.SCHEDULED)
            .baseFare(baseFare)
            .bookings(List.of(confirmedBooking))
            .build();
    }
}