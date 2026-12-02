import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/utils/recurring_suggestion_engine.dart';

void main() {
  ShoppingHistoryEntry historyEntry({
    required String id,
    required String name,
    required DateTime at,
    ShoppingCategory category = ShoppingCategory.dairy,
  }) => ShoppingHistoryEntry(
    id: id,
    userId: 'u1',
    itemId: 'item-$id',
    itemName: name,
    category: category,
    quantity: 1,
    unit: 'L',
    storeId: 's1',
    storeName: 'FreshMart',
    purchasedAt: at,
  );

  group('RecurringSuggestionEngine', () {
    test('detects overdue repeat items with transparent explanations', () {
      final now = DateTime(2026, 12, 16);
      final history = [
        historyEntry(id: 'h1', name: 'Milk', at: DateTime(2026, 12, 1)),
        historyEntry(id: 'h2', name: 'Milk', at: DateTime(2026, 12, 8)),
        historyEntry(id: 'h3', name: 'Bread', at: DateTime(2026, 12, 10)),
      ];

      final suggestions = RecurringSuggestionEngine.generate(
        history: history,
        activeListItems: const <ShoppingItem>[],
        now: now,
      );

      expect(suggestions, hasLength(1));
      final milk = suggestions.first;
      expect(milk.itemName, 'Milk');
      expect(milk.purchaseCount, 2);
      expect(milk.averageIntervalDays, closeTo(7.0, 0.01));
      expect(milk.isOverdue, isTrue);
      expect(milk.explanation, contains('Bought 2 times (avg every 7 days)'));
      expect(milk.explanation, contains('Last bought 8 days ago'));
    });

    test('skips items already pending on the active list or toggled rapidly', () {
      final now = DateTime(2026, 12, 16);
      final history = [
        historyEntry(id: 'h1', name: 'Milk', at: DateTime(2026, 12, 1)),
        historyEntry(id: 'h2', name: 'Milk', at: DateTime(2026, 12, 8)),
        // Two taps 2 hours apart should not produce a false recurring pattern.
        historyEntry(id: 'h3', name: 'Eggs', at: DateTime(2026, 12, 10, 10)),
        historyEntry(id: 'h4', name: 'Eggs', at: DateTime(2026, 12, 10, 12)),
      ];
      final activeItems = [
        ShoppingItem(
          id: 'i1',
          userId: 'u1',
          name: '  milk ',
          category: ShoppingCategory.dairy,
          isPurchased: false,
          createdAt: DateTime(2026, 12, 15),
        ),
      ];

      final suggestions = RecurringSuggestionEngine.generate(
        history: history,
        activeListItems: activeItems,
        now: now,
      );

      expect(suggestions, isEmpty);
    });

    test('returns no suggestions when recurring suggestions are disabled', () {
      final history = [
        historyEntry(id: 'h1', name: 'Milk', at: DateTime(2026, 12, 1)),
        historyEntry(id: 'h2', name: 'Milk', at: DateTime(2026, 12, 8)),
      ];

      final suggestions = RecurringSuggestionEngine.generate(
        history: history,
        activeListItems: const <ShoppingItem>[],
        enabled: false,
        now: DateTime(2026, 12, 16),
      );

      expect(suggestions, isEmpty);
    });
  });
}
