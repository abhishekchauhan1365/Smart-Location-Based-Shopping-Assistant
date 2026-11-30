import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/utils/store_matcher.dart';

void main() {
  group('StoreMatcher', () {
    const supermarket = SavedStore(
      id: 's1',
      userId: 'u1',
      name: 'Reliance Fresh',
      address: 'Sector 18',
      category: StoreCategory.supermarket,
      latitude: 28.57,
      longitude: 77.32,
    );

    const secondSupermarket = SavedStore(
      id: 's2',
      userId: 'u1',
      name: 'More Supermarket',
      address: 'Sector 22',
      category: StoreCategory.supermarket,
      latitude: 28.58,
      longitude: 77.33,
    );

    const inactivePharmacy = SavedStore(
      id: 's3',
      userId: 'u1',
      name: 'Apollo Pharmacy',
      address: 'Main Road',
      category: StoreCategory.pharmacy,
      latitude: 28.59,
      longitude: 77.34,
      isActive: false,
    );

    final now = DateTime(2026, 12, 1);

    test('matches explicit storeId exclusively', () {
      final milk = ShoppingItem(
        id: 'i1',
        userId: 'u1',
        name: 'Milk',
        category: ShoppingCategory.dairy,
        storeId: 's1',
        storeCategory: StoreCategory.supermarket,
        createdAt: now,
      );

      expect(StoreMatcher.matchesStore(milk, supermarket), isTrue);
      expect(StoreMatcher.matchesStore(milk, secondSupermarket), isFalse);
    });

    test('matches storeCategory when storeId is omitted', () {
      final bread = ShoppingItem(
        id: 'i2',
        userId: 'u1',
        name: 'Bread',
        category: ShoppingCategory.groceries,
        storeCategory: StoreCategory.supermarket,
        createdAt: now,
      );

      expect(StoreMatcher.matchesStore(bread, supermarket), isTrue);
      expect(StoreMatcher.matchesStore(bread, secondSupermarket), isTrue);
      expect(StoreMatcher.matchesStore(bread, inactivePharmacy), isFalse);
      expect(
        StoreMatcher.matchesStore(
          bread,
          supermarket.copyWith(isActive: false),
        ),
        isFalse,
      );
    });

    test('excludes purchased items and checks active flag for unassigned items', () {
      final purchasedMilk = ShoppingItem(
        id: 'i3',
        userId: 'u1',
        name: 'Purchased Milk',
        category: ShoppingCategory.dairy,
        storeId: 's1',
        isPurchased: true,
        createdAt: now,
      );
      final genericItem = ShoppingItem(
        id: 'i4',
        userId: 'u1',
        name: 'AA Batteries',
        category: ShoppingCategory.electronics,
        createdAt: now,
      );

      final matches = StoreMatcher.pendingItemsForStore(
        [purchasedMilk, genericItem],
        supermarket,
      );
      expect(matches.map((e) => e.id), ['i4']);
      expect(StoreMatcher.matchesStore(genericItem, inactivePharmacy), isFalse);
    });
  });
}
