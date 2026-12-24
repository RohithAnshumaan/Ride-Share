package com.officemate.modules.profile.controller;

import com.officemate.modules.profile.entity.DriverProfile;
import com.officemate.modules.profile.service.DriverProfileService;
import com.officemate.modules.profile.service.RiderProfileService;
import com.officemate.modules.profile.service.UserProfileService;
import com.officemate.shared.dto.DriverProfileResponse;
import com.officemate.shared.dto.RiderProfileResponse;
import com.officemate.shared.enums.VehicleType;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContext;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ProfileControllerTest {

    @Mock
    private UserProfileService userProfileService;

    @Mock
    private DriverProfileService driverProfileService;

    @Mock
    private RiderProfileService riderProfileService;

    @InjectMocks
    private ProfileController profileController;

    @Mock
    private Authentication authentication;

    @Mock
    private SecurityContext securityContext;

    private UUID userId;

    @BeforeEach
    void setUp() {
        userId = UUID.randomUUID();
        // Removed unnecessary stubbing for getDriverProfile and getRiderProfile tests
        // when(securityContext.getAuthentication()).thenReturn(authentication);
        // SecurityContextHolder.setContext(securityContext);
    }

    @Test
    void getDriverProfile_Success() {
        // Given
        DriverProfile driverProfile = DriverProfile.builder()
                .driverId(userId)
                .licenseNumber("DL123456")
                .licenseExpiry(LocalDate.now().plusYears(1))
                .licenseVerified(true)
                .maxDetourDistance(500)
                .vehicleType(VehicleType.CAR)
                .vehicleMake("Toyota")
                .vehicleModel("Camry")
                .vehicleYear(2020)
                .licensePlate("ABC-1234")
                .vehicleCapacity(4)
                .build();
        
        driverProfile.setCreatedAt(LocalDateTime.now());
        driverProfile.setUpdatedAt(LocalDateTime.now());

        when(driverProfileService.getDriverProfile(userId)).thenReturn(driverProfile);
        
        // When
        ResponseEntity<DriverProfileResponse> response = profileController.getDriverProfile(userId.toString());

        // Then
        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertNotNull(response.getBody());
        assertEquals(userId.toString(), response.getBody().getDriverId());
        assertEquals("DL123456", response.getBody().getLicenseNumber());
        assertEquals("Toyota", response.getBody().getVehicleMake());
        verify(driverProfileService).getDriverProfile(userId);
    }

    @Test
    void getRiderProfile_Success() {
        // Given
        RiderProfileResponse riderProfileResponse = RiderProfileResponse.builder()
                .riderId(userId.toString())
                .hasGenderPreference(false)
                .createdAt(LocalDateTime.now())
                .build();

        when(riderProfileService.getRiderProfile(userId)).thenReturn(riderProfileResponse);

        // When
        ResponseEntity<RiderProfileResponse> response = profileController.getRiderProfile(userId.toString());

        // Then
        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertNotNull(response.getBody());
        assertEquals(userId.toString(), response.getBody().getRiderId());
        verify(riderProfileService).getRiderProfile(userId);
    }
}
