import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/repositories/app_repositories.dart';
import 'package:smart_shopping_assistant/core/services/geofence_platform_service.dart';
import 'package:smart_shopping_assistant/core/services/local_notification_service.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/notifications/application/notification_providers.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

class _MockAuthRepo extends Mock implements AuthRepository {}

class _MockPrefsRepo extends Mock implements PreferencesRepository {}

class _MockStoreRepo extends Mock implements StoreRepository {}

class _MockShoppingRepo extends Mock implements ShoppingRepository {}

class _FakeNotificationRepo implements NotificationRepository {
  final List<NotificationLogEntry> recorded = <NotificationLogEntry>[];

  @override
  Future<void> clearHistory(String userId) async => recorded.clear();

  @override
  Future<DateTime?> getLatestDeliveredAtForStore(
    String userId,
    String storeId,
  ) async {
    for (final entry in recorded.reversed) {
      if (entry.storeId == storeId && !entry.wasSuppressed) {
        return entry.sentAt;
      }
    }
    return null;
  }

  @override
  Future<void> recordNotification(NotificationLogEntry entry) async {
    recorded.add(entry);
  }

  @override
  Stream<List<NotificationLogEntry>> watchNotificationHistory(
    String userId, {
    int limit = 30,
  }) => Stream<List<NotificationLogEntry>>.value(List.unmodifiable(recorded));
}

class _FakeGeofencePlatform implements GeofencePlatformService {
  final StreamController<NativeGeofenceEvent> _triggerController =
      StreamController<NativeGeofenceEvent>.broadcast();
  final StreamController<String> _routeController =
      StreamController<String>.broadcast();
  List<GeofenceSyncStore> lastSyncedStores = const <GeofenceSyncStore>[];
  List<NativeGeofenceEvent> pendingToDrain = <NativeGeofenceEvent>[];
  int recordedCooldowns = 0;

  @override
  Stream<NativeGeofenceEvent> get triggerEvents => _triggerController.stream;

  @override
  Stream<String> get routeTaps => _routeController.stream;

  @override
  Future<GeofenceRuntimeStatus> clearGeofences() async =>
      const GeofenceRuntimeStatus.unsupported();

  @override
  Future<String?> consumeInitialRoute() async => null;

  @override
  Future<List<NativeGeofenceEvent>> drainPendingEvents() async {
    final copy = List<NativeGeofenceEvent>.from(pendingToDrain);
    pendingToDrain.clear();
    return copy;
  }

  @override
  Future<GeofenceRuntimeStatus> getStatus() async => GeofenceRuntimeStatus(
    supported: true,
    registeredCount: lastSyncedStores.length,
    isMonitoringEnabled: lastSyncedStores.isNotEmpty,
    hasForegroundPermission: true,
    hasBackgroundPermission: true,
  );

  @override
  Future<void> recordCooldown({
    required String storeId,
    required DateTime timestamp,
  }) async {
    recordedCooldowns++;
  }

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
    lastSyncedStores = monitoringEnabled ? stores : const <GeofenceSyncStore>[];
    return GeofenceRuntimeStatus(
      supported: true,
      registeredCount: lastSyncedStores.length,
      isMonitoringEnabled: monitoringEnabled,
      hasForegroundPermission: true,
      hasBackgroundPermission: true,
    );
  }

  @override
  void dispose() {
    _triggerController.close();
    _routeController.close();
  }
}

class _FakeLocalNotifs implements LocalNotificationService {
  final List<String> shownTitles = <String>[];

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
    shownTitles.add('$storeName:${matchedItems.length}');
  }
}

void main() {
  group('GeofenceNotificationCoordinator', () {
    late _MockAuthRepo mockAuth;
    late _MockPrefsRepo mockPrefs;
    late _MockStoreRepo mockStores;
    late _MockShoppingRepo mockItems;
    late _FakeNotificationRepo fakeNotifRepo;
    late _FakeGeofencePlatform fakePlatform;
    late _FakeLocalNotifs fakeLocalNotifs;

    setUp(() {
      mockAuth = _MockAuthRepo();
      mockPrefs = _MockPrefsRepo();
      mockStores = _MockStoreRepo();
      mockItems = _MockShoppingRepo();
      fakeNotifRepo = _FakeNotificationRepo();
      fakePlatform = _FakeGeofencePlatform();
      fakeLocalNotifs = _FakeLocalNotifs();

      when(() => mockAuth.authStateChanges()).thenAnswer(
        (_) => Stream<UserProfile?>.value(
          const UserProfile(
            uid: 'u1',
            email: 'a@b.com',
            displayName: 'Abhishek',
          ),
        ),
      );
      when(() => mockPrefs.watchPreferences('u1')).thenAnswer(
        (_) => Stream<UserPreferences>.value(
          const UserPreferences(
            monitoringEnabled: true,
            notificationsEnabled: true,
            cooldownMinutes: 120,
          ),
        ),
      );
      when(() => mockStores.watchStores('u1')).thenAnswer(
        (_) => Stream<List<SavedStore>>.value(const <SavedStore>[
          SavedStore(
            id: 's1',
            userId: 'u1',
            name: 'FreshMart',
            address: 'Sector 2',
            category: StoreCategory.supermarket,
            latitude: 28.6139,
            longitude: 77.2090,
          ),
        ]),
      );
      when(() => mockItems.watchItems('u1')).thenAnswer(
        (_) => Stream<List<ShoppingItem>>.value(<ShoppingItem>[
          ShoppingItem(
            id: 'i1',
            userId: 'u1',
            name: 'Milk',
            category: ShoppingCategory.dairy,
            storeId: 's1',
            createdAt: DateTime(2026, 12, 2),
          ),
        ]),
      );
    });

    Future<ProviderContainer> setupStartedContainer() async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          preferencesRepositoryProvider.overrideWithValue(mockPrefs),
          storeRepositoryProvider.overrideWithValue(mockStores),
          shoppingRepositoryProvider.overrideWithValue(mockItems),
          notificationRepositoryProvider.overrideWithValue(fakeNotifRepo),
          geofencePlatformServiceProvider.overrideWithValue(fakePlatform),
          localNotificationServiceProvider.overrideWithValue(fakeLocalNotifs),
        ],
      );
      addTearDown(container.dispose);

      // Keep active listeners as Riverpod 3 pauses un-listened StreamProviders.
      final subs = [
        container.listen(authStateProvider, (_, _) {}),
        container.listen(userPreferencesProvider, (_, _) {}),
        container.listen(savedStoresProvider, (_, _) {}),
        container.listen(shoppingItemsProvider, (_, _) {}),
      ];
      addTearDown(() {
        for (final sub in subs) {
          sub.close();
        }
      });

      await container.read(authStateProvider.future);
      await container.read(userPreferencesProvider.future);
      await container.read(savedStoresProvider.future);
      await container.read(shoppingItemsProvider.future);
      return container;
    }

    test(
      'syncs active stores and deduplicates repeated geofence triggers',
      () async {
        final container = await setupStartedContainer();
        final coordinator = container.read(geofenceCoordinatorProvider);
        await coordinator.start();

        expect(fakePlatform.lastSyncedStores, hasLength(1));
        expect(fakePlatform.lastSyncedStores.first.pendingCount, 1);
        expect(fakePlatform.lastSyncedStores.first.pendingSummary, 'Milk');

        final t0 = DateTime(2026, 12, 2, 10, 0);
        final firstResult = await coordinator.handleGeofenceEvent(
          NativeGeofenceEvent(
            storeId: 's1',
            storeName: 'FreshMart',
            transitionType: 'dwell',
            timestamp: t0,
            latitude: 28.6139,
            longitude: 77.2090,
          ),
        );
        expect(firstResult?.wasSuppressed, isFalse);
        expect(fakeLocalNotifs.shownTitles, ['FreshMart:1']);
        expect(fakePlatform.recordedCooldowns, 1);

        // Second trigger within 120-minute cooldown must be suppressed and logged.
        final secondResult = await coordinator.handleGeofenceEvent(
          NativeGeofenceEvent(
            storeId: 's1',
            storeName: 'FreshMart',
            transitionType: 'dwell',
            timestamp: t0.add(const Duration(minutes: 30)),
            latitude: 28.6139,
            longitude: 77.2090,
          ),
        );
        expect(secondResult?.wasSuppressed, isTrue);
        expect(secondResult?.suppressionReason, contains('cooldown'));
        expect(fakeLocalNotifs.shownTitles, hasLength(1));
        expect(fakeNotifRepo.recorded, hasLength(2));

        // Exit transitions do not trigger alerts.
        final exitResult = await coordinator.handleGeofenceEvent(
          NativeGeofenceEvent(
            storeId: 's1',
            storeName: 'FreshMart',
            transitionType: 'exit',
            timestamp: t0.add(const Duration(minutes: 40)),
          ),
        );
        expect(exitResult, isNull);
      },
    );

    test(
      'suppresses enter, high-speed, and low-accuracy drive-by signals',
      () async {
        final container = await setupStartedContainer();
        final coordinator = container.read(geofenceCoordinatorProvider);
        await coordinator.start();

        final t0 = DateTime(2026, 12, 2, 11, 0);
        final enter = await coordinator.handleGeofenceEvent(
          NativeGeofenceEvent(
            storeId: 's1',
            storeName: 'FreshMart',
            transitionType: 'enter',
            timestamp: t0,
            speedMps: 1.0,
          ),
        );
        expect(enter?.wasSuppressed, isTrue);
        expect(enter?.suppressionReason, contains('dwell confirmation'));

        final fastDwell = await coordinator.handleGeofenceEvent(
          NativeGeofenceEvent(
            storeId: 's1',
            storeName: 'FreshMart',
            transitionType: 'dwell',
            timestamp: t0.add(const Duration(minutes: 2)),
            speedMps: 12.0,
          ),
        );
        expect(fastDwell?.wasSuppressed, isTrue);
        expect(fastDwell?.suppressionReason, contains('Likely drive-by'));

        final inaccurateDwell = await coordinator.handleGeofenceEvent(
          NativeGeofenceEvent(
            storeId: 's1',
            storeName: 'FreshMart',
            transitionType: 'dwell',
            timestamp: t0.add(const Duration(minutes: 4)),
            accuracyMeters: 150,
          ),
        );
        expect(inaccurateDwell?.wasSuppressed, isTrue);
        expect(inaccurateDwell?.suppressionReason, contains('accuracy'));
        expect(fakeLocalNotifs.shownTitles, isEmpty);
      },
    );

    test(
      'drains native background notifications on startup into history',
      () async {
        fakePlatform.pendingToDrain.add(
          NativeGeofenceEvent(
            storeId: 's1',
            storeName: 'FreshMart',
            transitionType: 'enter',
            timestamp: DateTime(2026, 12, 2, 9, 15),
            deliveredNatively: true,
          ),
        );

        final container = await setupStartedContainer();
        final coordinator = container.read(geofenceCoordinatorProvider);
        await coordinator.start();

        expect(fakeNotifRepo.recorded, hasLength(1));
        expect(fakeNotifRepo.recorded.first.wasSuppressed, isFalse);
        expect(fakeNotifRepo.recorded.first.storeName, 'FreshMart');
        expect(fakeNotifRepo.recorded.first.matchedItemNames, ['Milk']);
      },
    );
  });
}
