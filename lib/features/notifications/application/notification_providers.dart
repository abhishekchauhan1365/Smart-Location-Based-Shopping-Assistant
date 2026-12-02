import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';
import '../../../core/services/geofence_platform_service.dart';
import '../../../core/services/local_notification_service.dart';
import '../../../core/utils/context_aware_reminder_engine.dart';
import '../../../core/utils/geo_distance.dart';
import '../../../core/utils/reminder_deduplicator.dart';
import '../../../core/utils/store_matcher.dart';
import '../../auth/application/auth_providers.dart';
import '../../shopping_list/application/shopping_providers.dart';
import '../../stores/application/store_providers.dart';
import '../data/firestore_notification_repository.dart';

/// Repository provider for notification history & cooldown audit logs.
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return FirestoreNotificationRepository();
});

/// Platform bridge provider for Android Play Services `GeofencingClient`.
final geofencePlatformServiceProvider = Provider<GeofencePlatformService>((
  ref,
) {
  final service = AndroidGeofencePlatformService();
  ref.onDispose(service.dispose);
  return service;
});

/// Service provider for Android/device local notifications.
final localNotificationServiceProvider = Provider<LocalNotificationService>((
  ref,
) {
  return DeviceLocalNotificationService();
});

/// Streams recent delivered and suppressed proximity reminders for the current user.
final notificationHistoryProvider = StreamProvider<List<NotificationLogEntry>>((
  ref,
) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream<List<NotificationLogEntry>>.value(
      const <NotificationLogEntry>[],
    );
  }
  return ref
      .watch(notificationRepositoryProvider)
      .watchNotificationHistory(user.uid);
});

/// Tracks and requests Android 13+ (`POST_NOTIFICATIONS`) notification permission.
class NotificationPermissionNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    return ref
        .read(localNotificationServiceProvider)
        .areNotificationsPermitted();
  }

  Future<void> refresh() async {
    state = AsyncData(
      await ref
          .read(localNotificationServiceProvider)
          .areNotificationsPermitted(),
    );
  }

  Future<bool> requestPermission() async {
    state = const AsyncLoading();
    final granted = await ref
        .read(localNotificationServiceProvider)
        .requestNotificationPermission();
    state = AsyncData(granted);
    return granted;
  }
}

final notificationPermissionProvider =
    AsyncNotifierProvider<NotificationPermissionNotifier, bool>(
      NotificationPermissionNotifier.new,
    );

/// Tracks native Android geofence registration status (`registeredCount`, errors, perms).
class GeofenceStatusNotifier extends AsyncNotifier<GeofenceRuntimeStatus> {
  @override
  Future<GeofenceRuntimeStatus> build() {
    return ref.read(geofencePlatformServiceProvider).getStatus();
  }

  Future<void> refresh() async {
    state = AsyncData(
      await ref.read(geofencePlatformServiceProvider).getStatus(),
    );
  }

  void setStatus(GeofenceRuntimeStatus next) {
    state = AsyncData(next);
  }
}

final geofenceStatusProvider =
    AsyncNotifierProvider<GeofenceStatusNotifier, GeofenceRuntimeStatus>(
      GeofenceStatusNotifier.new,
    );

/// Coordinates native geofence registration, background event draining, cooldown
/// deduplication, and local notification delivery.
class GeofenceNotificationCoordinator {
  GeofenceNotificationCoordinator(this._ref);

  final Ref _ref;
  final Map<String, DateTime> _recentAlerts = <String, DateTime>{};
  final StreamController<String> _navigationController =
      StreamController<String>.broadcast();

  StreamSubscription<NativeGeofenceEvent>? _eventSub;
  StreamSubscription<String>? _nativeRouteSub;
  bool _started = false;
  bool _syncInFlight = false;
  bool _syncPending = false;
  String? _lastSyncSignature;

  Stream<String> get navigationRoutes => _navigationController.stream;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final notifService = _ref.read(localNotificationServiceProvider);
    final geofenceService = _ref.read(geofencePlatformServiceProvider);

    await notifService.initialize(
      onNotificationTap: (route) => _navigationController.add(route),
    );

    _eventSub = geofenceService.triggerEvents.listen(
      (event) => handleGeofenceEvent(event),
    );
    _nativeRouteSub = geofenceService.routeTaps.listen(
      (route) => _navigationController.add(route),
    );

    final launchRoute =
        await notifService.getInitialLaunchRoute() ??
        await geofenceService.consumeInitialRoute();
    if (launchRoute != null && launchRoute.isNotEmpty) {
      _navigationController.add(launchRoute);
    }

    await drainNativeBackgroundEvents();
    await syncNow(force: true);
  }

  Future<void> onAppResumed() async {
    final route = await _ref
        .read(geofencePlatformServiceProvider)
        .consumeInitialRoute();
    if (route != null && route.isNotEmpty) {
      _navigationController.add(route);
    }
    await drainNativeBackgroundEvents();
    await _ref.read(geofenceStatusProvider.notifier).refresh();
    await _ref.read(notificationPermissionProvider.notifier).refresh();
  }

  Future<void> syncNow({bool force = false}) async {
    if (_syncInFlight) {
      _syncPending = true;
      return;
    }

    _syncInFlight = true;
    try {
      final user = _ref.read(authStateProvider).value;
      final geofenceService = _ref.read(geofencePlatformServiceProvider);

      if (user == null) {
        if (force || _lastSyncSignature != 'signed-out') {
          _lastSyncSignature = 'signed-out';
          final status = await geofenceService.clearGeofences();
          _ref.read(geofenceStatusProvider.notifier).setStatus(status);
        }
        return;
      }

      final prefs =
          _ref.read(userPreferencesProvider).value ?? const UserPreferences();
      final stores =
          _ref.read(savedStoresProvider).value ?? const <SavedStore>[];
      final items =
          _ref.read(shoppingItemsProvider).value ?? const <ShoppingItem>[];

      final activeStores = stores.where((store) => store.isActive).toList();
      final syncStores = activeStores.map((store) {
        final matched = StoreMatcher.pendingItemsForStore(items, store);
        return GeofenceSyncStore(
          store: store,
          pendingCount: matched.length,
          pendingSummary: ReminderDeduplicator.summarizeItems(matched),
        );
      }).toList();

      final signature = [
        user.uid,
        prefs.monitoringEnabled,
        prefs.notificationsEnabled,
        prefs.driveByFilterEnabled,
        prefs.maxDriveBySpeedMps,
        prefs.cooldownMinutes,
        prefs.dwellSeconds,
        ...syncStores.map(
          (entry) =>
              '${entry.store.id}:${entry.store.latitude}:${entry.store.longitude}:'
              '${entry.store.radiusMeters}:${entry.pendingCount}:${entry.pendingSummary}',
        ),
      ].join('|');

      if (!force && signature == _lastSyncSignature) {
        return;
      }
      _lastSyncSignature = signature;

      final status = await geofenceService.syncGeofences(
        monitoringEnabled: prefs.monitoringEnabled,
        notificationsEnabled: prefs.notificationsEnabled,
        driveByFilterEnabled: prefs.driveByFilterEnabled,
        maxDriveBySpeedMps: prefs.maxDriveBySpeedMps,
        cooldownMinutes: prefs.cooldownMinutes,
        dwellSeconds: prefs.dwellSeconds,
        stores: syncStores,
      );
      _ref.read(geofenceStatusProvider.notifier).setStatus(status);
    } finally {
      _syncInFlight = false;
      if (_syncPending) {
        _syncPending = false;
        unawaited(syncNow());
      }
    }
  }

  /// Persists any notifications delivered or suppressed natively while Dart was closed.
  Future<void> drainNativeBackgroundEvents() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final pending = await _ref
        .read(geofencePlatformServiceProvider)
        .drainPendingEvents();
    if (pending.isEmpty) return;

    final stores = _ref.read(savedStoresProvider).value ?? const <SavedStore>[];
    final items =
        _ref.read(shoppingItemsProvider).value ?? const <ShoppingItem>[];
    final notifRepo = _ref.read(notificationRepositoryProvider);

    for (final event in pending) {
      if (event.transitionType == 'exit') continue;

      final store = findStoreById(stores, event.storeId);
      final matched = store == null
          ? const <ShoppingItem>[]
          : StoreMatcher.pendingItemsForStore(
              items,
              store,
              requireActive: false,
            );
      final distanceMeters =
          (store != null && event.latitude != null && event.longitude != null)
          ? GeoDistance.metersBetween(
              startLat: event.latitude!,
              startLng: event.longitude!,
              endLat: store.latitude,
              endLng: store.longitude,
            )
          : null;

      if (event.deliveredNatively || event.suppressionReason != null) {
        if (event.deliveredNatively) {
          _recentAlerts[event.storeId] = event.timestamp;
        }
        await notifRepo.recordNotification(
          NotificationLogEntry(
            id: '',
            userId: user.uid,
            storeId: event.storeId,
            storeName: store?.name ?? event.storeName,
            matchedItemNames: matched.map((i) => i.name).toList(),
            itemCount: matched.length,
            wasSuppressed: !event.deliveredNatively,
            suppressionReason: event.suppressionReason,
            transitionType: event.transitionType,
            distanceMeters: distanceMeters,
            speedMps: event.speedMps,
            accuracyMeters: event.accuracyMeters,
            sentAt: event.timestamp,
          ),
        );
      } else {
        await handleGeofenceEvent(event);
      }
    }
  }

  /// Evaluates a native geofence event against pending store items and cooldowns.
  Future<NotificationLogEntry?> handleGeofenceEvent(
    NativeGeofenceEvent event, {
    DateTime? nowOverride,
  }) async {
    if (event.transitionType == 'exit') return null;

    final user = _ref.read(authStateProvider).value;
    if (user == null) return null;

    final stores = _ref.read(savedStoresProvider).value ?? const <SavedStore>[];
    final store = findStoreById(stores, event.storeId);
    final storeName = store?.name ?? event.storeName;
    final items =
        _ref.read(shoppingItemsProvider).value ?? const <ShoppingItem>[];
    final matched = store == null
        ? const <ShoppingItem>[]
        : StoreMatcher.pendingItemsForStore(items, store, requireActive: false);
    final prefs =
        _ref.read(userPreferencesProvider).value ?? const UserPreferences();
    final now = nowOverride ?? event.timestamp;
    final notifRepo = _ref.read(notificationRepositoryProvider);
    final geofenceService = _ref.read(geofencePlatformServiceProvider);
    final notifService = _ref.read(localNotificationServiceProvider);

    final distanceMeters =
        (store != null && event.latitude != null && event.longitude != null)
        ? GeoDistance.metersBetween(
            startLat: event.latitude!,
            startLng: event.longitude!,
            endLat: store.latitude,
            endLng: store.longitude,
          )
        : null;

    String? suppressionReason;
    if (!prefs.notificationsEnabled) {
      suppressionReason = 'Notifications disabled in settings';
    } else if (store != null && !store.isActive) {
      suppressionReason = 'Store monitoring paused by user';
    } else if (matched.isEmpty) {
      suppressionReason = 'No unpurchased items match $storeName';
    } else {
      final contextDecision = ContextAwareReminderEngine.evaluate(
        event: event,
        preferences: prefs,
      );
      suppressionReason = contextDecision.suppressionReason;
      if (suppressionReason == null) {
        var latestSent = _recentAlerts[event.storeId];
        latestSent ??= await notifRepo.getLatestDeliveredAtForStore(
          user.uid,
          event.storeId,
        );
        if (ReminderDeduplicator.isWithinCooldown(
          lastDeliveredAt: latestSent,
          now: now,
          cooldownMinutes: prefs.cooldownMinutes,
        )) {
          suppressionReason =
              'Suppressed by ${prefs.cooldownMinutes}-min cooldown window';
        }
      }
    }

    if (suppressionReason != null) {
      final suppressedEntry = NotificationLogEntry(
        id: '',
        userId: user.uid,
        storeId: event.storeId,
        storeName: storeName,
        matchedItemNames: matched.map((item) => item.name).toList(),
        itemCount: matched.length,
        wasSuppressed: true,
        suppressionReason: suppressionReason,
        transitionType: event.transitionType,
        distanceMeters: distanceMeters,
        speedMps: event.speedMps,
        accuracyMeters: event.accuracyMeters,
        sentAt: now,
      );
      await notifRepo.recordNotification(suppressedEntry);
      return suppressedEntry;
    }

    await notifService.showStoreReminder(
      storeId: event.storeId,
      storeName: storeName,
      matchedItems: matched,
      distanceMeters: distanceMeters,
    );
    _recentAlerts[event.storeId] = now;
    await geofenceService.recordCooldown(
      storeId: event.storeId,
      timestamp: now,
    );

    final deliveredEntry = NotificationLogEntry(
      id: '',
      userId: user.uid,
      storeId: event.storeId,
      storeName: storeName,
      matchedItemNames: matched.map((item) => item.name).toList(),
      itemCount: matched.length,
      wasSuppressed: false,
      transitionType: event.transitionType,
      distanceMeters: distanceMeters,
      speedMps: event.speedMps,
      accuracyMeters: event.accuracyMeters,
      sentAt: now,
    );
    await notifRepo.recordNotification(deliveredEntry);
    return deliveredEntry;
  }

  /// Dispatches a real local notification & history record for user verification.
  Future<NotificationLogEntry> sendVerificationNotification({
    SavedStore? targetStore,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      throw StateError('Sign in required to send a reminder.');
    }

    final stores = _ref.read(savedStoresProvider).value ?? const <SavedStore>[];
    final items =
        _ref.read(shoppingItemsProvider).value ?? const <ShoppingItem>[];
    final store =
        targetStore ??
        (stores.isNotEmpty
            ? stores.first
            : SavedStore(
                id: 'demo-store-check',
                userId: user.uid,
                name: 'Saved Store',
                address: 'Verification Check',
                category: StoreCategory.groceryStore,
                latitude: 0,
                longitude: 0,
              ));
    final matched = stores.isNotEmpty
        ? StoreMatcher.pendingItemsForStore(items, store, requireActive: false)
        : items.where((i) => !i.isPurchased).toList();

    final displayItems = matched.isNotEmpty
        ? matched
        : <ShoppingItem>[
            ShoppingItem(
              id: 'sample-item',
              userId: user.uid,
              name: 'Pending Shopping Checklist',
              category: ShoppingCategory.groceries,
              createdAt: DateTime.now(),
            ),
          ];

    await _ref
        .read(localNotificationServiceProvider)
        .showStoreReminder(
          storeId: store.id,
          storeName: store.name,
          matchedItems: displayItems,
        );

    final now = DateTime.now();
    final entry = NotificationLogEntry(
      id: '',
      userId: user.uid,
      storeId: store.id,
      storeName: store.name,
      matchedItemNames: displayItems.map((i) => i.name).toList(),
      itemCount: displayItems.length,
      wasSuppressed: false,
      transitionType: 'manual_test',
      sentAt: now,
    );
    await _ref.read(notificationRepositoryProvider).recordNotification(entry);
    return entry;
  }

  void dispose() {
    _eventSub?.cancel();
    _nativeRouteSub?.cancel();
    _navigationController.close();
  }
}

final geofenceCoordinatorProvider = Provider<GeofenceNotificationCoordinator>((
  ref,
) {
  final coordinator = GeofenceNotificationCoordinator(ref);
  ref
    ..listen(authStateProvider, (_, _) {
      unawaited(coordinator.drainNativeBackgroundEvents());
      unawaited(coordinator.syncNow());
    })
    ..listen(
      userPreferencesProvider,
      (_, _) => unawaited(coordinator.syncNow()),
    )
    ..listen(savedStoresProvider, (_, _) => unawaited(coordinator.syncNow()))
    ..listen(shoppingItemsProvider, (_, _) => unawaited(coordinator.syncNow()))
    ..onDispose(coordinator.dispose);
  return coordinator;
});
