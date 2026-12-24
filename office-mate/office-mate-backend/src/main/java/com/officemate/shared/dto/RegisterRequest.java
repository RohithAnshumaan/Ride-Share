package com.officemate.shared.dto;

import com.officemate.shared.validation.PhoneNumber;
import com.officemate.shared.validation.SafeText;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request DTO for user registration.
 * Contains phone number and basic profile information.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class RegisterRequest {
    
    /**
     * Phone number for registration (E.164 format recommended)
     */
    @NotBlank(message = "Phone number is required")
    @PhoneNumber(internationalOnly = true, message = "Phone number must be in international format (e.g., +12345678900)")
    private String phoneNumber;

    /**
     * User's first name
     */
    @NotBlank(message = "First name is required")
    @SafeText(maxLength = 50, allowSpecialChars = false,
              allowedPattern = "^[a-zA-Z\\s'-]+$",
              message = "First name must contain only letters, spaces, hyphens, and apostrophes")
    @Size(min = 1, max = 50, message = "First name must be between 1 and 50 characters")
    private String firstName;

    /**
     * User's last name
     */
    @NotBlank(message = "Last name is required")
    @SafeText(maxLength = 50, allowSpecialChars = false,
              allowedPattern = "^[a-zA-Z\\s'-]+$",
              message = "Last name must contain only letters, spaces, hyphens, and apostrophes")
    @Size(min = 1, max = 50, message = "Last name must be between 1 and 50 characters")
    private String lastName;
}
