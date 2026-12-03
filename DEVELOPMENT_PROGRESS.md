# Development Progress

## Phase Status Overview

| Phase | Scope | Status |
| --- | --- | --- |
| **Phase 1** | Environment verification, project creation, architecture, UI foundation | **Completed** |
| **Phase 2** | Firebase Authentication, Firestore security rules, user profiles | **Completed** |
| **Phase 3** | Shopping list & store CRUD with Firestore sync | **Completed** |
| **Phase 4** | GPS location, permissions, Map screen & Google Places discovery | **Completed** |
| **Phase 5** | Native Android `GeofencingClient` & local background notifications | **Completed** |
| **Phase 6** | Context-aware reminder engine & drive-by detection | **Completed** |
| **Phase 7** | Shopping history & rule-based recurring suggestions | **Completed** |
| **Phase 8** | End-to-end verification, optimization, release APK & device testing | **Completed** |

---

## Phase 8 Log

### Completed
- **Security & Privacy Audit**:
  - Verified all 6 Cloud Firestore collections (`users`, `user_preferences`, `stores`, `shopping_items`, `shopping_history`, `notification_history`) enforce owner-only access rules in [firestore.rules](firestore.rules), and confirmed `FirebaseAuthRepository.deleteAccount` cascades deletions across all 6 collections after re-authentication.
  - Confirmed zero hardcoded Maps/Places API keys, passwords, or signing keystores exist in version control (`android/local.properties`, `android/key.properties`, `*.jks`, and `*.keystore` gitignored).
- **Release Signing & Build Optimization**:
  - Added optional release keystore loading via `android/key.properties` ([android/key.properties.example](android/key.properties.example)) in `android/app/build.gradle.kts` with clean fallback to debug signing for local evaluation builds.
  - Added subproject `lintVital*` JDK-17 workaround in `android/build.gradle.kts` to prevent AGP 9.3 K2 `JavaDocParser` `List.removeLast()` runtime errors under JDK 17.
  - Verified Flutter AOT compilation and icon tree-shaking (`CupertinoIcons.ttf` `-99.7%`, `MaterialIcons-Regular.otf` `-99.2%`).
- **Deployment & Hardware Testing Documentation**:
  - Created [`TESTING_AND_DEPLOYMENT.md`](TESTING_AND_DEPLOYMENT.md) and updated [`ARCHITECTURE.md`](ARCHITECTURE.md) & [`README.md`](README.md).

### Verified Checks
- `flutter analyze --no-pub`: `0` issues found.
- `flutter test --no-pub`: `38/38` unit, provider, service, and end-to-end widget tests passed.
- `flutter build apk --release`: exit code `0` (`build\app\outputs\flutter-apk\app-release.apk`, `65,710,995` bytes / `62.7 MB`).
- **Physical Device Hardware Note**: No Android phone/emulator was attached via `adb devices` in this environment; hardware GPS/Play Services geofence delivery, background app-closed triggers, and reboot `BOOT_COMPLETED` recovery require testing on a physical Android phone following [`TESTING_AND_DEPLOYMENT.md`](TESTING_AND_DEPLOYMENT.md).

---

## Phase 7 Log

### Completed
- Created transparent pure-Dart `RecurringSuggestionEngine` (`lib/core/utils/recurring_suggestion_engine.dart`) grouping `shopping_history` by normalized item name, requiring >= 2 completed purchases across >= 1 day average cadence, excluding items already active on `shopping_items`, and ranking overdue/due-soon restock candidates with human-readable cadence explanations.
- Added `FirestoreHistoryRepository` (`lib/features/history/data/firestore_history_repository.dart`) and extended `HistoryRepository` (`deleteHistoryEntry`, chunked `clearHistory`) aligned with owner-isolated `firestore.rules` and `firestore.indexes.json`.
- Built `shoppingHistoryProvider`, `recurringSuggestionsProvider`, and `HistoryController` (`lib/features/history/application/history_providers.dart`).
- Wired `ShoppingHistoryScreen` (`lib/features/history/presentation/screens/shopping_history_screen.dart`) with `Rule-Based Restock Suggestions` toggle (`recurringSuggestionsEnabled`), suggestion cards with one-tap **"Add to List"**, searchable completed purchase logs, **"Buy Again"**, per-entry delete, and **"Clear All"** confirmation.
- Integrated recurring restock summary & live history counts into `HomeDashboardScreen`.

### Verified Checks
- `flutter analyze --no-pub`: `0` issues found (`3.6s`).
- `flutter test --no-pub`: `38/38` tests passed across Phases 1–7 (including `RecurringSuggestionEngine`, `HistoryController`, and updated end-to-end widget verification).

---

## Phase 5 Log

### Completed
- Added native Android `GeofencingClient` registration with `ENTER`, `DWELL`, and `EXIT` transitions, persisted registration state, and a 95-geofence platform safety cap.
- Added `GeofenceBroadcastReceiver` for background transition handling and `GeofenceBootReceiver` to restore monitoring after device reboot or app update.
- Added a Flutter/Kotlin bridge for registration status, pending background events, cooldown persistence, and notification-tap navigation.
- Added `flutter_local_notifications`, Android 13+ notification permission support, notification channels, and local reminder delivery with matched shopping-item summaries.
- Added a notification/geofence coordinator that keeps native geofences synchronized with signed-in users, preferences, active stores, and unpurchased shopping items; it also records delivered and suppressed alerts in Firestore.
- Added unit and widget coverage for registration synchronization, reminder cooldown de-duplication, pending native-event replay, and the Phase 5 user flow.

### Device Verification Still Required
- Install the debug APK on a physical Android device, grant precise/background location and notification permissions, then verify an enter/dwell transition, app-closed delivery, and reboot recovery. Android geofencing cannot be reliably validated by an emulator alone.

### Verified Checks
- `flutter analyze --no-pub`: `0` issues found.
- `flutter test --no-pub`: `34/34` tests passed across Phases 1–6 (including `ReminderDeduplicator`, `GeofenceNotificationCoordinator`, `ContextAwareReminderEngine`, and the end-to-end widget suite).
- `flutter build apk --debug`: exit code `0` (`build\app\outputs\flutter-apk\app-debug.apk`, `180,843,289` bytes).

---

## Phase 6 Log

### Completed
- Added the pure-Dart `ContextAwareReminderEngine` so context decisions are consistent, easy to audit, and independently testable.
- Added drive-by suppression for GPS readings over the user-configured speed threshold and for positions with more than 100 m horizontal uncertainty.
- Changed filtered `ENTER` transitions to wait for Android's `DWELL` confirmation, preventing reminders from firing while a shopper simply passes a store.
- Persisted the drive-by preference and speed threshold to Android native storage, so app-closed notifications use the same rules as active Flutter sessions.
- Added focused unit and coordinator coverage for dwell confirmation, high-speed suppression, low-accuracy suppression, and disabled-filter behavior.

### Verified Checks
- Re-ran `flutter analyze --no-pub` (`0` issues), `flutter test --no-pub` (`34/34` passed), and `flutter build apk --debug` (`app-debug.apk`, `180,843,289` bytes, exit code `0`) after resolving the OneDrive `buildConfig` lock and clearing stale Gradle daemons.

---

## Phase 4 Log

### Completed
- **Completion fix (v1.1.0+2)**: Set Android API 37 as the required compile
  target for `permission_handler_android`, and made placeholder/unconfigured
  Maps and Places keys reliably keep optional Google features disabled rather
  than attempting a broken integration.
- **Dependencies & Android Manifest / Gradle Key Injection**:
  - Added `geolocator 14.1.2`, `google_maps_flutter 2.20.0`, `permission_handler 13.0.2`, and `http 1.6.0`.
  - Declared fine, coarse, background location, and battery optimization permissions in `AndroidManifest.xml`, and wired secure `MAPS_API_KEY` / `PLACES_API_KEY` injection from `android/local.properties` via `BuildConfig` + `MainActivity` MethodChannel (`android/local.properties.example`).
- **Services, Distance & Providers**:
  - Created `GeoDistance` (`lib/core/utils/geo_distance.dart`) for Haversine great-circle calculations and radius checks.
  - Created `DeviceLocationService` (`lib/core/services/location_service.dart`) handling GPS service status, foreground/background sequential permissions, Approximate vs Precise accuracy checks, battery optimization status, and Android settings links.
  - Created `GooglePlacesService` (`lib/core/services/places_service.dart`) integrating Google Places API (New) `searchText` and `searchNearby` with store-category inference.
  - Created Riverpod providers (`location_providers.dart`) for live diagnostics, on-demand GPS fixes, and per-store distances (`storeDistancesProvider`).
- **Wired Screens**:
  - Updated `LocationSettingsScreen` with live permission/GPS/battery diagnostic badges, action buttons, background rationale, and live GPS fix test.
  - Updated `MapScreen` with live GPS card, interactive `GoogleMap` markers & radius circles (safely gated behind `isMapsConfigured`), and nearest-distance sorted store cards.
  - Updated `StoreDiscoveryScreen` with **"Use Current GPS"** coordinate capture and Places search results, plus live distance badges on `StoreDetailsScreen` and `HomeDashboardScreen`.
  - Configured Android `compileSdk = maxOf(flutter.compileSdkVersion, 37)` for `permission_handler_android`, tuned Gradle worker memory for 8 GB systems (`android/gradle.properties`), and verified `flutter analyze` (`0` issues), `flutter test` (`23/23` passed), and `flutter build apk --debug` (`app-debug.apk`, `179,448,695` bytes).

### Known Gaps / Next Requirements
- **Phase 7**: Add shopping-history insights and rule-based recurring purchase suggestions.
- **External Key Optional**: `MAPS_API_KEY` in `android/local.properties` activates interactive map tiles and Places API search once generated in Google Cloud Console.

---

## Phase 3 Log

### Completed
- Implemented `FirestoreShoppingRepository`, `FirestoreStoreRepository`, `StoreMatcher`, live list/store/dashboard sync, and full CRUD UI (`16/16` tests passed, APK built).

---

## Phase 2 Log

### Completed
- Configured Firebase (`capstone-a0828`), deployed [firestore.rules](firestore.rules) & [firestore.indexes.json](firestore.indexes.json), implemented `FirebaseAuthRepository` & `FirestorePreferencesRepository` (`10/10` tests passed, APK built).

---

## Phase 1 Log

### Completed
- Installed Flutter `3.50.1`, Dart `3.14.0`, JDK `17`, Android SDK (`35`/`36`/`34`, NDK, CMake), Firebase/FlutterFire CLIs on `D:\`; scaffolded Clean Architecture and all 14 screens.
