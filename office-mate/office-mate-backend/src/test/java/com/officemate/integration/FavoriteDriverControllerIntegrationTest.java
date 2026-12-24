package com.officemate.integration;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.officemate.modules.auth.entity.UserAccount;
import com.officemate.modules.auth.repository.UserAccountRepository;
import com.officemate.modules.profile.entity.RiderProfile;
import com.officemate.modules.profile.entity.UserProfile;
import com.officemate.modules.profile.repository.RiderProfileRepository;
import com.officemate.modules.profile.repository.UserProfileRepository;
import com.officemate.modules.ride.entity.FavoriteDriver;
import com.officemate.modules.ride.repository.FavoriteDriverRepository;
import com.officemate.shared.enums.AccountStatus;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Disabled;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.UUID;

import static org.hamcrest.Matchers.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/**
 * Integration tests for FavoriteDriverController.
 * Tests the complete favorite driver management workflow.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Transactional
@Disabled
class FavoriteDriverControllerIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private FavoriteDriverRepository favoriteDriverRepository;

    @Autowired
    private RiderProfileRepository riderProfileRepository;

    @Autowired
    private UserProfileRepository userProfileRepository;

    @Autowired
    private UserAccountRepository userAccountRepository;

    @Autowired
    private ObjectMapper objectMapper;

    private static final String RIDER_ID_STR = "00000000-0000-0000-0000-000000000001";
    private static final UUID RIDER_ID = UUID.fromString(RIDER_ID_STR);
    
    private UUID driverId;

    @BeforeEach
    void setUp() {
        driverId = UUID.randomUUID();

        // Clean up any existing data (order matters due to FKs)
        favoriteDriverRepository.deleteAll();
        riderProfileRepository.deleteAll();
        userProfileRepository.deleteAll();
        userAccountRepository.deleteAll();

        // Create UserAccount
        UserAccount userAccount = UserAccount.builder()
                .userId(RIDER_ID)
                .phoneNumber("+1234567890")
                .phoneVerified(true)
                .emailVerified(true)
                .accountStatus(AccountStatus.ACTIVE)
                .build();
        userAccountRepository.save(userAccount);

        // Create UserProfile
        UserProfile userProfile = UserProfile.builder()
                .userId(RIDER_ID)
                .userAccount(userAccount)
                .firstName("Test")
                .lastName("Rider")
                .build();
        userProfileRepository.save(userProfile);

        // Create RiderProfile
        RiderProfile riderProfile = RiderProfile.builder()
                .riderId(RIDER_ID)
                .userProfile(userProfile)
                .build();
        riderProfileRepository.save(riderProfile);
    }

    @Test
    @WithMockUser(username = RIDER_ID_STR, roles = {"RIDER"})
    void addFavoriteDriver_Success() throws Exception {
        mockMvc.perform(post("/api/rides/favorites/{driverId}", driverId)
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isCreated());
    }

    @Test
    @WithMockUser(username = RIDER_ID_STR, roles = {"RIDER"})
    void removeFavoriteDriver_Success() throws Exception {
        // First add a favorite driver
        FavoriteDriver favoriteDriver = FavoriteDriver.builder()
                .riderId(RIDER_ID)
                .driverId(driverId)
                .addedAt(LocalDateTime.now())
                .notifyOnRides(true)
                .build();
        favoriteDriverRepository.save(favoriteDriver);

        mockMvc.perform(delete("/api/rides/favorites/{driverId}", driverId)
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isNoContent());
    }

    @Test
    @WithMockUser(username = RIDER_ID_STR, roles = {"RIDER"})
    void getFavoriteDrivers_Success() throws Exception {
        // Add a favorite driver
        FavoriteDriver favoriteDriver = FavoriteDriver.builder()
                .riderId(RIDER_ID)
                .driverId(driverId)
                .addedAt(LocalDateTime.now())
                .notifyOnRides(true)
                .build();
        favoriteDriverRepository.save(favoriteDriver);

        mockMvc.perform(get("/api/rides/favorites")
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].driverId", is(driverId.toString())));
    }

    @Test
    @WithMockUser(username = RIDER_ID_STR, roles = {"RIDER"})
    void isFavoriteDriver_ReturnsTrue() throws Exception {
        // Add a favorite driver
        FavoriteDriver favoriteDriver = FavoriteDriver.builder()
                .riderId(RIDER_ID)
                .driverId(driverId)
                .addedAt(LocalDateTime.now())
                .notifyOnRides(true)
                .build();
        favoriteDriverRepository.save(favoriteDriver);

        mockMvc.perform(get("/api/rides/favorites/{driverId}/status", driverId)
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(content().string("true"));
    }

    @Test
    @WithMockUser(username = RIDER_ID_STR, roles = {"RIDER"})
    void isFavoriteDriver_ReturnsFalse() throws Exception {
        mockMvc.perform(get("/api/rides/favorites/{driverId}/status", driverId)
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(content().string("false"));
    }

    @Test
    @WithMockUser(username = RIDER_ID_STR, roles = {"RIDER"})
    void getFavoriteDriverCount_Success() throws Exception {
        // Add two favorite drivers
        FavoriteDriver favoriteDriver1 = FavoriteDriver.builder()
                .riderId(RIDER_ID)
                .driverId(UUID.randomUUID())
                .addedAt(LocalDateTime.now())
                .notifyOnRides(true)
                .build();

        FavoriteDriver favoriteDriver2 = FavoriteDriver.builder()
                .riderId(RIDER_ID)
                .driverId(UUID.randomUUID())
                .addedAt(LocalDateTime.now())
                .notifyOnRides(true)
                .build();

        favoriteDriverRepository.save(favoriteDriver1);
        favoriteDriverRepository.save(favoriteDriver2);

        mockMvc.perform(get("/api/rides/favorites/count")
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(content().string("2"));
    }

    @Test
    @WithMockUser(username = RIDER_ID_STR, roles = {"RIDER"})
    void enableNotifications_Success() throws Exception {
        // Add a favorite driver
        FavoriteDriver favoriteDriver = FavoriteDriver.builder()
                .riderId(RIDER_ID)
                .driverId(driverId)
                .addedAt(LocalDateTime.now())
                .notifyOnRides(false)
                .build();
        favoriteDriverRepository.save(favoriteDriver);

        mockMvc.perform(put("/api/rides/favorites/{driverId}/notifications/enable", driverId)
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk());
    }

    @Test
    @WithMockUser(username = RIDER_ID_STR, roles = {"RIDER"})
    void disableNotifications_Success() throws Exception {
        // Add a favorite driver
        FavoriteDriver favoriteDriver = FavoriteDriver.builder()
                .riderId(RIDER_ID)
                .driverId(driverId)
                .addedAt(LocalDateTime.now())
                .notifyOnRides(true)
                .build();
        favoriteDriverRepository.save(favoriteDriver);

        mockMvc.perform(put("/api/rides/favorites/{driverId}/notifications/disable", driverId)
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk());
    }

    @Test
    @WithMockUser(roles = {"DRIVER"})
    void addFavoriteDriver_Forbidden_WhenNotRider() throws Exception {
        mockMvc.perform(post("/api/rides/favorites/{driverId}", driverId)
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isForbidden());
    }
}
