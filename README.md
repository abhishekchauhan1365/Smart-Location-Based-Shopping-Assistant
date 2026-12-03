# Smart Location-Based Shopping Assistant

A real-world Android-first Flutter mobile application (University Capstone Project) that helps users track pending shopping items and receive context-aware reminders when approaching relevant saved stores.

## Current Project Phase

**Version 1.5.0 — All 8 Phases Complete (Ready for Device Testing & Evaluation):**
- **Shopping History & Rule-Based Suggestions (Phase 7)**: Live Cloud Firestore `shopping_history` stream, searchable purchase archive, one-tap **"Buy Again"** & **"Clear All"**, and transparent cadence-based `RecurringSuggestionEngine` (`>= 2` purchases across `>= 1` day cadence, excluding items already pending on the active shopping list).
- **Release Build, Security Audit & Device Guide (Phase 8)**: Owner-isolated Firestore rules + cascade account delete, optional `android/key.properties` release signing support, icon tree-shaking & AOT release APK (`app-release.apk`, `62.7 MB`), and real-device test checklist in [`TESTING_AND_DEPLOYMENT.md`](TESTING_AND_DEPLOYMENT.md).
- **Live GPS & Distance Engine**: Current location detection via `geolocator`, Haversine distance calculation (`GeoDistance`), inside-radius indicators, and nearest-store sorting across `MapScreen`, `StoreDetailsScreen`, and `HomeDashboardScreen`.
- **Sequential Android Permissions & Diagnostics**: Handles GPS disabled states, foreground location denial/permanent denial, Approximate vs Precise accuracy detection, sequential Android 11+ Background Location (`Allow all the time`) requests, and battery optimization exemption diagnostics in `LocationSettingsScreen`.
- **Google Maps & Places API (New)**: Interactive `GoogleMap` with store `Marker`s + geofence radius `Circle`s (when `MAPS_API_KEY` is configured), plus `GooglePlacesService` store search and one-tap **"Use Current GPS"** store coordinate capture.
- **Native Geofencing & Background Reminders**: Android `GeofencingClient` registration, reboot recovery, app-closed notification delivery, cooldown de-duplication, and notification history.
- **Context-Aware Reminder Filtering**: Dwell confirmation, configurable drive-by speed filtering, and GPS-accuracy suppression consistently enforced in Flutter and native app-closed notifications.
- **Shopping List, Stores & Firebase Auth (Phases 2–3)**: Firebase Authentication (`capstone-a0828`), Firestore CRUD + offline sync, owner-scoped [firestore.rules](firestore.rules), and [firestore.indexes.json](firestore.indexes.json).

See [`DEVELOPMENT_PROGRESS.md`](DEVELOPMENT_PROGRESS.md) for phase-by-phase tracking, [`ARCHITECTURE.md`](ARCHITECTURE.md) for full technical documentation, and [`TESTING_AND_DEPLOYMENT.md`](TESTING_AND_DEPLOYMENT.md) for keystore signing & phone testing instructions.

---

## Configuring Google Maps & Places API Keys (Phase 4)

1. Open [Google Cloud Console](https://console.cloud.google.com/) for project **`capstone-a0828`**.
2. Enable **Maps SDK for Android** and **Places API (New)** under **APIs & Services → Library**.
3. Create an API key under **APIs & Services → Credentials** and restrict it to Android package `com.capstone.smart_shopping_assistant` + your SHA-1 fingerprint.
4. Add the key to `android/local.properties` (excluded from Git; see [`android/local.properties.example`](android/local.properties.example)):
   ```properties
   MAPS_API_KEY=your_api_key_here
   ```
5. Rebuild the Android APK (`flutter build apk --debug` or `flutter run`).

*(Without `MAPS_API_KEY`, GPS detection, Haversine store distances, and manual/"Use Current GPS" store saving continue working safely without crashing the app.)*

---

## Running & Testing Locally

```powershell
# Verify toolchain
flutter doctor -v

# Fetch dependencies
flutter pub get

# Run static analyzer
flutter analyze

# Run unit and widget tests
flutter test

# Deploy Firestore security rules & indexes
firebase deploy --only firestore

# Build Android debug or release APK
flutter build apk --debug
flutter build apk --release

# Install release APK onto a connected Android phone
adb install -r build\app\outputs\flutter-apk\app-release.apk

# Run on a connected Android device or emulator
flutter run
```
