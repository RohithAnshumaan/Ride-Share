# Officemate Backend - API Curl Commands

Base URL: `http://localhost:8080`

## Important: Windows PowerShell Users

For Windows PowerShell, use **single quotes** for the JSON body and escape inner quotes with backslash:
```powershell
curl -X POST http://localhost:8080/auth/register -H "Content-Type: application/json" -d '{\"phoneNumber\": \"+12025551234\"}'
```

Or use `Invoke-RestMethod` (recommended for Windows):
```powershell
Invoke-RestMethod -Uri http://localhost:8080/auth/register -Method POST -ContentType "application/json" -Body '{"phoneNumber": "+12025551234", "countryCode": "US"}'
```

---

## Health Check

```bash
# Application health check
curl http://localhost:8080/actuator/health

# Auth service health
curl http://localhost:8080/auth/health
```

---

## Authentication APIs

### 1. Register New User

**Windows PowerShell:**
```powershell
curl -X POST http://localhost:8080/auth/register -H "Content-Type: application/json" -d '{\"phoneNumber\": \"+12025551234\", \"firstName\": \"John\", \"lastName\": \"Doe\"}'
```

**Linux/Mac/Git Bash:**
```bash
curl -X POST http://localhost:8080/auth/register -H "Content-Type: application/json" -d '{"phoneNumber": "+12025551234", "firstName": "John", "lastName": "Doe"}'
```

### 2. Verify Mobile OTP (Registration)
```bash
curl -X POST http://localhost:8080/auth/verify-mobile-otp -H "Content-Type: application/json" -d "{\"phoneNumber\": \"+12025551234\", \"otp\": \"123456\"}"
```

### 3. Login
```bash
curl -X POST http://localhost:8080/auth/login -H "Content-Type: application/json" -d "{\"phoneNumber\": \"+12025551234\"}"
```

### 4. Verify Login OTP
```bash
curl -X POST http://localhost:8080/auth/verify-login-otp -H "Content-Type: application/json" -d "{\"phoneNumber\": \"+12025551234\", \"otp\": \"123456\"}"
```

### 5. Refresh Token
```bash
curl -X POST http://localhost:8080/auth/refresh -H "Content-Type: application/json" -d "{\"refreshToken\": \"your-refresh-token-here\"}"
```

### 6. Logout
```bash
curl -X POST http://localhost:8080/auth/logout -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 7. Add Corporate Email
```bash
curl -X POST http://localhost:8080/auth/add-corporate-email -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"corporateEmail\": \"user@company.com\"}"
```

### 8. Verify Email OTP
```bash
curl -X POST http://localhost:8080/auth/verify-email-otp -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"otp\": \"123456\"}"
```

### 9. Resend Email OTP
```bash
curl -X POST http://localhost:8080/auth/resend-email-otp -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 10. Update Corporate Email
```bash
curl -X POST http://localhost:8080/auth/update-corporate-email -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"newEmail\": \"newemail@company.com\"}"
```

---

## Profile APIs

### 1. Get User Profile
```bash
curl -X GET http://localhost:8080/users/{userId}/profile -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 2. Create/Update User Profile
```bash
curl -X POST http://localhost:8080/users/{userId}/profile -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"firstName\": \"John\", \"lastName\": \"Doe\", \"dateOfBirth\": \"1990-01-01\", \"gender\": \"MALE\"}"
```

### 3. Get Rider Profile
```bash
curl -X GET http://localhost:8080/users/{userId}/profile/rider -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 4. Create/Update Rider Profile
```bash
curl -X POST http://localhost:8080/users/{userId}/profile/rider -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"genderPreference\": \"NO_PREFERENCE\", \"vehicleTypePreferences\": [\"SEDAN\", \"SUV\"]}"
```

### 5. Get Driver Profile
```bash
curl -X GET http://localhost:8080/users/{userId}/profile/driver -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 6. Create/Update Driver Profile
```bash
curl -X POST http://localhost:8080/users/{userId}/profile/driver -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"licenseNumber\": \"DL123456\", \"licenseExpiryDate\": \"2025-12-31\", \"vehicleType\": \"SEDAN\", \"vehicleMake\": \"Toyota\", \"vehicleModel\": \"Camry\", \"vehicleYear\": 2020, \"vehicleColor\": \"Black\", \"vehiclePlateNumber\": \"ABC123\"}"
```

---

## Wallet APIs

### 1. Get Wallet Status
```bash
curl -X GET http://localhost:8080/users/{userId}/wallet -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 2. Add Payment Method
```bash
curl -X POST http://localhost:8080/users/{userId}/wallet/payment-methods -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"paymentMethodType\": \"CREDIT_CARD\", \"cardNumber\": \"4111111111111111\", \"expiryMonth\": 12, \"expiryYear\": 2025, \"cvv\": \"123\", \"cardHolderName\": \"John Doe\"}"
```

### 3. Configure Auto-Reload
```bash
curl -X PUT http://localhost:8080/users/{userId}/wallet/auto-reload -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"enabled\": true, \"threshold\": 10.00, \"reloadAmount\": 50.00}"
```

### 4. Link Bank Account
```bash
curl -X POST http://localhost:8080/users/{userId}/wallet/bank-account -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"accountNumber\": \"1234567890\", \"routingNumber\": \"021000021\", \"accountHolderName\": \"John Doe\"}"
```

---

## Safety APIs

### 1. Add Emergency Contact
```bash
curl -X POST http://localhost:8080/users/{userId}/emergency-contacts -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"name\": \"Jane Doe\", \"phoneNumber\": \"+12025559876\", \"relationship\": \"SPOUSE\"}"
```

### 2. Get Emergency Contacts
```bash
curl -X GET http://localhost:8080/users/{userId}/emergency-contacts -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 3. Update Emergency Contact
```bash
curl -X PUT http://localhost:8080/users/{userId}/emergency-contacts/{contactId} -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"name\": \"Jane Smith\", \"phoneNumber\": \"+12025559876\", \"relationship\": \"SPOUSE\"}"
```

### 4. Delete Emergency Contact
```bash
curl -X DELETE http://localhost:8080/users/{userId}/emergency-contacts/{contactId} -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 5. Add Family Sharing Contact
```bash
curl -X POST http://localhost:8080/users/{userId}/family-sharing -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"name\": \"John Doe Jr\", \"phoneNumber\": \"+12025555678\", \"relationship\": \"CHILD\"}"
```

### 6. Get Family Sharing Contacts
```bash
curl -X GET http://localhost:8080/users/{userId}/family-sharing -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 7. Update Family Sharing Contact
```bash
curl -X PUT http://localhost:8080/users/{userId}/family-sharing/{sharingId} -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"name\": \"John Doe Jr\", \"phoneNumber\": \"+12025555678\", \"relationship\": \"CHILD\"}"
```

### 8. Delete Family Sharing Contact
```bash
curl -X DELETE http://localhost:8080/users/{userId}/family-sharing/{sharingId} -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 9. Get Safety Settings
```bash
curl -X GET http://localhost:8080/users/{userId}/safety-settings -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 10. Update Safety Settings
```bash
curl -X PUT http://localhost:8080/users/{userId}/safety-settings -H "Authorization: Bearer YOUR_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"shareLocationEnabled\": true, \"emergencyAlertsEnabled\": true, \"rideTrackingEnabled\": true}"
```

---

## Security Management APIs

### 1. Check CAPTCHA Requirement
```bash
curl -X POST http://localhost:8080/security/captcha/check -H "Content-Type: application/json" -d "{\"identifier\": \"+12025551234\"}"
```

### 2. Verify CAPTCHA
```bash
curl -X POST http://localhost:8080/security/captcha/verify -H "Content-Type: application/json" -d "{\"identifier\": \"+12025551234\", \"captchaResponse\": \"captcha-token-here\"}"
```

### 3. Check Lockout Status
```bash
curl -X GET http://localhost:8080/security/lockout/status/{identifier}
```

### 4. Get Risk Assessment
```bash
curl -X GET http://localhost:8080/security/risk-assessment/{userId} -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 5. Unlock Account (Admin)
```bash
curl -X POST http://localhost:8080/security/admin/unlock -H "Authorization: Bearer ADMIN_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"identifier\": \"+12025551234\"}"
```

### 6. Reset Rate Limit (Admin)
```bash
curl -X POST http://localhost:8080/security/admin/reset-rate-limit -H "Authorization: Bearer ADMIN_ACCESS_TOKEN" -H "Content-Type: application/json" -d "{\"identifier\": \"+12025551234\"}"
```

### 7. Get Rate Limit Status
```bash
curl -X GET http://localhost:8080/security/rate-limit/status/{identifier}
```

---

## Quick Test Flow

### Complete Registration & Login Flow
```bash
# 1. Register
curl -X POST http://localhost:8080/auth/register -H "Content-Type: application/json" -d "{\"phoneNumber\": \"+12025551234\", \"countryCode\": \"US\"}"

# 2. Verify OTP (use OTP from logs/console)
curl -X POST http://localhost:8080/auth/verify-mobile-otp -H "Content-Type: application/json" -d "{\"phoneNumber\": \"+12025551234\", \"otp\": \"123456\"}"

# 3. Login
curl -X POST http://localhost:8080/auth/login -H "Content-Type: application/json" -d "{\"phoneNumber\": \"+12025551234\"}"

# 4. Verify Login OTP (use OTP from logs/console)
curl -X POST http://localhost:8080/auth/verify-login-otp -H "Content-Type: application/json" -d "{\"phoneNumber\": \"+12025551234\", \"otp\": \"123456\"}"
```

---

## Notes

1. Replace `{userId}` with actual user ID (UUID format)
2. Replace `YOUR_ACCESS_TOKEN` with the JWT token received from login/register
3. Replace `ADMIN_ACCESS_TOKEN` with admin JWT token
4. All authenticated endpoints require `Authorization: Bearer TOKEN` header
5. Phone numbers should be in E.164 format (e.g., +12025551234 for US numbers)
6. Dates should be in ISO format (YYYY-MM-DD)
7. All commands are single-line for easy copy-paste
8. JSON strings use escaped quotes for shell compatibility

## Common Response Codes

- `200 OK` - Request successful
- `201 Created` - Resource created successfully
- `204 No Content` - Request successful, no content to return
- `400 Bad Request` - Invalid request data
- `401 Unauthorized` - Missing or invalid authentication
- `403 Forbidden` - Insufficient permissions
- `404 Not Found` - Resource not found
- `429 Too Many Requests` - Rate limit exceeded
- `500 Internal Server Error` - Server error
