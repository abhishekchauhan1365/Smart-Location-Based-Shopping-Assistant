import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_shopping_assistant/app.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/repositories/app_repositories.dart';
import 'package:smart_shopping_assistant/core/services/geofence_platform_service.dart';
import 'package:smart_shopping_assistant/core/services/local_notification_service.dart';
import 'package:smart_shopping_assistant/core/services/location_service.dart';
import 'package:smart_shopping_assistant/core/services/platform_config_service.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/history/application/history_providers.dart';
import 'package:smart_shopping_assistant/features/location/application/location_providers.dart';
import 'package:smart_shopping_assistant/features/notifications/application/notification_providers.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

class _InMemoryAuthRepository implements AuthRepository {
  final StreamController<UserProfile?> _controller =
      StreamController<UserProfile?>.broadcast();
  UserProfile? _currentUser;

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  Stream<UserProfile?> authStateChanges() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    _currentUser = UserProfile(
      uid: 'test-uid',
      email: email,
      displayName: displayName,
      createdAt: DateTime(2026, 12, 1),
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<UserProfile> signInWithEmail(String email, String password) async {
    _currentUser = UserProfile(
      uid: 'test-uid',
      email: email,
      displayName: 'Test Shopper',
      createdAt: DateTime(2026, 12, 1),
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> updateDisplayName(String displayName) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(displayName: displayName);
      _controller.add(_currentUser);
    }
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    _currentUser = null;
    _controller.add(null);
  }

  void dispose() => _controller.close();
}

class _InMemoryPreferencesRepository implements PreferencesRepository {
  final StreamController<UserPreferences> _controller =
      StreamController<UserPreferences>.broadcast();
  UserPreferences _prefs = const UserPreferences();

  @override
  Stream<UserPreferences> watchPreferences(String userId) async* {
    yield _prefs;
    yield* _controller.stream;
  }

  @override
  Future<void> savePreferences(
    String userId,
    UserPreferences preferences,
  ) async {
    _prefs = preferences;
    _controller.add(_prefs);
  }

  void dispose() => _controller.close();
}

class _InMemoryShoppingRepository implements ShoppingRepository {
  final StreamController<List<ShoppingItem>> _controller =
      StreamController<List<ShoppingItem>>.broadcast();
  final List<ShoppingItem> _items = <ShoppingItem>[];
  int _seq = 0;

  @override
  Stream<List<ShoppingItem>> watchItems(String userId) async* {
    yield List<ShoppingItem>.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<void> upsertItem(ShoppingItem item) async {
    final id = item.id.isEmpty ? 'item-${++_seq}' : item.id;
    final stored = item.copyWith(id: id);
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      _items[idx] = stored;
    } else {
      _items.insert(0, stored);
    }
    _controller.add(List<ShoppingItem>.unmodifiable(_items));
  }

  @override
  Future<void> deleteItem(String userId, String itemId) async {
    _items.removeWhere((e) => e.id == itemId);
    _controller.add(List<ShoppingItem>.unmodifiable(_items));
  }

  @override
  Future<void> togglePurchased(
    ShoppingItem item, {
    required bool isPurchased,
    String? storeName,
  }) async {
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      _items[idx] = _items[idx].copyWith(
        isPurchased: isPurchased,
        purchasedAt: isPurchased ? DateTime.now() : null,
        clearPurchasedAt: !isPurchased,
      );
      _controller.add(List<ShoppingItem>.unmodifiable(_items));
    }
  }

  void dispose() => _controller.close();
}

class _InMemoryStoreRepository implements StoreRepository {
  final StreamController<List<SavedStore>> _controller =
      StreamController<List<SavedStore>>.broadcast();
  final List<SavedStore> _stores = <SavedStore>[];
  int _seq = 0;

  @override
  Stream<List<SavedStore>> watchStores(String userId) async* {
    yield List<SavedStore>.unmodifiable(_stores);
    yield* _controller.stream;
  }

  @override
  Future<void> upsertStore(SavedStore store) async {
    final id = store.id.isEmpty ? 'store-${++_seq}' : store.id;
    final stored = store.copyWith(id: id);
    final idx = _stores.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      _stores[idx] = stored;
    } else {
      _stores.add(stored);
    }
    _controller.add(List<SavedStore>.unmodifiable(_stores));
  }

  @override
  Future<void> deleteStore(String userId, String storeId) async {
    _stores.removeWhere((e) => e.id == storeId);
    _controller.add(List<SavedStore>.unmodifiable(_stores));
  }

  void dispose() => _controller.close();
}

class _FakeLocationService implements LocationService {
  LocationDiagnostics _diag = const LocationDiagnostics(
    locationServicesEnabled: true,
    foregroundPermission: LocationPermissionState.granted,
    backgroundPermission: LocationPermissionState.denied,
    accuracyMode: LocationAccuracyMode.precise,
    batteryOptimizationIgnored: false,
  );

  @override
  Future<LocationDiagnostics> getDiagnostics() async => _diag;

  @override
  Future<LocationDiagnostics> requestForegroundPermission() async => _diag;

  @override
  Future<LocationDiagnostics> requestBackgroundPermission() async {
    _diag = const LocationDiagnostics(
      locationServicesEnabled: true,
      foregroundPermission: LocationPermissionState.granted,
      backgroundPermission: LocationPermissionState.granted,
      accuracyMode: LocationAccuracyMode.precise,
      batteryOptimizationIgnored: false,
    );
    return _diag;
  }

  @override
  Future<LocationDiagnostics> requestBatteryOptimizationExemption() async =>
      _diag;

  @override
  Future<LocationSnapshot> getCurrentPosition() async {
    return LocationSnapshot(
      latitude: 28.6139,
      longitude: 77.2090,
      accuracyMeters: 10,
      speedMps: 0.4,
      timestamp: DateTime(2026, 12, 1),
    );
  }

  @override
  Stream<bool> watchServiceStatus() => const Stream<bool>.empty();

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakePlatformConfigService extends PlatformConfigService {
  @override
  Future<ApiConfigStatus> loadApiConfig() async {
    return const ApiConfigStatus(mapsApiKey: '', placesApiKey: '');
  }
}

class _InMemoryNotificationRepository implements NotificationRepository {
  final StreamController<List<NotificationLogEntry>> _controller =
      StreamController<List<NotificationLogEntry>>.broadcast();
  final List<NotificationLogEntry> _entries = <NotificationLogEntry>[];

  @override
  Future<void> clearHistory(String userId) async {
    _entries.clear();
    _controller.add(const <NotificationLogEntry>[]);
  }

  @override
  Future<DateTime?> getLatestDeliveredAtForStore(
    String userId,
    String storeId,
  ) async {
    for (final entry in _entries) {
      if (entry.storeId == storeId && !entry.wasSuppressed) {
        return entry.sentAt;
      }
    }
    return null;
  }

  @override
  Future<void> recordNotification(NotificationLogEntry entry) async {
    _entries.insert(0, entry);
    _controller.add(List<NotificationLogEntry>.unmodifiable(_entries));
  }

  @override
  Stream<List<NotificationLogEntry>> watchNotificationHistory(
    String userId, {
    int limit = 30,
  }) async* {
    yield List<NotificationLogEntry>.unmodifiable(_entries);
    yield* _controller.stream;
  }

  void dispose() => _controller.close();
}

class _FakeGeofencePlatformService implements GeofencePlatformService {
  final StreamController<NativeGeofenceEvent> _triggerController =
      StreamController<NativeGeofenceEvent>.broadcast();
  final StreamController<String> _routeController =
      StreamController<String>.broadcast();
  GeofenceRuntimeStatus _status = const GeofenceRuntimeStatus(
    supported: true,
    registeredCount: 0,
    isMonitoringEnabled: false,
    hasForegroundPermission: true,
    hasBackgroundPermission: false,
  );

  @override
  Stream<NativeGeofenceEvent> get triggerEvents => _triggerController.stream;

  @override
  Stream<String> get routeTaps => _routeController.stream;

  @override
  Future<GeofenceRuntimeStatus> clearGeofences() async {
    _status = const GeofenceRuntimeStatus(
      supported: true,
      registeredCount: 0,
      isMonitoringEnabled: false,
      hasForegroundPermission: true,
      hasBackgroundPermission: false,
    );
    return _status;
  }

  @override
  Future<String?> consumeInitialRoute() async => null;

  @override
  Future<List<NativeGeofenceEvent>> drainPendingEvents() async =>
      const <NativeGeofenceEvent>[];

  @override
  Future<GeofenceRuntimeStatus> getStatus() async => _status;

  @override
  Future<void> recordCooldown({
    required String storeId,
    required DateTime timestamp,
  }) async {}

  @override
  Future<GeofenceRuntimeStatus> syncGeofences({
    required bool monitoringEnabled,
    required bool notificationsEnabled,
    required bool driveByFilterEnabled,
    required double maxDriveBySpeedMps,
    required int cooldownMinutes,
    required int dwellSeconds,
    required List<GeofenceSyncStore> stores,
  }) async {
    _status = GeofenceRuntimeStatus(
      supported: true,
      registeredCount: monitoringEnabled ? stores.length : 0,
      isMonitoringEnabled: monitoringEnabled,
      hasForegroundPermission: true,
      hasBackgroundPermission: true,
    );
    return _status;
  }

  @override
  void dispose() {
    _triggerController.close();
    _routeController.close();
  }
}

class _FakeLocalNotificationService implements LocalNotificationService {
  final List<String> deliveredStoreNames = <String>[];

  @override
  Future<bool> areNotificationsPermitted() async => true;

  @override
  Future<String?> getInitialLaunchRoute() async => null;

  @override
  Future<void> initialize({
    void Function(String route)? onNotificationTap,
  }) async {}

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<void> showStoreReminder({
    required String storeId,
    required String storeName,
    required List<ShoppingItem> matchedItems,
    double? distanceMeters,
  }) async {
    deliveredStoreNames.add(storeName);
  }
}

class _InMemoryHistoryRepository implements HistoryRepository {
  _InMemoryHistoryRepository(List<ShoppingHistoryEntry> initial)
    : _entries = List<ShoppingHistoryEntry>.from(initial);

  final StreamController<List<ShoppingHistoryEntry>> _controller =
      StreamController<List<ShoppingHistoryEntry>>.broadcast();
  final List<ShoppingHistoryEntry> _entries;

  @override
  Future<void> clearHistory(String userId) async {
    _entries.clear();
    _controller.add(const <ShoppingHistoryEntry>[]);
  }

  @override
  Future<void> deleteHistoryEntry(String userId, String historyId) async {
    _entries.removeWhere((e) => e.id == historyId);
    _controller.add(List<ShoppingHistoryEntry>.unmodifiable(_entries));
  }

  @override
  Future<void> recordPurchase(ShoppingHistoryEntry entry) async {
    _entries.insert(0, entry);
    _controller.add(List<ShoppingHistoryEntry>.unmodifiable(_entries));
  }

  @override
  Stream<List<ShoppingHistoryEntry>> watchHistory(String userId) async* {
    yield List<ShoppingHistoryEntry>.unmodifiable(_entries);
    yield* _controller.stream;
  }

  void dispose() => _controller.close();
}

void main() {
  testWidgets(
    'Phase 7 flow supports auth, GPS stores, geofence sync, notifications, and history suggestions',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime.now();
      final fakeAuth = _InMemoryAuthRepository();
      final fakePrefs = _InMemoryPreferencesRepository();
      final fakeShopping = _InMemoryShoppingRepository();
      final fakeStores = _InMemoryStoreRepository();
      final fakeNotifs = _InMemoryNotificationRepository();
      final fakeHistory = _InMemoryHistoryRepository(<ShoppingHistoryEntry>[
        ShoppingHistoryEntry(
          id: 'h2',
          userId: 'test-uid',
          itemId: 'hist-1',
          itemName: 'Organic Oats',
          category: ShoppingCategory.groceries,
          quantity: 1,
          unit: 'pack',
          purchasedAt: now.subtract(const Duration(days: 7)),
        ),
        ShoppingHistoryEntry(
          id: 'h1',
          userId: 'test-uid',
          itemId: 'hist-1',
          itemName: 'Organic Oats',
          category: ShoppingCategory.groceries,
          quantity: 1,
          unit: 'pack',
          purchasedAt: now.subtract(const Duration(days: 14)),
        ),
      ]);
      final fakeLocation = _FakeLocationService();
      final fakeConfig = _FakePlatformConfigService();
      final fakeGeofencePlatform = _FakeGeofencePlatformService();
      final fakeLocalNotifs = _FakeLocalNotificationService();
      addTearDown(() {
        fakeAuth.dispose();
        fakePrefs.dispose();
        fakeShopping.dispose();
        fakeStores.dispose();
        fakeNotifs.dispose();
        fakeHistory.dispose();
        fakeGeofencePlatform.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            preferencesRepositoryProvider.overrideWithValue(fakePrefs),
            shoppingRepositoryProvider.overrideWithValue(fakeShopping),
            storeRepositoryProvider.overrideWithValue(fakeStores),
            notificationRepositoryProvider.overrideWithValue(fakeNotifs),
            historyRepositoryProvider.overrideWithValue(fakeHistory),
            locationServiceProvider.overrideWithValue(fakeLocation),
            platformConfigServiceProvider.overrideWithValue(fakeConfig),
            geofencePlatformServiceProvider.overrideWithValue(
              fakeGeofencePlatform,
            ),
            localNotificationServiceProvider.overrideWithValue(fakeLocalNotifs),
          ],
          child: const SmartShoppingApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Onboarding -> Login -> Registration -> Authenticated Dashboard.
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Abhishek Singh',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'abhishek@test.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'secret123',
      );
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsOneWidget);

      // Go to Map tab -> Add Store -> capture GPS coordinates -> save "FreshMart".
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Store').first);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Use Current GPS'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use Current GPS'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Store Name'),
        'FreshMart',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Store Address'),
        'Main Market Road',
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Store'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Store'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Verify GPS distance badge appears on MapScreen.
      expect(find.text('FreshMart'), findsOneWidget);
      expect(find.text('0 m (In radius)'), findsOneWidget);

      // Open FreshMart details and add a linked item ("Milk").
      await tester.ensureVisible(find.text('FreshMart'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FreshMart'));
      await tester.pumpAndSettle();
      expect(find.text('Pending Items Here (0)'), findsOneWidget);

      await tester.ensureVisible(find.text('Add Item for This Store'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Item for This Store'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item Name'),
        'Milk',
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('Pending Items Here (1)'), findsOneWidget);

      // Return to Map -> open Location Settings, inspect diagnostics, and enable geofence sync.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.tune_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Granted (Precise)'), findsOneWidget);
      expect(find.text('Allow Always'), findsOneWidget);
      await tester.tap(find.text('Allow Always'));
      await tester.pumpAndSettle();
      expect(find.text('Always Granted'), findsOneWidget);

      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Enable Background Monitoring'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enable Background Monitoring'));
      await tester.pumpAndSettle();
      expect(
        find.text('1 active store geofence(s) registered'),
        findsOneWidget,
      );

      // Navigate back -> Home -> Notification Settings -> send test alert.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Send Test Reminder Notification'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send Test Reminder Notification'));
      await tester.pumpAndSettle(const Duration(seconds: 5));
      expect(fakeLocalNotifs.deliveredStoreNames, ['FreshMart']);
      expect(find.text('Recent Reminder Log (1)'), findsOneWidget);
      expect(find.text('Items: Milk'), findsOneWidget);

      // Return to Home -> History tab -> add recurring suggestion "Organic Oats" to list.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Recurring Suggestions (1)'), findsOneWidget);
      expect(find.text('Completed Purchases (2)'), findsOneWidget);
      expect(find.text('Organic Oats'), findsWidgets);

      await tester.ensureVisible(find.text('Add to List'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to List'));
      await tester.pumpAndSettle();
      expect(find.text('Added "Organic Oats" back to your list.'), findsAny);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      await tester.drag(find.byType(ListView).last, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('Recurring Suggestions (0)'), findsOneWidget);
    },
  );
}
