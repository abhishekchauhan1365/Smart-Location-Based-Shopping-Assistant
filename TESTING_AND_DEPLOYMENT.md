# Testing, Signing & Real-Device Deployment Guide

This guide explains how to sign production Android builds, configure Google Maps/Places API keys, install the APK on a physical Android phone, and validate hardware features (GPS, geofencing, drive-by suppression, app-closed notifications, and reboot recovery).

---

## 1. Security & Privacy Summary

- **Owner-Isolated Cloud Firestore Rules**: Every collection (`users`, `user_preferences`, `stores`, `shopping_items`, `shopping_history`, `notification_history`) validates `request.auth != null` and `userId == request.auth.uid`.
- **Full Account Deletion Cascade**: Deleting a user account in `UserProfileScreen` requires password re-authentication and deletes all user documents across all 6 Firestore collections in chunks of 400 before deleting the Firebase Auth identity.
- **Zero Committed API Keys or Keystores**: `android/local.properties`, `android/key.properties`, `*.jks`, and `*.keystore` are excluded in `.gitignore`. When `MAPS_API_KEY` is omitted, interactive map tiles and Places searches degrade gracefully without crashing.

---

## 2. Optional Google Maps & Places Key Setup

1. Open [Google Cloud Console](https://console.cloud.google.com/) for project `capstone-a0828`.
2. Enable **Maps SDK for Android** and **Places API (New)**.
3. Create an Android-restricted API key matching package `com.capstone.smart_shopping_assistant` and your signing certificate SHA-1.
4. Add to `android/local.properties` (see `android/local.properties.example`):
   ```properties
   MAPS_API_KEY=your_key_here
   ```

---

## 3. Production Release Keystore Setup

1. Generate an upload/release keystore (outside version control):
   ```powershell
   keytool -genkey -v -keystore android/release-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias smart_shopping_release
   ```
2. Copy `android/key.properties.example` to `android/key.properties` and enter your passwords.
3. Build the release APK:
   ```powershell
   flutter build apk --release
   ```
   *(If `android/key.properties` is not present locally, Gradle falls back cleanly to debug signing so evaluation builds remain installable.)*

---

## 4. Installing & Testing on a Physical Android Phone

1. Enable **Developer Options → USB Debugging** on your Android phone (Android 10+ recommended; Android 12–15 supported).
2. Connect via USB (or install the APK file directly via file transfer):
   ```powershell
   adb devices
   adb install -r build\app\outputs\flutter-apk\app-release.apk
   ```
3. Grant permissions sequentially on **Location Settings**:
   - **Device GPS**: Enabled
   - **Foreground Location**: **Precise** (not Approximate)
   - **Background Location**: **Allow all the time**
   - **Battery Optimization**: **Unrestricted** (recommended on Samsung/Xiaomi/OnePlus/Pixel devices)
   - **Notification Settings**: Allow **Android Notification Permission** (`POST_NOTIFICATIONS`)
4. **End-to-End Hardware Verification Scenarios**:
   - **Store & Item Matching**: Create store `"FreshMart"` near your real location (`Use Current GPS`), set radius `250 m`, add unpurchased item `"Milk"`.
   - **Live Proximity Reminder**: Enable **Background Monitoring**, wait `>= dwellSeconds` near the store (or simulate GPS in Developer Options → *Select mock location app*), and verify `Recent Reminder Log` records the `DWELL` alert and displays the local notification.
   - **Drive-By Suppression**: Pass through the zone briefly (`ENTER` only without `DWELL`) or above `maxDriveBySpeedMps`; verify the trigger is suppressed and logged cleanly in `Notification Settings`.
   - **Duplicate Cooldown**: Re-trigger inside `cooldownMinutes`; verify duplicate suppression log prevents notification spam.
   - **App-Closed Notification**: Swipe the app closed from Recents, enter & dwell inside the store zone, confirm native `GeofenceBroadcastReceiver` delivers the reminder, and reopen the app to verify the event synced into Cloud Firestore.
   - **Reboot Recovery**: Reboot the phone with **Background Monitoring** ON and confirm `GeofenceBootReceiver` (`BOOT_COMPLETED`) restores active Play Services geofences without manually reopening the app.
   - **Rule-Based History Suggestions**: Mark an item purchased across multiple dates (`>= 2` entries spanning `>= 1` day average interval), remove/complete active items, and confirm **History** tab surfaces the item under **Recurring Suggestions**.
