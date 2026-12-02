import 'dart:async';

import 'package:flutter/services.dart';

import '../models/domain_models.dart';

/// Store + matched item summary payload synced to native Android Play Services geofences.
class GeofenceSyncStore {
  const GeofenceSyncStore({
    required this.store,
    required this.pendingCount,
    required this.pendingSummary,
  });

  final SavedStore store;
  final int pendingCount;
  final String pendingSummary;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': store.id,
      'name': store.name,
      'address': store.address,
      'category': store.category.name,
      'latitude': store.latitude,
      'longitude': store.longitude,
      'radiusMeters': store.radiusMeters,
      'pendingCount': pendingCount,
      'pendingSummary': pendingSummary,
    };
  }
}

/// Snapshot of native Android Play Services geofencing registration state.
class GeofenceRuntimeStatus {
  const GeofenceRuntimeStatus({
    required this.supported,
    required this.registeredCount,
    required this.isMonitoringEnabled,
    required this.hasForegroundPermission,
    required this.hasBackgroundPermission,
    this.lastError,
    this.lastRegisteredAt,
    this.pendingTriggerCount = 0,
  });

  const GeofenceRuntimeStatus.unsupported()
    : supported = false,
      registeredCount = 0,
      isMonitoringEnabled = false,
      hasForegroundPermission = false,
      hasBackgroundPermission = false,
      lastError = null,
      lastRegisteredAt = null,
      pendingTriggerCount = 0;

  final bool supported;
  final int registeredCount;
  final bool isMonitoringEnabled;
  final bool hasForegroundPermission;
  final bool hasBackgroundPermission;
  final String? lastError;
  final DateTime? lastRegisteredAt;
  final int pendingTriggerCount;

  factory GeofenceRuntimeStatus.fromMap(Map<dynamic, dynamic>? raw) {
    if (raw == null) return const GeofenceRuntimeStatus.unsupported();
    final lastMs = (raw['lastRegisteredAtMs'] as num?)?.toInt() ?? 0;
    return GeofenceRuntimeStatus(
      supported: raw['supported'] as bool? ?? false,
      registeredCount: (raw['registeredCount'] as num?)?.toInt() ?? 0,
      isMonitoringEnabled: raw['isMonitoringEnabled'] as bool? ?? false,
      hasForegroundPermission: raw['hasForegroundPermission'] as bool? ?? false,
      hasBackgroundPermission: raw['hasBackgroundPermission'] as bool? ?? false,
      lastError: raw['lastError'] as String?,
      lastRegisteredAt: lastMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(lastMs)
          : null,
      pendingTriggerCount: (raw['pendingTriggerCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Native geofence transition delivered by Android `GeofenceBroadcastReceiver`.
class NativeGeofenceEvent {
  const NativeGeofenceEvent({
    required this.storeId,
    required this.storeName,
    required this.transitionType,
    required this.timestamp,
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.speedMps,
    this.deliveredNatively = false,
    this.suppressionReason,
  });

  final String storeId;
  final String storeName;
  final String transitionType;
  final DateTime timestamp;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final double? speedMps;
  final bool deliveredNatively;
  final String? suppressionReason;

  factory NativeGeofenceEvent.fromMap(Map<dynamic, dynamic> raw) {
    final tsMs = (raw['timestampMs'] as num?)?.toInt();
    return NativeGeofenceEvent(
      storeId: (raw['storeId'] as String?) ?? '',
      storeName: (raw['storeName'] as String?) ?? '',
      transitionType: (raw['transitionType'] as String?) ?? 'enter',
      timestamp: tsMs != null
          ? DateTime.fromMillisecondsSinceEpoch(tsMs)
          : DateTime.now(),
      latitude: (raw['latitude'] as num?)?.toDouble(),
      longitude: (raw['longitude'] as num?)?.toDouble(),
      accuracyMeters: (raw['accuracyMeters'] as num?)?.toDouble(),
      speedMps: (raw['speedMps'] as num?)?.toDouble(),
      deliveredNatively: raw['deliveredNatively'] as bool? ?? false,
      suppressionReason: raw['suppressionReason'] as String?,
    );
  }
}

/// Platform abstraction over native Android Play Services `GeofencingClient`.
abstract class GeofencePlatformService {
  Stream<NativeGeofenceEvent> get triggerEvents;
  Stream<String> get routeTaps;

  Future<GeofenceRuntimeStatus> syncGeofences({
    required bool monitoringEnabled,
    required bool notificationsEnabled,
    required bool driveByFilterEnabled,
    required double maxDriveBySpeedMps,
    required int cooldownMinutes,
    required int dwellSeconds,
    required List<GeofenceSyncStore> stores,
  });

  Future<GeofenceRuntimeStatus> clearGeofences();
  Future<GeofenceRuntimeStatus> getStatus();
  Future<List<NativeGeofenceEvent>> drainPendingEvents();
  Future<void> recordCooldown({
    required String storeId,
    required DateTime timestamp,
  });
  Future<String?> consumeInitialRoute();
  void dispose();
}

/// MethodChannel implementation backed by Kotlin `GeofenceRegistrar` on Android.
class AndroidGeofencePlatformService implements GeofencePlatformService {
  AndroidGeofencePlatformService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName) {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static const String _channelName =
      'com.capstone.smart_shopping_assistant/geofencing';

  final MethodChannel _channel;
  final StreamController<NativeGeofenceEvent> _triggerController =
      StreamController<NativeGeofenceEvent>.broadcast();
  final StreamController<String> _routeController =
      StreamController<String>.broadcast();

  @override
  Stream<NativeGeofenceEvent> get triggerEvents => _triggerController.stream;

  @override
  Stream<String> get routeTaps => _routeController.stream;

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'onGeofenceTriggered':
        final args = call.arguments;
        if (args is Map) {
          _triggerController.add(NativeGeofenceEvent.fromMap(args));
        }
      case 'onNotificationRouteTapped':
        final route = call.arguments as String?;
        if (route != null && route.isNotEmpty) {
          _routeController.add(route);
        }
    }
    return null;
  }

  @override
  Future<GeofenceRuntimeStatus> syncGeofences({
    required bool monitoringEnabled,
    required bool notificationsEnabled,
    required bool driveByFilterEnabled,
    required double maxDriveBySpeedMps,
    required int cooldownMinutes,
    required int dwellSeconds,
    required List<GeofenceSyncStore> stores,
  }) async {
    try {
      final result = await _channel.invokeMapMethod<dynamic, dynamic>(
        'syncGeofences',
        <String, dynamic>{
          'monitoringEnabled': monitoringEnabled,
          'notificationsEnabled': notificationsEnabled,
          'driveByFilterEnabled': driveByFilterEnabled,
          'maxDriveBySpeedMps': maxDriveBySpeedMps,
          'cooldownMinutes': cooldownMinutes,
          'dwellSeconds': dwellSeconds,
          'stores': stores.map((entry) => entry.toMap()).toList(),
        },
      );
      return GeofenceRuntimeStatus.fromMap(result);
    } on MissingPluginException {
      return const GeofenceRuntimeStatus.unsupported();
    }
  }

  @override
  Future<GeofenceRuntimeStatus> clearGeofences() async {
    try {
      final result = await _channel.invokeMapMethod<dynamic, dynamic>(
        'clearGeofences',
      );
      return GeofenceRuntimeStatus.fromMap(result);
    } on MissingPluginException {
      return const GeofenceRuntimeStatus.unsupported();
    }
  }

  @override
  Future<GeofenceRuntimeStatus> getStatus() async {
    try {
      final result = await _channel.invokeMapMethod<dynamic, dynamic>(
        'getStatus',
      );
      return GeofenceRuntimeStatus.fromMap(result);
    } on MissingPluginException {
      return const GeofenceRuntimeStatus.unsupported();
    }
  }

  @override
  Future<List<NativeGeofenceEvent>> drainPendingEvents() async {
    try {
      final rawList = await _channel.invokeListMethod<dynamic>(
        'drainPendingEvents',
      );
      if (rawList == null) return const <NativeGeofenceEvent>[];
      return rawList
          .whereType<Map<dynamic, dynamic>>()
          .map(NativeGeofenceEvent.fromMap)
          .where((event) => event.storeId.isNotEmpty)
          .toList();
    } on MissingPluginException {
      return const <NativeGeofenceEvent>[];
    }
  }

  @override
  Future<void> recordCooldown({
    required String storeId,
    required DateTime timestamp,
  }) async {
    try {
      await _channel.invokeMethod<bool>('recordCooldown', <String, dynamic>{
        'storeId': storeId,
        'timestampMs': timestamp.millisecondsSinceEpoch,
      });
    } on MissingPluginException {
      // Safe no-op in widget/unit tests running outside Android host.
    }
  }

  @override
  Future<String?> consumeInitialRoute() async {
    try {
      return await _channel.invokeMethod<String>('consumeInitialRoute');
    } on MissingPluginException {
      return null;
    }
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    _triggerController.close();
    _routeController.close();
  }
}
