import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';
import '../../auth/application/auth_providers.dart';
import '../data/firestore_shopping_repository.dart';

/// Repository provider for shopping list items (overridable in tests).
final shoppingRepositoryProvider = Provider<ShoppingRepository>((ref) {
  return FirestoreShoppingRepository();
});

/// Streams all shopping items owned by the currently authenticated user.
final shoppingItemsProvider = StreamProvider<List<ShoppingItem>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream<List<ShoppingItem>>.value(const <ShoppingItem>[]);
  }
  return ref.watch(shoppingRepositoryProvider).watchItems(user.uid);
});

/// Handles shopping item mutations (create, edit, delete, purchase toggle).
class ShoppingListController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> saveItem(ShoppingItem item) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(shoppingRepositoryProvider).upsertItem(item);
    });
  }

  Future<void> deleteItem(ShoppingItem item) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(shoppingRepositoryProvider)
          .deleteItem(item.userId, item.id);
    });
  }

  Future<void> togglePurchased(
    ShoppingItem item, {
    required bool isPurchased,
    String? storeName,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(shoppingRepositoryProvider)
          .togglePurchased(item, isPurchased: isPurchased, storeName: storeName);
    });
  }
}

final shoppingListControllerProvider =
    AsyncNotifierProvider<ShoppingListController, void>(
      ShoppingListController.new,
    );
