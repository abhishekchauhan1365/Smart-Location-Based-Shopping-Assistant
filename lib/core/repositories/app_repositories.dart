import '../models/domain_models.dart';

/// User-friendly authentication exception mapped from Firebase Auth failures.
class AuthException implements Exception {
  const AuthException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Contract for user authentication and account lifecycle.
abstract class AuthRepository {
  Stream<UserProfile?> authStateChanges();
  UserProfile? get currentUser;

  Future<UserProfile> signInWithEmail(String email, String password);
  Future<UserProfile> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  });
  Future<void> sendPasswordResetEmail(String email);
  Future<void> updateDisplayName(String displayName);
  Future<void> signOut();
  Future<void> deleteAccount({required String password});
}

/// Contract for user-scoped shopping list persistence.
abstract class ShoppingRepository {
  Stream<List<ShoppingItem>> watchItems(String userId);
  Future<void> upsertItem(ShoppingItem item);
  Future<void> deleteItem(String userId, String itemId);
  Future<void> togglePurchased(
    ShoppingItem item, {
    required bool isPurchased,
    String? storeName,
  });
}

/// Contract for user-saved store locations and geofences.
abstract class StoreRepository {
  Stream<List<SavedStore>> watchStores(String userId);
  Future<void> upsertStore(SavedStore store);
  Future<void> deleteStore(String userId, String storeId);
}

/// Contract for purchase history and recurring suggestion inputs.
abstract class HistoryRepository {
  Stream<List<ShoppingHistoryEntry>> watchHistory(String userId);
  Future<void> recordPurchase(ShoppingHistoryEntry entry);
  Future<void> deleteHistoryEntry(String userId, String historyId);
  Future<void> clearHistory(String userId);
}

/// Contract for location, geofencing, and notification preferences.
abstract class PreferencesRepository {
  Stream<UserPreferences> watchPreferences(String userId);
  Future<void> savePreferences(String userId, UserPreferences preferences);
}

/// Contract for persisted proximity notification delivery & suppression logs.
abstract class NotificationRepository {
  Stream<List<NotificationLogEntry>> watchNotificationHistory(
    String userId, {
    int limit = 30,
  });
  Future<DateTime?> getLatestDeliveredAtForStore(String userId, String storeId);
  Future<void> recordNotification(NotificationLogEntry entry);
  Future<void> clearHistory(String userId);
}
