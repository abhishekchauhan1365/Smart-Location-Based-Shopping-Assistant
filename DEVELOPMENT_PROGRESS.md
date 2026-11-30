# Development Progress

## Phase Status Overview

| Phase | Scope | Status |
| --- | --- | --- |
| **Phase 1** | Environment verification, project creation, architecture, UI foundation | **Completed** |
| **Phase 2** | Firebase Authentication, Firestore security rules, user profiles | **Completed** |
| **Phase 3** | Shopping list & store CRUD with Firestore sync | **Completed** |
| **Phase 4** | GPS location, permissions, Map screen & Google Places discovery | Pending |
| **Phase 5** | Native Android `GeofencingClient` & local background notifications | Pending |
| **Phase 6** | Context-aware reminder engine & drive-by detection | Pending |
| **Phase 7** | Shopping history & rule-based recurring suggestions | Pending |
| **Phase 8** | End-to-end verification, optimization, release APK & device testing | Pending |

---

## Phase 3 Log

### Completed
- **Domain Serialization & Store Matching**:
  - Extended `ShoppingItem`, `SavedStore`, and `ShoppingHistoryEntry` with `toFirestoreMap`, `fromMap`, `copyWith`, and safe enum parsing (`ShoppingCategory.fromStorage`, `StoreCategory.fromStorage`).
  - Created `StoreMatcher` (`lib/core/utils/store_matcher.dart`) to match pending items by explicit `storeId` first, then `storeCategory`, then active store fallback.
- **Firestore Repositories & Riverpod State**:
  - Implemented `FirestoreShoppingRepository` with real-time user-scoped streams and batch purchase toggling (recording `shopping_history` entries when marked purchased).
  - Implemented `FirestoreStoreRepository` with real-time user-scoped streams and safe store deletion (clearing `storeId` links on affected items).
  - Added Riverpod providers and controllers (`shopping_providers.dart`, `store_providers.dart`).
- **Wired Screens**:
  - Updated `ShoppingListScreen` (search, Pending/Purchased/All tabs, 8 category filters, store filters, checkboxes, edit/delete) and `AddEditShoppingItemScreen` (create/edit, store linking, preselected store support).
  - Updated `StoreDiscoveryScreen` (create/edit store manually with coordinates & radius), `StoreDetailsScreen` (live radius slider, active switch, matched items, add item shortcut, delete store), `MapScreen` (saved stores directory), and `HomeDashboardScreen` (live pending/purchased metrics, saved stores, recent purchase activity).
- **Verification & Build Results**:
  - `flutter analyze`: Passed (`No issues found!`).
  - `flutter test`: Passed (`16/16` unit & widget tests passed — model serialization, `StoreMatcher`, validators, `AuthController`, bootstrap persistence, and full Phase 3 store & shopping item CRUD widget flow).
  - `flutter build apk --debug`: Passed (`build\app\outputs\flutter-apk\app-debug.apk`, 202,639,442 bytes).

### Known Gaps / Next Requirements
- **Phase 4**: Google Maps SDK for Android + Places API key required for interactive map rendering, live GPS detection, distance calculation, and nearby store search.

---

## Phase 2 Log

### Completed
- **Firebase Integration (`capstone-a0828`)**: Added Firebase dependencies, ran `flutterfire configure`, enabled Firestore offline persistence.
- **Security Rules & Indexes**: Deployed owner-scoped [firestore.rules](firestore.rules) and [firestore.indexes.json](firestore.indexes.json).
- **Authentication & Preferences Layer**: Implemented `FirebaseAuthRepository`, `FirestorePreferencesRepository`, Riverpod `AuthController`, and real `GoRouter` auth guards.
- **Verification**: `flutter analyze` (0 issues), `flutter test` (10/10 passed), `firebase deploy --only firestore` succeeded, `flutter build apk --debug` passed.

---

## Phase 1 Log

### Completed
- Installed Flutter `3.50.1`, Dart `3.14.0`, JDK `17`, Android SDK (`35`/`36`/`34`, NDK, CMake), Firebase/FlutterFire CLIs on `D:\`.
- Scaffolded Clean Architecture + Material Design 3 UI shell across all 14 screens, docs, and tests.
