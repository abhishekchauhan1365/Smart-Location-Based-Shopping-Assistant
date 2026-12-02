import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/places_service.dart';
import '../../../core/services/platform_config_service.dart';
import '../../../core/utils/geo_distance.dart';
import '../../stores/application/store_providers.dart';

/// Service provider for device GPS & permissions (overridable in tests).
final locationServiceProvider = Provider<LocationService>((ref) {
  return DeviceLocationService();
});

/// Service provider reading Google Maps / Places API keys from Android BuildConfig.
final platformConfigServiceProvider = Provider<PlatformConfigService>((ref) {
  return PlatformConfigService();
});

/// Service provider calling Google Places API (New) (overridable in tests).
final placesServiceProvider = Provider<GooglePlacesService>((ref) {
  return GooglePlacesService();
});

/// Loads whether Google Maps & Places API keys are configured locally.
final apiConfigProvider = FutureProvider<ApiConfigStatus>((ref) {
  return ref.watch(platformConfigServiceProvider).loadApiConfig();
});

/// Streams live GPS / Location Service enabled/disabled events.
final locationServiceStatusProvider = StreamProvider<bool>((ref) {
  return ref.watch(locationServiceProvider).watchServiceStatus();
});

/// Manages live Android location, permission, accuracy, and battery diagnostics.
class LocationDiagnosticsNotifier
    extends AsyncNotifier<LocationDiagnostics> {
  @override
  Future<LocationDiagnostics> build() {
    ref.listen(locationServiceStatusProvider, (_, _) {
      refresh();
    });
    return ref.read(locationServiceProvider).getDiagnostics();
  }

  Future<void> refresh() async {
    state = AsyncData(
      await ref.read(locationServiceProvider).getDiagnostics(),
    );
  }

  Future<void> requestForeground() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(locationServiceProvider).requestForegroundPermission(),
    );
  }

  Future<void> requestBackground() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(locationServiceProvider).requestBackgroundPermission(),
    );
  }

  Future<void> requestBatteryExemption() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(locationServiceProvider)
          .requestBatteryOptimizationExemption(),
    );
  }

  Future<void> openLocationSettings() async {
    await ref.read(locationServiceProvider).openLocationSettings();
    await refresh();
  }

  Future<void> openAppSettings() async {
    await ref.read(locationServiceProvider).openAppSettings();
    await refresh();
  }
}

final locationDiagnosticsProvider =
    AsyncNotifierProvider<LocationDiagnosticsNotifier, LocationDiagnostics>(
      LocationDiagnosticsNotifier.new,
    );

/// Holds the most recent user GPS fix and detects location on demand.
class CurrentPositionNotifier extends AsyncNotifier<LocationSnapshot?> {
  @override
  FutureOr<LocationSnapshot?> build() => null;

  Future<LocationSnapshot?> detectCurrentPosition() async {
    state = const AsyncLoading();
    final next = await AsyncValue.guard(
      () => ref.read(locationServiceProvider).getCurrentPosition(),
    );
    state = next;
    await ref.read(locationDiagnosticsProvider.notifier).refresh();
    return next.value;
  }
}

final currentPositionProvider =
    AsyncNotifierProvider<CurrentPositionNotifier, LocationSnapshot?>(
      CurrentPositionNotifier.new,
    );

/// Distance in meters from the latest GPS position to each saved store.
final storeDistancesProvider = Provider<Map<String, double>>((ref) {
  final position = ref.watch(currentPositionProvider).value;
  final stores = ref.watch(savedStoresProvider).value ?? const <SavedStore>[];
  if (position == null || stores.isEmpty) {
    return const <String, double>{};
  }

  return <String, double>{
    for (final store in stores)
      store.id: GeoDistance.metersBetween(
        startLat: position.latitude,
        startLng: position.longitude,
        endLat: store.latitude,
        endLng: store.longitude,
      ),
  };
});
