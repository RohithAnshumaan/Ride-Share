# Corporate Ride Share

A comprehensive Flutter-based ride-sharing application designed for corporate environments, enabling seamless transportation coordination between riders and drivers.

## Features

- **Dual User Roles**: Support for both riders and drivers with role-specific functionalities
- **Real-time GPS Tracking**: Live location tracking for rides in progress (Mocked)
- **Ride Booking & Management**: Complete ride lifecycle management from booking to completion
- **Payment Integration**: Secure wallet system with fund management (Mocked)
- **Profile Management**: Comprehensive user profiles with verification
- **Emergency Contacts**: Safety features for riders and drivers
- **Family Sharing**: Account sharing capabilities for family members

## Tech Stack

- **Frontend**: Flutter (Dart)
- **Maps Integration**: Google Maps API
- **Networking**: Dio HTTP client
- **Local Storage**: Flutter Secure Storage

## Setup Instructions

### Prerequisites

- Flutter SDK (version 3.9.2 or higher)
- Dart SDK (version 3.9.2 or higher)
- Android Studio / Xcode for platform-specific development
- Google Cloud Console account for Maps API

## Install Android Studio
1. Download Android Studio from [developer.android.com/studio](https://developer.android.com/studio).
2. Run the installer and follow the setup wizard.
3. During installation, ensure you install:
   - Android SDK
   - Android SDK Platform-Tools
   - Android Emulator
   - A recent Android API (e.g., API 33 or above)

## Set Up an Android Emulator
1. Open Android Studio.
2. Go to **More Actions > Virtual Device Manager**.
3. Add a latest device or use the existing devices (Eg. Pixel 6 pro).
5. Finish setup and start the emulator.


### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd ride_share
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Environment Variables**

   Create a `.env` file in the project root and add the following API keys:

   ```env
   GOOGLE_MAPS_API_KEY=your_google_maps_api_key_here
   ```

   **Important**: Replace `your_google_maps_api_key_here` with your actual Google Maps API key obtained from Google Cloud Console.

   - Enable the following APIs in Google Cloud Console:
     - Maps SDK for Android
     - Directions API
     - Places API (New and Legacy)
     - Geocoding API

4. **Configure API Restrictions (For Production)**

   For security, restrict your Google Maps API key to:
   - Your Android app package name
   - Your iOS bundle identifier
   - HTTP referrers for web (if applicable)

5. **Check the available emulators**

   ```bash
   flutter emulators
   ```

6. **Launch a specific emulator**

   ```bash
   flutter emulators --launch <emulator_id>
   ```

5. **Run the application (Choose the emulator as the device)**

   ```bash
   flutter run
   ```

### Platform-Specific Setup

#### Android
- Ensure `android/app/build.gradle` has the correct package name
- Add your API key to `android/app/src/main/AndroidManifest.xml`

## Project Structure

```
ride_share/
├── android/                    # Android platform-specific code
│   ├── app/
│   │   ├── build.gradle.kts
│   │   └── src/main/
│   └── gradle/wrapper/
├── ios/                        # iOS platform-specific code
│   ├── Flutter/
│   ├── Runner/
│   └── Runner.xcodeproj/
├── lib/                        # Main Flutter application code
│   ├── main.dart              # Application entry point
│   ├── common/                # Shared components
│   │   ├── models/           # Data models
│   │   ├── services/         # Business logic services
│   │   └── widgets/          # Reusable UI components
│   ├── config/               # Configuration files
│   │   └── api_config.dart   # API configuration
│   └── features/             # Feature-specific modules
│       ├── auth/             # Authentication
│       ├── home/             # Main dashboard
│       ├── MyRides/          # Ride/Booking management
│       ├── onboarding/       # User onboarding
│       ├── profile/          # User profile management
│       └── wallet/           # Payment and wallet
├── assets/                    # Static assets (images, icons)
├── build/                     # Build artifacts (auto-generated)
├── linux/                     # Linux desktop support
├── macos/                     # macOS desktop support
├── web/                       # Web platform support
├── windows/                   # Windows desktop support
├── analysis_options.yaml      # Dart/Flutter analysis configuration
├── pubspec.yaml              # Flutter project dependencies
├── .env                      # Environment variables (API keys)
├── .gitignore               # Git ignore rules
└── README.md                # Project documentation
```

### Architecture Overview

- **MVVM Pattern**: Model-View-ViewModel architecture for clean separation of concerns
- **Service Layer**: Centralized business logic in service classes
- **Widget Composition**: Modular, reusable UI components
- **Feature Modules**: Organized by functionality for maintainability

## Known Issues & Development Notes

### Backend Integration Issues (***IMPORTANT***)

- **Permission System**: Need to add `ROLE_RIDER` and `ROLE_DRIVER` to permissions list in SessionManagementService.
- **Error Handling**: APIs currently return status code 500 without detailed error messages. Need proper error propagation. For example, when account gets suspended for cancelling too many times, creating new ride gives me status 500 error instead of giving what the error is.

- **Profile Image Storage**: Need to Integrate image storage system for storing and displaying profile image.

- **Profile API**: Need to implement GET endpoint for retrieving driver/rider profile information.

### Ride Management Issues

- **Ride Creation Inconsistency**: When creating rides from preferences (driver perspective), seats are reduced by 1, but normal ride creation doesn't follow this pattern
- **Status Update Complexity**: Ride status transitions are unclear when multiple pickup points exist, making it difficult to rollback statuses properly.

### Testing & Development

- **Add Funds Functionality**: Need to implement a mock ADD FUNDS API endpoint for wallet creation since booking cant be done unless you have sufficient balance.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Code Style

- Follow Flutter's official style guide
- Use `flutter analyze` to check for issues
- Ensure all tests pass before submitting PRs

## License

This project is proprietary software. All rights reserved.

## Support

For support and questions, please contact the development team or create an issue in the repository.
