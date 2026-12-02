import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/repositories/app_repositories.dart';
import 'package:smart_shopping_assistant/core/services/location_service.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/location/application/location_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

class _MockLocationService extends Mock implements LocationService {}

class _FakeAuthRepo extends Mock implements AuthRepository {}

class _FakeStoreRepo extends Mock implements StoreRepository {}

void main() {
  group('LocationDiagnostics & CurrentPosition providers', () {
    late _MockLocationService mockLocation;
    late _FakeAuthRepo mockAuth;
    late _FakeStoreRepo mockStore;
    late StreamController<bool> serviceStatusController;

    const grantedPrecise = LocationDiagnostics(
      locationServicesEnabled: true,
      foregroundPermission: LocationPermissionState.granted,
      backgroundPermission: LocationPermissionState.denied,
      accuracyMode: LocationAccuracyMode.precise,
      batteryOptimizationIgnored: false,
    );

    const grantedAll = LocationDiagnostics(
      locationServicesEnabled: true,
      foregroundPermission: LocationPermissionState.granted,
      backgroundPermission: LocationPermissionState.granted,
      accuracyMode: LocationAccuracyMode.precise,
      batteryOptimizationIgnored: true,
    );

    setUp(() {
      mockLocation = _MockLocationService();
      mockAuth = _FakeAuthRepo();
      mockStore = _FakeStoreRepo();
      serviceStatusController = StreamController<bool>.broadcast();

      when(
        () => mockLocation.watchServiceStatus(),
      ).thenAnswer((_) => serviceStatusController.stream);
      when(() => mockAuth.authStateChanges()).thenAnswer(
        (_) => Stream<UserProfile?>.value(
          const UserProfile(
            uid: 'u1',
            email: 'a@b.com',
            displayName: 'Shopper',
          ),
        ),
      );
      when(() => mockStore.watchStores('u1')).thenAnswer(
        (_) => Stream<List<SavedStore>>.value(const <SavedStore>[
          SavedStore(
            id: 's1',
            userId: 'u1',
            name: 'Corner Store',
            address: 'Road 1',
            category: StoreCategory.groceryStore,
            latitude: 28.6139,
            longitude: 77.2090,
          ),
        ]),
      );
    });

    tearDown(() async {
      await serviceStatusController.close();
    });

    ProviderContainer createContainer() {
      final container = ProviderContainer(
        overrides: [
          locationServiceProvider.overrideWithValue(mockLocation),
          authRepositoryProvider.overrideWithValue(mockAuth),
          storeRepositoryProvider.overrideWithValue(mockStore),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('handles denied permission and disabled GPS gracefully', () async {
      when(
        () => mockLocation.getDiagnostics(),
      ).thenAnswer((_) async => grantedPrecise);
      when(() => mockLocation.getCurrentPosition()).thenThrow(
        const LocationIssueException(
          'GPS disabled',
          isServiceDisabled: true,
        ),
      );

      final container = createContainer();
      final result = await container
          .read(currentPositionProvider.notifier)
          .detectCurrentPosition();

      expect(result, isNull);
      final posState = container.read(currentPositionProvider);
      expect(posState.hasError, isTrue);
      expect(posState.error, isA<LocationIssueException>());
    });

    test('requests background & battery exemption and computes store distances', () async {
      when(
        () => mockLocation.getDiagnostics(),
      ).thenAnswer((_) async => grantedPrecise);
      when(
        () => mockLocation.requestBackgroundPermission(),
      ).thenAnswer((_) async => grantedAll);
      when(() => mockLocation.getCurrentPosition()).thenAnswer(
        (_) async => LocationSnapshot(
          latitude: 28.6139,
          longitude: 77.2090,
          accuracyMeters: 12,
          speedMps: 0.5,
          timestamp: DateTime(2026, 12, 1),
        ),
      );

      final container = createContainer();
      final authSub = container.listen(authStateProvider, (_, _) {});
      await container.read(authStateProvider.future);
      final storesSub = container.listen(savedStoresProvider, (_, _) {});
      final diagSub = container.listen(locationDiagnosticsProvider, (_, _) {});
      addTearDown(authSub.close);
      addTearDown(storesSub.close);
      addTearDown(diagSub.close);
      await container.read(savedStoresProvider.future);

      final initialDiag = await container.read(
        locationDiagnosticsProvider.future,
      );
      expect(initialDiag.hasBackgroundAccess, isFalse);

      await container
          .read(locationDiagnosticsProvider.notifier)
          .requestBackground();
      expect(
        container.read(locationDiagnosticsProvider).value?.hasBackgroundAccess,
        isTrue,
      );

      final snapshot = await container
          .read(currentPositionProvider.notifier)
          .detectCurrentPosition();
      expect(snapshot?.latitude, 28.6139);

      final distances = container.read(storeDistancesProvider);
      expect(distances['s1'], 0);
    });
  });
}
