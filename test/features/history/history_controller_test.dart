import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/repositories/app_repositories.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/history/application/history_providers.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';

class _MockAuthRepo extends Mock implements AuthRepository {}

class _MockPrefsRepo extends Mock implements PreferencesRepository {}

class _MockShoppingRepo extends Mock implements ShoppingRepository {}

class _MockHistoryRepo extends Mock implements HistoryRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      ShoppingItem(
        id: 'fallback',
        userId: 'u1',
        name: 'Fallback',
        category: ShoppingCategory.other,
        createdAt: DateTime(2026, 12, 1),
      ),
    );
  });

  group('HistoryController & recurringSuggestionsProvider', () {
    late _MockAuthRepo mockAuth;
    late _MockPrefsRepo mockPrefs;
    late _MockShoppingRepo mockShopping;
    late _MockHistoryRepo mockHistory;

    setUp(() {
      mockAuth = _MockAuthRepo();
      mockPrefs = _MockPrefsRepo();
      mockShopping = _MockShoppingRepo();
      mockHistory = _MockHistoryRepo();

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
          const UserPreferences(recurringSuggestionsEnabled: true),
        ),
      );
      when(() => mockShopping.watchItems('u1')).thenAnswer(
        (_) => Stream<List<ShoppingItem>>.value(const <ShoppingItem>[]),
      );

      final now = DateTime.now();
      when(() => mockHistory.watchHistory('u1')).thenAnswer(
        (_) => Stream<List<ShoppingHistoryEntry>>.value(<ShoppingHistoryEntry>[
          ShoppingHistoryEntry(
            id: 'h2',
            userId: 'u1',
            itemId: 'i1',
            itemName: 'Coffee Beans',
            category: ShoppingCategory.groceries,
            quantity: 1,
            unit: 'bag',
            storeId: 's1',
            storeName: 'FreshMart',
            purchasedAt: now.subtract(const Duration(days: 7)),
          ),
          ShoppingHistoryEntry(
            id: 'h1',
            userId: 'u1',
            itemId: 'i1',
            itemName: 'Coffee Beans',
            category: ShoppingCategory.groceries,
            quantity: 1,
            unit: 'bag',
            storeId: 's1',
            storeName: 'FreshMart',
            purchasedAt: now.subtract(const Duration(days: 14)),
          ),
        ]),
      );
      when(() => mockShopping.upsertItem(any())).thenAnswer((_) async {});
      when(() => mockHistory.clearHistory('u1')).thenAnswer((_) async {});
    });

    test('computes suggestions and re-adds item to shopping list', () async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          preferencesRepositoryProvider.overrideWithValue(mockPrefs),
          shoppingRepositoryProvider.overrideWithValue(mockShopping),
          historyRepositoryProvider.overrideWithValue(mockHistory),
        ],
      );
      addTearDown(container.dispose);

      // Keep active subscriptions as Riverpod 3 pauses un-listened StreamProviders.
      final subs = [
        container.listen(authStateProvider, (_, _) {}),
        container.listen(userPreferencesProvider, (_, _) {}),
        container.listen(shoppingItemsProvider, (_, _) {}),
        container.listen(shoppingHistoryProvider, (_, _) {}),
      ];
      addTearDown(() {
        for (final sub in subs) {
          sub.close();
        }
      });

      await container.read(authStateProvider.future);
      await container.read(userPreferencesProvider.future);
      await container.read(shoppingItemsProvider.future);
      await container.read(shoppingHistoryProvider.future);

      final suggestions = container.read(recurringSuggestionsProvider);
      expect(suggestions, hasLength(1));
      expect(suggestions.first.itemName, 'Coffee Beans');

      await container
          .read(historyControllerProvider.notifier)
          .addSuggestionToList(suggestions.first);

      final captured =
          verify(() => mockShopping.upsertItem(captureAny())).captured.single
              as ShoppingItem;
      expect(captured.name, 'Coffee Beans');
      expect(captured.isPurchased, isFalse);
      expect(captured.storeId, 's1');

      await container.read(historyControllerProvider.notifier).clearHistory();
      verify(() => mockHistory.clearHistory('u1')).called(1);
    });
  });
}
