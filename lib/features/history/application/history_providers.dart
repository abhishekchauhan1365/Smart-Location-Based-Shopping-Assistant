import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';
import '../../../core/utils/recurring_suggestion_engine.dart';
import '../../auth/application/auth_providers.dart';
import '../../shopping_list/application/shopping_providers.dart';
import '../data/firestore_history_repository.dart';

/// Repository provider for completed shopping history (overridable in tests).
final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  return FirestoreHistoryRepository();
});

/// Streams completed purchase history entries scoped to the signed-in user.
final shoppingHistoryProvider = StreamProvider<List<ShoppingHistoryEntry>>((
  ref,
) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream<List<ShoppingHistoryEntry>>.value(
      const <ShoppingHistoryEntry>[],
    );
  }
  return ref.watch(historyRepositoryProvider).watchHistory(user.uid);
});

/// Rule-based recurring restock suggestions derived from purchase history.
final recurringSuggestionsProvider = Provider<List<RecurringSuggestion>>((ref) {
  final history =
      ref.watch(shoppingHistoryProvider).value ?? const <ShoppingHistoryEntry>[];
  final items =
      ref.watch(shoppingItemsProvider).value ?? const <ShoppingItem>[];
  final enabled =
      ref.watch(userPreferencesProvider).value?.recurringSuggestionsEnabled ??
      true;

  return RecurringSuggestionEngine.generate(
    history: history,
    activeListItems: items,
    enabled: enabled,
  );
});

/// Handles purchase-history mutations and re-adding suggested/past items cleanly.
class HistoryController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> addSuggestionToList(RecurringSuggestion suggestion) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(shoppingRepositoryProvider)
          .upsertItem(suggestion.toShoppingItem(user.uid));
    });
  }

  Future<void> reAddFromHistory(ShoppingHistoryEntry entry) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(shoppingRepositoryProvider)
          .upsertItem(
            ShoppingItem(
              id: '',
              userId: user.uid,
              name: entry.itemName,
              category: entry.category,
              quantity: entry.quantity,
              unit: entry.unit,
              isPurchased: false,
              storeId: entry.storeId,
              createdAt: DateTime.now(),
            ),
          );
    });
  }

  Future<void> deleteEntry(ShoppingHistoryEntry entry) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(historyRepositoryProvider)
          .deleteHistoryEntry(entry.userId, entry.id);
    });
  }

  Future<void> clearHistory() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(historyRepositoryProvider).clearHistory(user.uid);
    });
  }
}

final historyControllerProvider =
    AsyncNotifierProvider<HistoryController, void>(HistoryController.new);
