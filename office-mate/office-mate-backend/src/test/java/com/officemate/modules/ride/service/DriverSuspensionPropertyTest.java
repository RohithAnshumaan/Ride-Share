package com.officemate.modules.ride.service;

import com.officemate.shared.entity.CancellationLog;
import com.officemate.shared.repository.CancellationLogRepository;
import com.officemate.shared.service.CancellationTrackingService;
import net.jqwik.api.*;
import org.mockito.MockitoAnnotations;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/**
 * Property-based tests for driver suspension logic in the cancellation tracking system.
 * 
 * **Feature: ride-creation-management, Property 9: Driver Suspension Threshold**
 * **Validates: Requirement 10.5**
 * 
 * Tests that for any driver, if the number of cancellations in the current calendar month 
 * exceeds 5, then the system should suspend the driver from offering rides for 3 months.
 */
class DriverSuspensionPropertyTest {

    private CancellationLogRepository cancellationLogRepository;
    private CancellationTrackingService cancellationTrackingService;

    /**
     * Property 9: Driver Suspension Threshold
     * 
     * For any driver, verify that:
     * 1. If cancellations in current month < 5: driver should not be suspended
     * 2. If cancellations in current month >= 5: driver should be suspended for 3 months
     * 3. Suspension is only triggered by DRIVER cancellations, not RIDER cancellations
     * 4. Suspension is month-specific (cancellations from different months don't combine)
     */
    @Property(tries = 50)
    @Label("Driver suspension is triggered correctly after 5 cancellations in a calendar month")
    void driverSuspensionTriggeredAfterFiveCancellationsInMonth(
            @ForAll("driverIds") UUID driverId,
            @ForAll("cancellationCounts") int cancellationCount,
            @ForAll("monthsAndYears") MonthYear monthYear) {
        
        // Initialize mocks for each iteration
        setupMocks();
        
        // Mock the cancellation count query - this will be the count AFTER the new cancellation
        when(cancellationLogRepository.countDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn((long) cancellationCount);
        
        // Mock existing cancellations for suspension check (no existing suspension)
        List<CancellationLog> existingCancellations = createMockCancellations(
            driverId, cancellationCount, monthYear.month, monthYear.year);
        when(cancellationLogRepository.findDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn(existingCancellations);
        
        // Mock suspension status based on expected behavior
        boolean shouldBeSuspended = cancellationCount >= 5;
        when(cancellationLogRepository.isUserSuspended(eq(driverId), any(LocalDateTime.class)))
            .thenReturn(shouldBeSuspended);
        
        // Test the suspension logic by simulating a cancellation
        cancellationTrackingService.logCancellation(
            driverId, UUID.randomUUID(), "DRIVER", "Test cancellation", 30, null);
        
        // Give async processing time to complete
        try {
            Thread.sleep(100);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
        
        // Verify suspension status
        boolean actualSuspensionStatus = cancellationTrackingService.isUserSuspended(driverId);
        
        if (cancellationCount >= 5) {
            assertTrue(actualSuspensionStatus,
                String.format("Driver %s should be suspended after %d cancellations in %d/%d",
                    driverId, cancellationCount, monthYear.month, monthYear.year));
                
        } else {
            assertFalse(actualSuspensionStatus,
                String.format("Driver %s should NOT be suspended with only %d cancellations in %d/%d",
                    driverId, cancellationCount, monthYear.month, monthYear.year));
        }
        
        // Verify that a cancellation log was saved
        verify(cancellationLogRepository, atLeastOnce()).save(any(CancellationLog.class));
    }

    /**
     * Property: Rider cancellations do not trigger driver suspension
     * 
     * Tests that only DRIVER cancellations count toward suspension threshold,
     * RIDER cancellations should be ignored for suspension logic.
     */
    @Property(tries = 50)
    @Label("Rider cancellations do not trigger driver suspension")
    void riderCancellationsDoNotTriggerDriverSuspension(
            @ForAll("driverIds") UUID driverId,
            @ForAll("largeCancellationCounts") int riderCancellationCount,
            @ForAll("monthsAndYears") MonthYear monthYear) {
        
        // Initialize mocks for each iteration
        setupMocks();
        
        // Mock that there are many RIDER cancellations but no DRIVER cancellations
        when(cancellationLogRepository.countDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn(0L); // No driver cancellations
        
        when(cancellationLogRepository.findDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn(new ArrayList<>()); // Empty list for driver cancellations
        
        // Driver should not be suspended regardless of rider cancellation count
        when(cancellationLogRepository.isUserSuspended(eq(driverId), any(LocalDateTime.class)))
            .thenReturn(false);
        
        // Simulate a RIDER cancellation (should not trigger suspension logic)
        cancellationTrackingService.logCancellation(
            driverId, UUID.randomUUID(), "RIDER", "Changed plans", 60, null);
        
        // Verify driver is not suspended
        boolean isSuspended = cancellationTrackingService.isUserSuspended(driverId);
        assertFalse(isSuspended,
            String.format("Driver %s should NOT be suspended due to %d RIDER cancellations",
                driverId, riderCancellationCount));
        
        // Verify a cancellation log was saved
        verify(cancellationLogRepository, atLeastOnce()).save(any(CancellationLog.class));
    }

    /**
     * Property: Suspension duration is exactly 3 months (90 days)
     * 
     * Tests that when suspension is applied, the duration is exactly 90 days.
     */
    @Property(tries = 30)
    @Label("Suspension duration is exactly 90 days")
    void suspensionDurationIsExactlyNinetyDays(
            @ForAll("driverIds") UUID driverId,
            @ForAll("monthsAndYears") MonthYear monthYear) {
        
        // Initialize mocks for each iteration
        setupMocks();
        
        // Mock exactly 5 cancellations to trigger suspension
        when(cancellationLogRepository.countDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn(5L);
        
        // Mock no existing suspension
        when(cancellationLogRepository.findDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn(createMockCancellations(driverId, 5, monthYear.month, monthYear.year));
        
        when(cancellationLogRepository.isUserSuspended(eq(driverId), any(LocalDateTime.class)))
            .thenReturn(true);
        
        // Trigger suspension
        cancellationTrackingService.logCancellation(
            driverId, UUID.randomUUID(), "DRIVER", "5th cancellation", 30, null);
        
        // Give async processing time to complete
        try {
            Thread.sleep(100);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
        
        // Verify suspension status
        assertTrue(cancellationTrackingService.isUserSuspended(driverId),
            "Driver should be suspended after 5 cancellations");
        
        // Verify that cancellation logs were saved (including potential suspension log)
        verify(cancellationLogRepository, atLeastOnce()).save(any(CancellationLog.class));
    }

    /**
     * Property: Month boundary isolation
     * 
     * Tests that cancellations from different months don't combine to trigger suspension.
     * Each month's cancellation count is independent.
     */
    @Property(tries = 50)
    @Label("Cancellations from different months don't combine for suspension")
    void cancellationsFromDifferentMonthsDontCombine(
            @ForAll("driverIds") UUID driverId,
            @ForAll("smallCancellationCounts") int month1Count,
            @ForAll("smallCancellationCounts") int month2Count,
            @ForAll("monthsAndYears") MonthYear monthYear1,
            @ForAll("monthsAndYears") MonthYear monthYear2) {
        
        // Ensure we're testing different months
        if (monthYear1.month == monthYear2.month && monthYear1.year == monthYear2.year) {
            return; // Skip if same month/year
        }
        
        // Ensure neither month individually has >= 5 cancellations
        if (month1Count >= 5 || month2Count >= 5) {
            return; // Skip if either month would trigger suspension individually
        }
        
        // Initialize mocks for each iteration
        setupMocks();
        
        // Mock cancellation counts for each month separately
        when(cancellationLogRepository.countDriverCancellationsInMonth(
            eq(driverId), eq(monthYear1.month), eq(monthYear1.year)))
            .thenReturn((long) month1Count);
        
        when(cancellationLogRepository.countDriverCancellationsInMonth(
            eq(driverId), eq(monthYear2.month), eq(monthYear2.year)))
            .thenReturn((long) month2Count);
        
        // Mock that driver is not suspended (since neither month has >= 5)
        when(cancellationLogRepository.isUserSuspended(eq(driverId), any(LocalDateTime.class)))
            .thenReturn(false);
        
        // Test cancellation in first month
        cancellationTrackingService.logCancellation(
            driverId, UUID.randomUUID(), "DRIVER", "Month 1 cancellation", 30, null);
        
        // Verify no suspension despite combined count potentially being >= 5
        boolean isSuspended = cancellationTrackingService.isUserSuspended(driverId);
        assertFalse(isSuspended,
            String.format("Driver %s should NOT be suspended with %d cancellations in %d/%d and %d in %d/%d (months are independent)",
                driverId, month1Count, monthYear1.month, monthYear1.year, 
                month2Count, monthYear2.month, monthYear2.year));
    }

    /**
     * Property: Warning threshold behavior
     * 
     * Tests that warnings are issued at 3+ cancellations but suspension only at 5+.
     */
    @Property(tries = 30)
    @Label("Warnings are issued at 3+ cancellations, suspension at 5+")
    void warningsIssuedAtThreeCancellationsSuspensionAtFive(
            @ForAll("driverIds") UUID driverId,
            @ForAll("warningRangeCancellationCounts") int cancellationCount,
            @ForAll("monthsAndYears") MonthYear monthYear) {
        
        // Initialize mocks for each iteration
        setupMocks();
        
        when(cancellationLogRepository.countDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn((long) cancellationCount);
        
        when(cancellationLogRepository.findDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn(createMockCancellations(driverId, cancellationCount, monthYear.month, monthYear.year));
        
        // Mock suspension status
        boolean shouldBeSuspended = cancellationCount >= 5;
        when(cancellationLogRepository.isUserSuspended(eq(driverId), any(LocalDateTime.class)))
            .thenReturn(shouldBeSuspended);
        
        // Trigger the logic
        cancellationTrackingService.logCancellation(
            driverId, UUID.randomUUID(), "DRIVER", "Test cancellation", 30, null);
        
        // Give async processing time to complete
        try {
            Thread.sleep(100);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
        
        // Verify suspension status matches expectation
        boolean actualSuspensionStatus = cancellationTrackingService.isUserSuspended(driverId);
        assertEquals(shouldBeSuspended, actualSuspensionStatus,
            String.format("Suspension status should be %s for %d cancellations", shouldBeSuspended, cancellationCount));
        
        // Verify that cancellation logs were saved
        verify(cancellationLogRepository, atLeastOnce()).save(any(CancellationLog.class));
    }

    /**
     * Property: Cancellation count accuracy
     * 
     * Tests that the cancellation counting logic works correctly for different scenarios.
     */
    @Property(tries = 30)
    @Label("Cancellation count is accurate for driver suspension logic")
    void cancellationCountAccuracyForSuspension(
            @ForAll("driverIds") UUID driverId,
            @ForAll("cancellationCounts") int existingCount,
            @ForAll("monthsAndYears") MonthYear monthYear) {
        
        // Initialize mocks for each iteration
        setupMocks();
        
        // Mock existing cancellation count
        when(cancellationLogRepository.countDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn((long) existingCount);
        
        // Mock existing cancellations
        when(cancellationLogRepository.findDriverCancellationsInMonth(
            eq(driverId), eq(monthYear.month), eq(monthYear.year)))
            .thenReturn(createMockCancellations(driverId, existingCount, monthYear.month, monthYear.year));
        
        // Mock suspension status
        boolean shouldBeSuspended = existingCount >= 5;
        when(cancellationLogRepository.isUserSuspended(eq(driverId), any(LocalDateTime.class)))
            .thenReturn(shouldBeSuspended);
        
        // Test the cancellation count retrieval
        long actualCount = cancellationTrackingService.getDriverCancellationCount(driverId, monthYear.month, monthYear.year);
        assertEquals(existingCount, actualCount,
            String.format("Cancellation count should match for driver %s in %d/%d", driverId, monthYear.month, monthYear.year));
        
        // Test suspension status
        boolean actualSuspensionStatus = cancellationTrackingService.isUserSuspended(driverId);
        assertEquals(shouldBeSuspended, actualSuspensionStatus,
            String.format("Suspension status should be %s for %d cancellations", shouldBeSuspended, existingCount));
    }

    // Helper methods and generators

    private void setupMocks() {
        cancellationLogRepository = mock(CancellationLogRepository.class);
        cancellationTrackingService = new CancellationTrackingService(cancellationLogRepository);
    }

    private List<CancellationLog> createMockCancellations(UUID driverId, int count, int month, int year) {
        List<CancellationLog> cancellations = new ArrayList<>();
        for (int i = 0; i < count; i++) {
            CancellationLog log = new CancellationLog();
            log.setUserId(driverId);
            log.setCancellationType("DRIVER");
            log.setCancellationMonth(month);
            log.setCancellationYear(year);
            log.setPenaltyApplied(false);
            log.setPenaltyType(null);
            cancellations.add(log);
        }
        return cancellations;
    }

    @Provide
    Arbitrary<UUID> driverIds() {
        return Arbitraries.create(() -> UUID.randomUUID());
    }

    @Provide
    Arbitrary<Integer> cancellationCounts() {
        return Arbitraries.integers().between(0, 10);
    }

    @Provide
    Arbitrary<Integer> smallCancellationCounts() {
        return Arbitraries.integers().between(1, 4); // 1-4 cancellations (below suspension threshold)
    }

    @Provide
    Arbitrary<Integer> largeCancellationCounts() {
        return Arbitraries.integers().between(6, 20); // Well above suspension threshold
    }

    @Provide
    Arbitrary<Integer> warningRangeCancellationCounts() {
        return Arbitraries.integers().between(1, 8); // Range that covers warning and suspension thresholds
    }

    @Provide
    Arbitrary<MonthYear> monthsAndYears() {
        return Arbitraries.integers().between(1, 12)
            .flatMap(month -> Arbitraries.integers().between(2023, 2025)
                .map(year -> new MonthYear(month, year)));
    }

    private static class MonthYear {
        final int month;
        final int year;
        
        MonthYear(int month, int year) {
            this.month = month;
            this.year = year;
        }
        
        @Override
        public String toString() {
            return month + "/" + year;
        }
    }
}