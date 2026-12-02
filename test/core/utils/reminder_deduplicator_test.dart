import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/utils/reminder_deduplicator.dart';

void main() {
  group('ReminderDeduplicator', () {
    test('evaluates duplicate cooldown windows accurately', () {
      final t0 = DateTime(2026, 12, 2, 10, 0);

      expect(
        ReminderDeduplicator.isWithinCooldown(
          lastDeliveredAt: null,
          now: t0,
          cooldownMinutes: 240,
        ),
        isFalse,
      );

      expect(
        ReminderDeduplicator.isWithinCooldown(
          lastDeliveredAt: t0,
          now: t0.add(const Duration(minutes: 239)),
          cooldownMinutes: 240,
        ),
        isTrue,
      );

      expect(
        ReminderDeduplicator.isWithinCooldown(
          lastDeliveredAt: t0,
          now: t0.add(const Duration(minutes: 240)),
          cooldownMinutes: 240,
        ),
        isFalse,
      );
    });

    test('builds stable positive IDs and readable item summaries', () {
      expect(
        ReminderDeduplicator.notificationIdForStore('store-1'),
        ReminderDeduplicator.notificationIdForStore('store-1'),
      );
      expect(
        ReminderDeduplicator.notificationIdForStore(''),
        greaterThan(0),
      );

      final items = List.generate(
        5,
        (index) => ShoppingItem(
          id: 'i$index',
          userId: 'u1',
          name: 'Item ${index + 1}',
          category: ShoppingCategory.groceries,
          createdAt: DateTime(2026, 12, 2),
        ),
      );

      expect(
        ReminderDeduplicator.summarizeItems(items),
        'Item 1, Item 2, Item 3, +2 more',
      );
      expect(
        ReminderDeduplicator.buildNotificationBody(items, distanceMeters: 180),
        '180 m away • Needed here: Item 1, Item 2, Item 3, +2 more',
      );
    });
  });
}
