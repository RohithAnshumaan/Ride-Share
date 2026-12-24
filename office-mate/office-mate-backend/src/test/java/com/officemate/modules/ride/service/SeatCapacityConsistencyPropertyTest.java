package com.officemate.modules.ride.service;

import com.officemate.modules.ride.entity.Ride;
import com.officemate.modules.ride.entity.RideBooking;
import com.officemate.modules.ride.enums.BookingStatus;
import com.officemate.modules.ride.enums.RideStatus;
import net.jqwik.api.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Property-based tests for seat capacity consistency in ride booking system.
 * 
 * **Feature: ride-creation-management, Property 5: Seat Capacity Consistency**
 * **Validates: Requirement 2.4**
 * 
 * Tests that for any ride, the number of confirmed bookings never exceeds the total seats offered,
 * and available seats equals total seats minus confirmed bookings.
 */
class SeatCapacityConsistencyPropertyTest {

    /**
     * Property 5: Seat Capacity Consistency
     * 
     * For any sequence of booking confirmations and cancellations, verify that:
     * 1. Available seats never goes negative
     * 2. Available seats never exceeds total seats
     * 3. Available seats = total seats - confirmed bookings
     * 4. Cannot reserve more seats than available
     * 5. Cannot release more seats than total capacity
     */
    @Property(tries = 100)
    @Label("Seat capacity remains consistent through booking operations")
    void seatCapacityRemainsConsistentThroughBookingOperations(
            @ForAll("totalSeats") int totalSeats,
            @ForAll("bookingOperations") List<BookingOperation> operations) {
        
        // Create a ride with the specified total seats
        Ride ride = createTestRide(totalSeats);
        
        // Track confirmed bookings for verification
        int confirmedBookings = 0;
        
        // Apply each booking operation
        for (BookingOperation operation : operations) {
            int initialAvailableSeats = ride.getAvailableSeats();
            
            try {
                switch (operation) {
                    case RESERVE_SEAT:
                        if (ride.hasAvailableSeats()) {
                            ride.reserveSeat();
                            confirmedBookings++;
                            
                            // Verify seat was reserved correctly
                            assertEquals(initialAvailableSeats - 1, ride.getAvailableSeats(),
                                "Available seats should decrease by 1 after reservation");
                        }
                        break;
                        
                    case RELEASE_SEAT:
                        if (confirmedBookings > 0) {
                            ride.releaseSeat();
                            confirmedBookings--;
                            
                            // Verify seat was released correctly
                            assertEquals(initialAvailableSeats + 1, ride.getAvailableSeats(),
                                "Available seats should increase by 1 after release");
                        }
                        break;
                }
            } catch (IllegalStateException e) {
                // Expected when trying to reserve/release beyond capacity
                // Verify the state remains consistent even after exception
            }
            
            // Verify invariants after each operation
            assertSeatCapacityInvariants(ride, totalSeats, confirmedBookings);
        }
    }

    /**
     * Property: Seat reservation boundary conditions
     * 
     * Tests that seat reservation properly handles boundary conditions:
     * - Cannot reserve when no seats available
     * - Cannot release when no bookings exist
     * - Proper error handling at capacity limits
     */
    @Property(tries = 100)
    @Label("Seat reservation handles boundary conditions correctly")
    void seatReservationHandlesBoundaryConditions(
            @ForAll("totalSeats") int totalSeats) {
        
        Ride ride = createTestRide(totalSeats);
        
        // Fill all seats
        for (int i = 0; i < totalSeats; i++) {
            assertTrue(ride.hasAvailableSeats(), 
                "Should have available seats before filling capacity");
            ride.reserveSeat();
        }
        
        // Verify no seats available
        assertFalse(ride.hasAvailableSeats(), 
            "Should have no available seats when at capacity");
        assertEquals(0, ride.getAvailableSeats(), 
            "Available seats should be 0 when at capacity");
        
        // Attempt to reserve beyond capacity should fail
        assertThrows(IllegalStateException.class, () -> ride.reserveSeat(),
            "Should throw exception when trying to reserve beyond capacity");
        
        // Release all seats
        for (int i = 0; i < totalSeats; i++) {
            ride.releaseSeat();
        }
        
        // Verify all seats available
        assertEquals(totalSeats, ride.getAvailableSeats(),
            "All seats should be available after releasing all");
        
        // Attempt to release beyond total capacity should fail
        assertThrows(IllegalStateException.class, () -> ride.releaseSeat(),
            "Should throw exception when trying to release beyond total capacity");
    }

    /**
     * Property: Concurrent booking simulation
     * 
     * Simulates multiple riders attempting to book the same ride simultaneously
     * and verifies that seat capacity is never exceeded.
     */
    @Property(tries = 50)
    @Label("Concurrent booking attempts respect seat capacity")
    void concurrentBookingAttemptsRespectSeatCapacity(
            @ForAll("smallTotalSeats") int totalSeats,
            @ForAll("numberOfRiders") int numberOfRiders) {
        
        Ride ride = createTestRide(totalSeats);
        List<RideBooking> bookings = new ArrayList<>();
        
        // Simulate multiple riders creating bookings
        for (int i = 0; i < numberOfRiders; i++) {
            RideBooking booking = createTestBooking(ride, UUID.randomUUID());
            bookings.add(booking);
        }
        
        // Simulate driver confirming bookings one by one
        int confirmedCount = 0;
        for (RideBooking booking : bookings) {
            if (ride.hasAvailableSeats()) {
                booking.setStatus(BookingStatus.CONFIRMED);
                ride.reserveSeat();
                confirmedCount++;
            } else {
                booking.setStatus(BookingStatus.REJECTED);
            }
            
            // Verify capacity constraints after each confirmation
            assertTrue(ride.getAvailableSeats() >= 0,
                "Available seats should never be negative");
            assertTrue(ride.getAvailableSeats() <= totalSeats,
                "Available seats should never exceed total seats");
            assertEquals(totalSeats - confirmedCount, ride.getAvailableSeats(),
                "Available seats should equal total minus confirmed");
        }
        
        // Verify final state
        assertTrue(confirmedCount <= totalSeats,
            "Confirmed bookings should never exceed total seats");
        assertEquals(totalSeats - confirmedCount, ride.getAvailableSeats(),
            "Final available seats should match expected value");
    }

    /**
     * Property: Booking cancellation consistency
     * 
     * Tests that cancelling confirmed bookings properly releases seats
     * and maintains capacity consistency.
     */
    @Property(tries = 100)
    @Label("Booking cancellations maintain seat capacity consistency")
    void bookingCancellationsMaintainSeatCapacityConsistency(
            @ForAll("mediumTotalSeats") int totalSeats,
            @ForAll("bookingsToConfirm") int bookingsToConfirm,
            @ForAll("bookingsToCancel") int bookingsToCancel) {
        
        // Ensure we don't try to confirm more bookings than seats
        bookingsToConfirm = Math.min(bookingsToConfirm, totalSeats);
        // Ensure we don't try to cancel more than confirmed
        bookingsToCancel = Math.min(bookingsToCancel, bookingsToConfirm);
        
        Ride ride = createTestRide(totalSeats);
        List<RideBooking> bookings = new ArrayList<>();
        
        // Create and confirm bookings
        for (int i = 0; i < bookingsToConfirm; i++) {
            RideBooking booking = createTestBooking(ride, UUID.randomUUID());
            booking.setStatus(BookingStatus.CONFIRMED);
            ride.reserveSeat();
            bookings.add(booking);
        }
        
        // Verify state after confirmations
        assertEquals(totalSeats - bookingsToConfirm, ride.getAvailableSeats(),
            "Available seats should reflect confirmed bookings");
        
        // Cancel some bookings
        for (int i = 0; i < bookingsToCancel; i++) {
            RideBooking booking = bookings.get(i);
            booking.setStatus(BookingStatus.CANCELLED);
            ride.releaseSeat();
        }
        
        // Verify final state
        int expectedAvailableSeats = totalSeats - (bookingsToConfirm - bookingsToCancel);
        assertEquals(expectedAvailableSeats, ride.getAvailableSeats(),
            "Available seats should reflect cancellations");
        
        assertSeatCapacityInvariants(ride, totalSeats, bookingsToConfirm - bookingsToCancel);
    }

    // Helper methods and generators

    @Provide
    Arbitrary<Integer> totalSeats() {
        return Arbitraries.integers().between(1, 6);
    }

    @Provide
    Arbitrary<Integer> smallTotalSeats() {
        return Arbitraries.integers().between(1, 4);
    }

    @Provide
    Arbitrary<Integer> mediumTotalSeats() {
        return Arbitraries.integers().between(2, 6);
    }

    @Provide
    Arbitrary<Integer> numberOfRiders() {
        return Arbitraries.integers().between(1, 10);
    }

    @Provide
    Arbitrary<Integer> bookingsToConfirm() {
        return Arbitraries.integers().between(1, 5);
    }

    @Provide
    Arbitrary<Integer> bookingsToCancel() {
        return Arbitraries.integers().between(0, 3);
    }

    @Provide
    Arbitrary<List<BookingOperation>> bookingOperations() {
        return Arbitraries.of(BookingOperation.values())
                .list()
                .ofMinSize(1)
                .ofMaxSize(20);
    }

    private enum BookingOperation {
        RESERVE_SEAT,
        RELEASE_SEAT
    }

    private Ride createTestRide(int totalSeats) {
        Ride ride = new Ride();
        ride.setRideId(UUID.randomUUID());
        ride.setDriverId(UUID.randomUUID());
        ride.setStartLatitude(BigDecimal.valueOf(37.7749));
        ride.setStartLongitude(BigDecimal.valueOf(-122.4194));
        ride.setStartAddress("San Francisco, CA");
        ride.setEndLatitude(BigDecimal.valueOf(37.7849));
        ride.setEndLongitude(BigDecimal.valueOf(-122.4094));
        ride.setEndAddress("San Francisco, CA");
        ride.setDepartureTime(LocalDateTime.now().plusHours(2));
        ride.setAvailableSeats(totalSeats);
        ride.setTotalSeats(totalSeats);
        ride.setMaxDetourKm(BigDecimal.valueOf(0.5));
        ride.setStatus(RideStatus.SCHEDULED);
        ride.setBaseFare(BigDecimal.valueOf(100.00));
        return ride;
    }

    private RideBooking createTestBooking(Ride ride, UUID riderId) {
        RideBooking booking = new RideBooking();
        booking.setBookingId(UUID.randomUUID());
        booking.setRide(ride);
        booking.setRiderId(riderId);
        booking.setPickupLatitude(BigDecimal.valueOf(37.7749));
        booking.setPickupLongitude(BigDecimal.valueOf(-122.4194));
        booking.setPickupAddress("Pickup Location");
        booking.setDropoffLatitude(BigDecimal.valueOf(37.7849));
        booking.setDropoffLongitude(BigDecimal.valueOf(-122.4094));
        booking.setDropoffAddress("Dropoff Location");
        booking.setStatus(BookingStatus.PENDING);
        booking.setFareAmount(BigDecimal.valueOf(100.00));
        return booking;
    }

    private void assertSeatCapacityInvariants(Ride ride, int totalSeats, int expectedConfirmedBookings) {
        // Invariant 1: Available seats should never be negative
        assertTrue(ride.getAvailableSeats() >= 0,
            "Available seats should never be negative");
        
        // Invariant 2: Available seats should never exceed total seats
        assertTrue(ride.getAvailableSeats() <= totalSeats,
            "Available seats should never exceed total seats");
        
        // Invariant 3: Available seats should equal total seats minus confirmed bookings
        assertEquals(totalSeats - expectedConfirmedBookings, ride.getAvailableSeats(),
            "Available seats should equal total seats minus confirmed bookings");
        
        // Invariant 4: hasAvailableSeats() should be consistent with availableSeats count
        assertEquals(ride.getAvailableSeats() > 0, ride.hasAvailableSeats(),
            "hasAvailableSeats() should be consistent with availableSeats count");
    }
}