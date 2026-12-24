# Testing Instructions for Ride Share App

## 1. Prerequisites
- **Operating System:** Windows, macOS, or Linux
- **RAM:** Minimum 8GB recommended
- **Disk Space:** At least 4GB free

## 2. Install Android Studio
1. Download Android Studio from [developer.android.com/studio](https://developer.android.com/studio).
2. Run the installer and follow the setup wizard.
3. During installation, ensure you install:
   - Android SDK
   - Android SDK Platform-Tools
   - Android Emulator
   - A recent Android API (e.g., API 33 or above)

## 3. Install Flutter SDK
1. Download Flutter from [flutter.dev/docs/get-started/install](https://flutter.dev/docs/get-started/install).
2. Extract the zip file to a suitable location (e.g., `C:\src\flutter`).
3. Add Flutter to your system PATH:
   - Windows: Add `C:\src\flutter\bin` to your PATH environment variable.
   - macOS/Linux: Add `export PATH="/path/to/flutter/bin:$PATH"` to your shell profile.
4. Run `flutter doctor` in a terminal to check for any missing dependencies. Follow the suggestions to resolve issues.

## 4. Set Up an Android Emulator (Optional)
1. Open Android Studio.
2. Go to **Tools > Device Manager**.
3. Click **Create Device** and select a phone model (e.g., Pixel 5).
4. Select a system image (preferably a recent stable version).
5. Finish setup and start the emulator.

## 5. Set Up a Physical Device (Optional)
1. Enable **Developer Options** and **USB Debugging** on your Android device.
2. Connect your device via USB.
3. Approve the debugging prompt on your device.
4. Run `flutter devices` to verify your device is detected.

## 6. Open the Project in Android Studio
1. Open Android Studio.
2. Select **Open an Existing Project** and choose the `ride_share` folder.
3. Let Android Studio index the project and fetch dependencies.

## 7. Install Dependencies
- In the terminal (inside the project root), run:
  ```sh
  flutter pub get
  ```

## 8. Run the App
- To run on an emulator or connected device:
  ```sh
  flutter run
  ```
- Or use the green play button in Android Studio.

## 9. Running Tests
- To run all unit and widget tests:
  ```sh
  flutter test
  ```
- For integration tests (if available):
  ```sh
  flutter test integration_test
  ```

## 10. Troubleshooting
- If you encounter issues, run:
  ```sh
  flutter doctor -v
  ```
  and resolve any reported problems.
- Make sure your emulator/device is running and detected by `flutter devices`.
- For dependency issues, try `flutter clean` then `flutter pub get`.

## 11. Additional Notes
- For iOS testing, you need a Mac with Xcode installed. Use `flutter run` with a connected iOS device or simulator.
- For web testing, run `flutter run -d chrome` (ensure Chrome is installed).

---

For more help, see the [Flutter documentation](https://flutter.dev/docs) or contact your team lead.
