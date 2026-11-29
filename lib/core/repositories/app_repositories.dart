import '../models/domain_models.dart';

/// Contract for user authentication and account lifecycle (implemented in Phase 2).
abstract class AuthRepository {
  Stream<UserProfile?> authStateChanges();
  Future<UserProfile?> signInWithEmail(String email, String password);
  Future<UserProfile?> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  });
  Future<void> sendPasswordResetEmail(String email);
  Future<void> signOut();
  Future<void> deleteAccount();
}

/// Contract for user-scoped shopping list persistence (implemented in Phase 3).
abstract class ShoppingRepository {
  Stream<List<ShoppingItem>> watchItems(String userId);
  Future<void> upsertItem(ShoppingItem item);
  Future<void> deleteItem(String userId, String itemId);
  Future<void> togglePurchased(ShoppingItem item, {String? storeName});
}

/// Contract for user-saved store locations and geofences (implemented in Phase 3/4).
abstract class StoreRepository {
  Stream<List<SavedStore>> watchStores(String userId);
  Future<void> upsertStore(SavedStore store);
  Future<void> deleteStore(String userId, String storeId);
}

/// Contract for purchase history and recurring suggestion inputs (implemented in Phase 7).
abstract class HistoryRepository {
  Stream<List<ShoppingHistoryEntry>> watchHistory(String userId);
  Future<void> recordPurchase(ShoppingHistoryEntry entry);
}

/// Contract for location, geofencing, and notification preferences (implemented in Phase 2/5/6).
abstract class PreferencesRepository {
  Stream<UserPreferences> watchPreferences(String userId);
  Future<void> savePreferences(String userId, UserPreferences preferences);
}
