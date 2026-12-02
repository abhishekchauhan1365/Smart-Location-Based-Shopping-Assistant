import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/app_constants.dart';

DateTime? _parseTimestamp(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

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
    this.updatedAt,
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
  final DateTime? updatedAt;
  final DateTime? purchasedAt;

  String get normalizedName => name.trim().toLowerCase();

  ShoppingItem copyWith({
    String? id,
    String? userId,
    String? name,
    ShoppingCategory? category,
    int? quantity,
    String? unit,
    String? notes,
    bool clearNotes = false,
    bool? isPurchased,
    String? storeId,
    bool clearStoreId = false,
    StoreCategory? storeCategory,
    bool clearStoreCategory = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? purchasedAt,
    bool clearPurchasedAt = false,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      notes: clearNotes ? null : (notes ?? this.notes),
      isPurchased: isPurchased ?? this.isPurchased,
      storeId: clearStoreId ? null : (storeId ?? this.storeId),
      storeCategory: clearStoreCategory
          ? null
          : (storeCategory ?? this.storeCategory),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      purchasedAt: clearPurchasedAt ? null : (purchasedAt ?? this.purchasedAt),
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'id': id,
      'userId': userId,
      'name': name.trim(),
      'normalizedName': normalizedName,
      'category': category.name,
      'quantity': quantity,
      'unit': unit.trim().isEmpty ? 'pcs' : unit.trim(),
      'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
      'isPurchased': isPurchased,
      'storeId': storeId?.isEmpty == true ? null : storeId,
      'storeCategory': storeCategory?.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
      'purchasedAt': purchasedAt == null
          ? null
          : Timestamp.fromDate(purchasedAt!),
    };
  }

  factory ShoppingItem.fromMap(Map<String, dynamic> data, {String? docId}) {
    final storeCategoryRaw = data['storeCategory'] as String?;
    return ShoppingItem(
      id: (data['id'] as String?) ?? docId ?? '',
      userId: (data['userId'] as String?) ?? '',
      name: (data['name'] as String?) ?? '',
      category: ShoppingCategory.fromStorage(data['category'] as String?),
      quantity: ((data['quantity'] as num?)?.toInt() ?? 1).clamp(1, 9999),
      unit: (data['unit'] as String?) ?? 'pcs',
      notes: data['notes'] as String?,
      isPurchased: data['isPurchased'] as bool? ?? false,
      storeId: data['storeId'] as String?,
      storeCategory: storeCategoryRaw == null
          ? null
          : StoreCategory.fromStorage(storeCategoryRaw),
      createdAt: _parseTimestamp(data['createdAt']) ?? DateTime.now(),
      updatedAt: _parseTimestamp(data['updatedAt']),
      purchasedAt: _parseTimestamp(data['purchasedAt']),
    );
  }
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
    this.createdAt,
    this.updatedAt,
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
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SavedStore copyWith({
    String? id,
    String? userId,
    String? name,
    String? address,
    StoreCategory? category,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    String? placeId,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavedStore(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      address: address ?? this.address,
      category: category ?? this.category,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      placeId: placeId ?? this.placeId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'id': id,
      'userId': userId,
      'name': name.trim(),
      'address': address.trim(),
      'storeCategory': category.name,
      'latitude': latitude,
      'longitude': longitude,
      'radiusMeters': radiusMeters,
      'placeId': placeId?.trim().isEmpty == true ? null : placeId?.trim(),
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt ?? DateTime.now()),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory SavedStore.fromMap(Map<String, dynamic> data, {String? docId}) {
    return SavedStore(
      id: (data['id'] as String?) ?? docId ?? '',
      userId: (data['userId'] as String?) ?? '',
      name: (data['name'] as String?) ?? '',
      address: (data['address'] as String?) ?? '',
      category: StoreCategory.fromStorage(data['storeCategory'] as String?),
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      radiusMeters:
          (data['radiusMeters'] as num?)?.toDouble() ??
          AppConstants.defaultGeofenceRadiusMeters,
      placeId: data['placeId'] as String?,
      isActive: data['isActive'] as bool? ?? true,
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }
}

/// Immutable domain model representing a completed purchase log entry.
class ShoppingHistoryEntry {
  const ShoppingHistoryEntry({
    required this.id,
    required this.userId,
    required this.itemId,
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
  final String itemId;
  final String itemName;
  final ShoppingCategory category;
  final int quantity;
  final String unit;
  final String? storeId;
  final String? storeName;
  final DateTime purchasedAt;

  String get normalizedName => itemName.trim().toLowerCase();

  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      'id': id,
      'userId': userId,
      'itemId': itemId,
      'itemName': itemName.trim(),
      'normalizedName': normalizedName,
      'category': category.name,
      'quantity': quantity,
      'unit': unit.trim().isEmpty ? 'pcs' : unit.trim(),
      'storeId': storeId,
      'storeName': storeName,
      'purchasedAt': Timestamp.fromDate(purchasedAt),
    };
  }

  factory ShoppingHistoryEntry.fromMap(
    Map<String, dynamic> data, {
    String? docId,
  }) {
    return ShoppingHistoryEntry(
      id: (data['id'] as String?) ?? docId ?? '',
      userId: (data['userId'] as String?) ?? '',
      itemId: (data['itemId'] as String?) ?? '',
      itemName: (data['itemName'] as String?) ?? '',
      category: ShoppingCategory.fromStorage(data['category'] as String?),
      quantity: ((data['quantity'] as num?)?.toInt() ?? 1).clamp(1, 9999),
      unit: (data['unit'] as String?) ?? 'pcs',
      storeId: data['storeId'] as String?,
      storeName: data['storeName'] as String?,
      purchasedAt: _parseTimestamp(data['purchasedAt']) ?? DateTime.now(),
    );
  }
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

/// Immutable audit log entry for delivered or suppressed proximity notifications.
class NotificationLogEntry {
  const NotificationLogEntry({
    required this.id,
    required this.userId,
    required this.storeId,
    required this.storeName,
    required this.matchedItemNames,
    required this.itemCount,
    required this.wasSuppressed,
    this.suppressionReason,
    this.transitionType = 'enter',
    this.distanceMeters,
    this.speedMps,
    this.accuracyMeters,
    required this.sentAt,
  });

  final String id;
  final String userId;
  final String storeId;
  final String storeName;
  final List<String> matchedItemNames;
  final int itemCount;
  final bool wasSuppressed;
  final String? suppressionReason;
  final String transitionType;
  final double? distanceMeters;
  final double? speedMps;
  final double? accuracyMeters;
  final DateTime sentAt;

  Map<String, dynamic> toFirestoreMap() {
    final safeStoreId = storeId.trim().isEmpty ? 'unknown-store' : storeId.trim();
    final safeStoreName =
        storeName.trim().isEmpty ? safeStoreId : storeName.trim();
    return <String, dynamic>{
      'id': id,
      'userId': userId,
      'storeId': safeStoreId.length > 120
          ? safeStoreId.substring(0, 120)
          : safeStoreId,
      'storeName': safeStoreName.length > 120
          ? safeStoreName.substring(0, 120)
          : safeStoreName,
      'matchedItemNames': matchedItemNames,
      'itemCount': itemCount,
      'wasSuppressed': wasSuppressed,
      'suppressionReason': suppressionReason,
      'transitionType': transitionType,
      'distanceMeters': distanceMeters,
      'speedMps': speedMps,
      'accuracyMeters': accuracyMeters,
      'sentAt': Timestamp.fromDate(sentAt),
    };
  }

  factory NotificationLogEntry.fromMap(
    Map<String, dynamic> data, {
    String? docId,
  }) {
    final rawNames = data['matchedItemNames'];
    final names = rawNames is List
        ? rawNames.whereType<String>().toList()
        : const <String>[];
    return NotificationLogEntry(
      id: (data['id'] as String?) ?? docId ?? '',
      userId: (data['userId'] as String?) ?? '',
      storeId: (data['storeId'] as String?) ?? '',
      storeName: (data['storeName'] as String?) ?? '',
      matchedItemNames: names,
      itemCount: (data['itemCount'] as num?)?.toInt() ?? names.length,
      wasSuppressed: data['wasSuppressed'] as bool? ?? false,
      suppressionReason: data['suppressionReason'] as String?,
      transitionType: (data['transitionType'] as String?) ?? 'enter',
      distanceMeters: (data['distanceMeters'] as num?)?.toDouble(),
      speedMps: (data['speedMps'] as num?)?.toDouble(),
      accuracyMeters: (data['accuracyMeters'] as num?)?.toDouble(),
      sentAt: _parseTimestamp(data['sentAt']) ?? DateTime.now(),
    );
  }
}
