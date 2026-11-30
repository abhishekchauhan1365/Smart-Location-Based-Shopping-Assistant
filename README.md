# Smart Location-Based Shopping Assistant

A real-world Android-first Flutter mobile application (University Capstone Project) that helps users track pending shopping items and receive context-aware reminders when approaching relevant saved stores.

## Current Project Phase

**Phase 3 Complete (Shopping List & Store Management):**
- **Smart Shopping List (`shopping_items`)**: Full Cloud Firestore CRUD (add, edit, delete with confirmation, purchase toggle, 8 item categories, quantity/unit, notes, specific store or store-category matching, live search & filters).
- **Saved Stores Management (`stores`)**: Manual store creation/editing/deletion with geographical coordinates, store category, active toggle, configurable geofence radius (`50m–2000m`), and live per-store matched pending items view.
- **Dashboard Sync**: Live pending/purchased counters, saved relevant stores summary, and recent purchase activity.
- **Authentication & Security (Phase 2)**: Firebase Authentication (`capstone-a0828`), Firestore offline persistence, owner-scoped [firestore.rules](firestore.rules), and composite indexes ([firestore.indexes.json](firestore.indexes.json)).

See [`DEVELOPMENT_PROGRESS.md`](DEVELOPMENT_PROGRESS.md) for phase-by-phase tracking and [`ARCHITECTURE.md`](ARCHITECTURE.md) for full technical documentation.

---

## Workstation Environment Setup (Windows)

To preserve space on `C:\`, the toolchain and caches are installed on `D:\`:

- **Flutter SDK**: `D:\dev\flutter`
- **JDK 17**: `D:\dev\jdk-17`
- **Android SDK**: `D:\Android\Sdk`
- **Pub Cache**: `D:\dev\pub-cache` (`PUB_CACHE`)
- **Gradle User Home**: `D:\dev\gradle` (`GRADLE_USER_HOME`)

> **OneDrive Note:** Because this workspace resides under `OneDrive\Desktop\Capstone`, pause OneDrive syncing during Android/Gradle builds if you encounter file-locking errors inside `.dart_tool/` or `build/`.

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

# Build Android debug APK
flutter build apk --debug

# Run on a connected Android device or emulator
flutter run
```

---

## External Credentials Status

1. **Firebase Project (`capstone-a0828`) — Configured (Phase 2)**
   - Email/Password Authentication & Cloud Firestore enabled.
   - Configured via `flutterfire configure` (`lib/firebase_options.dart`, `android/app/google-services.json`).

2. **Google Maps Platform & Places API — Pending (Phase 4)**
   - Enable **Maps SDK for Android** and **Places API (New)** in Google Cloud Console.
   - Restrict the API key to Android package `com.capstone.smart_shopping_assistant` and your debug/release SHA-1 fingerprints.
   - Store the key in `android/local.properties` (excluded from Git) rather than hardcoding it in source files.
