import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';

void main() {
  group('ShoppingItem, SavedStore & ShoppingHistoryEntry serialization', () {
    test('round-trips ShoppingItem through Firestore map', () {
      final created = DateTime(2026, 12, 1, 10, 30);
      final item = ShoppingItem(
        id: 'item-1',
        userId: 'user-1',
        name: '  Organic Milk  ',
        category: ShoppingCategory.dairy,
        quantity: 2,
        unit: 'L',
        notes: 'Full cream',
        storeId: 'store-1',
        storeCategory: StoreCategory.supermarket,
        createdAt: created,
      );

      final map = item.toFirestoreMap();
      expect(map['name'], 'Organic Milk');
      expect(map['normalizedName'], 'organic milk');
      expect(map['category'], 'dairy');
      expect(map['storeCategory'], 'supermarket');

      final restored = ShoppingItem.fromMap(map, docId: 'item-1');
      expect(restored.id, 'item-1');
      expect(restored.userId, 'user-1');
      expect(restored.name, 'Organic Milk');
      expect(restored.category, ShoppingCategory.dairy);
      expect(restored.quantity, 2);
      expect(restored.unit, 'L');
      expect(restored.notes, 'Full cream');
      expect(restored.storeId, 'store-1');
      expect(restored.storeCategory, StoreCategory.supermarket);
      expect(restored.isPurchased, isFalse);
    });

    test('round-trips SavedStore and ShoppingHistoryEntry safely', () {
      final store = SavedStore(
        id: 'store-1',
        userId: 'user-1',
        name: 'City Pharmacy',
        address: '12 Park Ave',
        category: StoreCategory.pharmacy,
        latitude: 28.6139,
        longitude: 77.2090,
        radiusMeters: 350,
        createdAt: DateTime(2026, 12, 1),
      );

      final storeMap = store.toFirestoreMap();
      final restoredStore = SavedStore.fromMap(storeMap, docId: 'store-1');
      expect(restoredStore.name, 'City Pharmacy');
      expect(restoredStore.category, StoreCategory.pharmacy);
      expect(restoredStore.radiusMeters, 350);
      expect(restoredStore.latitude, 28.6139);
      expect(restoredStore.longitude, 77.2090);

      final history = ShoppingHistoryEntry(
        id: 'hist-1',
        userId: 'user-1',
        itemId: 'item-1',
        itemName: 'Paracetamol',
        category: ShoppingCategory.medicines,
        quantity: 1,
        unit: 'strip',
        storeId: 'store-1',
        storeName: 'City Pharmacy',
        purchasedAt: DateTime(2026, 12, 1, 12, 0),
      );

      final histRestored = ShoppingHistoryEntry.fromMap(
        history.toFirestoreMap(),
        docId: 'hist-1',
      );
      expect(histRestored.itemName, 'Paracetamol');
      expect(histRestored.storeName, 'City Pharmacy');
      expect(histRestored.category, ShoppingCategory.medicines);
    });

    test('falls back cleanly for unknown categories', () {
      expect(ShoppingCategory.fromStorage('unknown'), ShoppingCategory.other);
      expect(StoreCategory.fromStorage(null), StoreCategory.other);
    });
  });
}
