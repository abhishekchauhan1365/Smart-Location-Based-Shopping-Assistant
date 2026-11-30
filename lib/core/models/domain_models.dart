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

  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    DateTime? createdAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      createdAt: createdAt ?? this.createdAt,
    );
  }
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

  UserPreferences copyWith({
    double? defaultRadiusMeters,
    int? cooldownMinutes,
    bool? monitoringEnabled,
    bool? notificationsEnabled,
    bool? driveByFilterEnabled,
    double? maxDriveBySpeedMps,
    int? dwellSeconds,
    bool? recurringSuggestionsEnabled,
  }) {
    return UserPreferences(
      defaultRadiusMeters: defaultRadiusMeters ?? this.defaultRadiusMeters,
      cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
      monitoringEnabled: monitoringEnabled ?? this.monitoringEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      driveByFilterEnabled: driveByFilterEnabled ?? this.driveByFilterEnabled,
      maxDriveBySpeedMps: maxDriveBySpeedMps ?? this.maxDriveBySpeedMps,
      dwellSeconds: dwellSeconds ?? this.dwellSeconds,
      recurringSuggestionsEnabled:
          recurringSuggestionsEnabled ?? this.recurringSuggestionsEnabled,
    );
  }

  Map<String, dynamic> toFirestoreMap(String userId) {
    return <String, dynamic>{
      'userId': userId,
      'defaultRadiusMeters': defaultRadiusMeters,
      'cooldownMinutes': cooldownMinutes,
      'monitoringEnabled': monitoringEnabled,
      'notificationsEnabled': notificationsEnabled,
      'driveByFilterEnabled': driveByFilterEnabled,
      'maxDriveBySpeedMps': maxDriveBySpeedMps,
      'dwellSeconds': dwellSeconds,
      'recurringSuggestionsEnabled': recurringSuggestionsEnabled,
    };
  }

  factory UserPreferences.fromMap(Map<String, dynamic> data) {
    return UserPreferences(
      defaultRadiusMeters:
          (data['defaultRadiusMeters'] as num?)?.toDouble() ??
          AppConstants.defaultGeofenceRadiusMeters,
      cooldownMinutes:
          (data['cooldownMinutes'] as num?)?.toInt() ??
          AppConstants.defaultCooldownMinutes,
      monitoringEnabled: data['monitoringEnabled'] as bool? ?? false,
      notificationsEnabled: data['notificationsEnabled'] as bool? ?? true,
      driveByFilterEnabled: data['driveByFilterEnabled'] as bool? ?? true,
      maxDriveBySpeedMps:
          (data['maxDriveBySpeedMps'] as num?)?.toDouble() ??
          AppConstants.defaultMaxDriveBySpeedMps,
      dwellSeconds:
          (data['dwellSeconds'] as num?)?.toInt() ??
          AppConstants.defaultDwellSeconds,
      recurringSuggestionsEnabled:
          data['recurringSuggestionsEnabled'] as bool? ?? true,
    );
  }
}
