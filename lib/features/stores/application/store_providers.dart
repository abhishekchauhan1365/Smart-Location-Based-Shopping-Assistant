import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';
import '../../auth/application/auth_providers.dart';
import '../data/firestore_store_repository.dart';

/// Repository provider for user-saved stores (overridable in tests).
final storeRepositoryProvider = Provider<StoreRepository>((ref) {
  return FirestoreStoreRepository();
});

/// Streams all saved stores owned by the currently authenticated user.
final savedStoresProvider = StreamProvider<List<SavedStore>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream<List<SavedStore>>.value(const <SavedStore>[]);
  }
  return ref.watch(storeRepositoryProvider).watchStores(user.uid);
});

/// Looks up a saved store by [storeId] from [savedStoresProvider].
SavedStore? findStoreById(List<SavedStore> stores, String? storeId) {
  if (storeId == null || storeId.isEmpty) return null;
  for (final store in stores) {
    if (store.id == storeId) return store;
  }
  return null;
}

/// Handles saved store mutations (create, edit, radius/active updates, delete).
class StoreController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> saveStore(SavedStore store) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(storeRepositoryProvider).upsertStore(store);
    });
  }

  Future<void> deleteStore(SavedStore store) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(storeRepositoryProvider)
          .deleteStore(store.userId, store.id);
    });
  }

  Future<void> updateRadius(SavedStore store, double radiusMeters) async {
    await saveStore(store.copyWith(radiusMeters: radiusMeters));
  }

  Future<void> toggleActive(SavedStore store, bool isActive) async {
    await saveStore(store.copyWith(isActive: isActive));
  }
}

final storeControllerProvider = AsyncNotifierProvider<StoreController, void>(
  StoreController.new,
);
