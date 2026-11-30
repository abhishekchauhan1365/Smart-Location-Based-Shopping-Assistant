# Development Progress

## Phase Status Overview

| Phase | Scope | Status |
| --- | --- | --- |
| **Phase 1** | Environment verification, project creation, architecture, UI foundation | **Completed** |
| **Phase 2** | Firebase Authentication, Firestore security rules, user profiles | **Completed** |
| **Phase 3** | Shopping list & store CRUD with Firestore sync | Pending |
| **Phase 4** | GPS location, permissions, Map screen & Google Places discovery | Pending |
| **Phase 5** | Native Android `GeofencingClient` & local background notifications | Pending |
| **Phase 6** | Context-aware reminder engine & drive-by detection | Pending |
| **Phase 7** | Shopping history & rule-based recurring suggestions | Pending |
| **Phase 8** | End-to-end verification, optimization, release APK & device testing | Pending |

---

## Phase 2 Log

### Completed
- **Firebase Integration (`capstone-a0828`)**:
  - Added `firebase_core`, `firebase_auth`, `cloud_firestore`, and dev dependency `mocktail`.
  - Configured Android Firebase app via `flutterfire configure` (`lib/firebase_options.dart`, `android/app/google-services.json`, `firebase.json`, `.firebaserc`).
  - Enabled Cloud Firestore offline persistence in `lib/main.dart`.
- **Security Rules & Indexes**:
  - Created owner-scoped [firestore.rules](firestore.rules) enforcing `request.auth.uid` isolation and field/range validation across `users`, `user_preferences`, `stores`, `shopping_items`, `shopping_history`, and `notification_history`.
  - Created [firestore.indexes.json](firestore.indexes.json) for upcoming Phase 3–7 filtered/sorted queries.
- **Authentication & Preferences Layer**:
  - Implemented `FirebaseAuthRepository` (sign-up, sign-in, password reset email, display name update, sign-out, and password-reauthenticated account + Firestore cascade deletion).
  - Implemented `FirestorePreferencesRepository` persisting `user_preferences/{uid}` in real time.
  - Updated `GoRouter` guards in `lib/core/router/app_router.dart` to enforce real `authStateProvider` sessions across app restarts.
  - Wired `LoginScreen`, `RegistrationScreen`, `UserProfileScreen`, `HomeDashboardScreen`, `LocationSettingsScreen`, and `NotificationSettingsScreen`.
- **Verification & Deployment Results**:
  - `flutter analyze`: Passed (`No issues found!`).
  - `flutter test`: Passed (`10/10` unit & widget tests passed — validators, `UserPreferences` serialization, `AppBootstrapNotifier`, `AuthController`, and end-to-end registration/profile/settings/sign-out widget flow).
  - `firebase deploy --only firestore --project capstone-a0828`: Deployed `firestore.rules` and `firestore.indexes.json` cleanly.
  - `flutter build apk --debug`: Passed (`build\app\outputs\flutter-apk\app-debug.apk`, 172,262,759 bytes).

### Known Gaps / Next Requirements
- **Phase 3**: Wire `shopping_items` and `stores` CRUD to Cloud Firestore (`ShoppingListScreen`, `AddEditShoppingItemScreen`, `StoreDiscoveryScreen`, `StoreDetailsScreen`, `HomeDashboardScreen` metrics).
- **Phase 4**: Obtain and configure Google Maps / Places API key.

---

## Phase 1 Log

### Completed
- **Environment Installed & Verified**:
  - Flutter `3.50.1` (`D:\dev\flutter`), Dart `3.14.0`
  - Temurin JDK `17.0.21.1` (`D:\dev\jdk-17`)
  - Android SDK (`platform-tools`, `android-35`, `android-36`, `build-tools` `35.0.0`/`36.0.0`, `ndk` `28.2.13676358`, `cmake` `3.22.1` at `D:\Android\Sdk`)
  - Firebase CLI `15.37.0` and FlutterFire CLI `1.5.0`
- **Project & Repository**:
  - Created Android-focused Flutter app `smart_shopping_assistant` (`com.capstone.smart_shopping_assistant`).
  - Initialized Git on branch `main`, updated `.gitignore` to exclude secrets/API key files, and configured `android/gradle.properties` (`-Xmx2048m`, `org.gradle.vfs.watch=false`, `kotlin.incremental=false`) for 8 GB RAM and OneDrive file-lock resilience.
- **Architecture & UI Foundation**:
  - Added `flutter_riverpod`, `go_router`, `shared_preferences`, and `intl`.
  - Created domain models, repository interfaces, Material Design 3 light/dark themes, shared validators, reusable UI components, and all **14 required screens** wired via `GoRouter`.
- **Verification & Build Results**:
  - `flutter analyze`: Passed (`No issues found!`).
  - `flutter test`: Passed (`6/6` unit & widget tests passed).
  - `flutter build apk --debug`: Passed (`build\app\outputs\flutter-apk\app-debug.apk`).
