# System Architecture

This document explains the architectural, database, location, geofencing, and notification design of **Smart Location-Based Shopping Assistant** for development and Capstone evaluation.

---

## 1. Layered Feature-First Architecture

```mermaid
flowchart TD
    UI["Presentation Layer\n(14 Material 3 Screens, Reusable Widgets, GoRouter)"] --> APP["Application / Logic Layer\n(Riverpod Notifiers, Validators, Reminder & Drive-By Engines)"]
    APP --> DATA["Data / Repository Layer\n(Abstract Repositories -> Cloud Firestore + Local Cache)"]
    APP --> SVC["Platform & External Services\n(Auth, GPS/Geolocator, Places API, Local Notifications)"]
    SVC --> NATIVE["Native Android Kotlin Bridge\n(MethodChannel -> GeofencingClient, BroadcastReceiver, BootReceiver)"]
```

### Why This Structure?
- **Presentation (`lib/features/*/presentation/`)**: Renders state and handles forms/navigation only. No direct Firestore queries or platform channel calls inside widget build methods.
- **Application (`lib/core/providers/`, `lib/features/*/application/`)**: Pure-Dart state controllers and rule engines (`ContextAwareReminderEngine`, `ReminderDeduplicator`, `RecurringSuggestionEngine`, `StoreMatcher`, `GeoDistance`) so business logic can be unit-tested quickly without physical GPS hardware.
- **Repositories (`lib/core/repositories/`)**: Interface contracts separating domain models from Firebase implementation details.
- **Native Android Layer (`android/app/src/main/kotlin/...`)**: Bridges Flutter to Google Play Services `GeofencingClient` so OS-level geofences persist across app closure and device reboot.

---

## 2. Navigation Graph (14 Required Screens)

```mermaid
flowchart LR
    Splash["1. SplashScreen (/splash)"] --> Onboarding["2. OnboardingScreen (/onboarding)"]
    Onboarding --> Login["3. LoginScreen (/login)"]
    Login --> Register["4. RegistrationScreen (/register)"]
    Login --> Shell["Main Bottom Navigation Shell"]

    subgraph Shell
        Home["5. HomeDashboardScreen (/home)"]
        List["6. ShoppingListScreen (/list)"]
        Map["10. MapScreen (/map)"]
        History["11. ShoppingHistoryScreen (/history)"]
    end

    Home --> ItemForm["7. AddEditShoppingItemScreen (/list/item)"]
    List --> ItemForm
    Home --> StoreDiscover["8. StoreDiscoveryScreen (/stores/discover)"]
    Map --> StoreDiscover
    StoreDiscover --> StoreDetails["9. StoreDetailsScreen (/stores/:storeId)"]
    Home --> Profile["14. UserProfileScreen (/profile)"]
    Home --> LocSettings["13. LocationSettingsScreen (/settings/location)"]
    Home --> NotifSettings["12. NotificationSettingsScreen (/settings/notifications)"]
    Profile --> LocSettings
    Profile --> NotifSettings
```

---

## 3. Cloud Firestore Schema (Deployed & Active)

| Collection | Key Fields | Ownership / Security |
| --- | --- | --- |
| `users/{uid}` | `uid`, `email`, `displayName`, `createdAt`, `updatedAt` | Owner-only (`request.auth.uid == uid`) |
| `user_preferences/{uid}` | `defaultRadiusMeters`, `cooldownMinutes`, `monitoringEnabled`, `driveByFilterEnabled`, `maxDriveBySpeedMps`, `dwellSeconds` | Owner-only |
| `stores/{storeId}` | `id`, `userId`, `name`, `address`, `storeCategory`, `latitude`, `longitude`, `radiusMeters`, `placeId`, `isActive` | `resource.data.userId == request.auth.uid` |
| `shopping_items/{itemId}` | `id`, `userId`, `name`, `normalizedName`, `category`, `quantity`, `unit`, `notes`, `isPurchased`, `storeId`, `storeCategory`, `createdAt`, `purchasedAt` | `resource.data.userId == request.auth.uid` |
| `shopping_history/{historyId}` | `id`, `userId`, `itemId`, `itemName`, `normalizedName`, `category`, `quantity`, `unit`, `storeId`, `storeName`, `purchasedAt` | `resource.data.userId == request.auth.uid` |
| `notification_history/{notifId}` | `id`, `userId`, `storeId`, `storeName`, `matchedItemNames`, `itemCount`, `transitionType`, `distanceMeters`, `speedMps`, `accuracyMeters`, `wasSuppressed`, `suppressionReason`, `sentAt` | `resource.data.userId == request.auth.uid` |

---

## 4. Geofencing, Context-Aware Filtering & Limitations

1. **OS Geofencing (`GeofencingClient`)**: Avoids continuous foreground GPS polling. Google Play Services triggers `GeofenceBroadcastReceiver` on `ENTER` and `DWELL` transitions even when the app is closed.
2. **Reboot Resilience**: `GeofenceBootReceiver` re-registers saved active geofences stored in `GeofenceStorePrefs` after device reboot (`BOOT_COMPLETED`) or app update (`MY_PACKAGE_REPLACED`).
3. **Context-Aware & Drive-By Filter**:
   - Checks pending item matches for the triggered store or store category.
   - Evaluates GPS horizontal accuracy and movement speed (`speed` m/s when available) plus configurable `DWELL` delay to reduce alerts when driving past a store.
   - Enforces a per-store cooldown window via `notification_history` to prevent duplicate notifications.
4. **Known Technical Limitations**:
   - GPS accuracy degrades indoors and near tall buildings (~10–50m+ variance).
   - Geofencing detects geographical proximity—**it cannot guarantee the user physically walked inside a store**. Speed and dwell checks act as configurable heuristics to minimize false positives.
