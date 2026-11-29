import '../constants/app_constants.dart';

/// Immutable domain model representing an authenticated user's profile.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.createdAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final DateTime? createdAt;
}

/// Immutable domain model representing a shopping list item.
class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.userId,
    required this.name,
    required this.category,
    this.quantity = 1,
    this.unit = 'pcs',
    this.notes,
    this.isPurchased = false,
    this.storeId,
    this.storeCategory,
    required this.createdAt,
    this.purchasedAt,
  });

  final String id;
  final String userId;
  final String name;
  final ShoppingCategory category;
  final int quantity;
  final String unit;
  final String? notes;
  final bool isPurchased;
  final String? storeId;
  final StoreCategory? storeCategory;
  final DateTime createdAt;
  final DateTime? purchasedAt;
}

/// Immutable domain model representing a user-saved store and its geofence.
class SavedStore {
  const SavedStore({
    required this.id,
    required this.userId,
    required this.name,
    required this.address,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.radiusMeters = AppConstants.defaultGeofenceRadiusMeters,
    this.placeId,
    this.isActive = true,
  });

  final String id;
  final String userId;
  final String name;
  final String address;
  final StoreCategory category;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final String? placeId;
  final bool isActive;
}

/// Immutable domain model representing a completed purchase log entry.
class ShoppingHistoryEntry {
  const ShoppingHistoryEntry({
    required this.id,
    required this.userId,
    required this.itemName,
    required this.category,
    required this.quantity,
    required this.unit,
    this.storeId,
    this.storeName,
    required this.purchasedAt,
  });

  final String id;
  final String userId;
  final String itemName;
  final ShoppingCategory category;
  final int quantity;
  final String unit;
  final String? storeId;
  final String? storeName;
  final DateTime purchasedAt;
}

/// User-configurable location, geofencing, drive-by, and notification preferences.
class UserPreferences {
  const UserPreferences({
    this.defaultRadiusMeters = AppConstants.defaultGeofenceRadiusMeters,
    this.cooldownMinutes = AppConstants.defaultCooldownMinutes,
    this.monitoringEnabled = false,
    this.notificationsEnabled = true,
    this.driveByFilterEnabled = true,
    this.maxDriveBySpeedMps = AppConstants.defaultMaxDriveBySpeedMps,
    this.dwellSeconds = AppConstants.defaultDwellSeconds,
    this.recurringSuggestionsEnabled = true,
  });

  final double defaultRadiusMeters;
  final int cooldownMinutes;
  final bool monitoringEnabled;
  final bool notificationsEnabled;
  final bool driveByFilterEnabled;
  final double maxDriveBySpeedMps;
  final int dwellSeconds;
  final bool recurringSuggestionsEnabled;
}
