import '../models/domain_models.dart';

/// Pure-Dart utility matching pending shopping items to relevant saved stores.
abstract final class StoreMatcher {
  /// Returns true when [item] is unpurchased and applies to [store].
  ///
  /// Matching priority:
  /// 1. Explicit [ShoppingItem.storeId] must equal [store.id].
  /// 2. Otherwise, [ShoppingItem.storeCategory] must match [store.category].
  /// 3. If neither is specified, the item applies to any saved store.
  static bool matchesStore(
    ShoppingItem item,
    SavedStore store, {
    bool requireActive = true,
  }) {
    if (item.isPurchased) return false;
    if (requireActive && !store.isActive) return false;
    final itemStoreId = item.storeId;
    if (itemStoreId != null && itemStoreId.isNotEmpty) {
      return itemStoreId == store.id;
    }
    if (item.storeCategory != null) {
      return item.storeCategory == store.category;
    }
    return true;
  }

  /// Returns all pending items from [items] relevant to [store].
  static List<ShoppingItem> pendingItemsForStore(
    List<ShoppingItem> items,
    SavedStore store, {
    bool requireActive = true,
  }) {
    return items
        .where(
          (item) => matchesStore(item, store, requireActive: requireActive),
        )
        .toList();
  }
}
