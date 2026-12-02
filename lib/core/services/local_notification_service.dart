import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../models/domain_models.dart';
import '../router/app_routes.dart';
import '../utils/reminder_deduplicator.dart';

/// Abstraction over local notifications & Android 13+ notification permissions.
abstract class LocalNotificationService {
  Future<void> initialize({void Function(String route)? onNotificationTap});
  Future<bool> areNotificationsPermitted();
  Future<bool> requestNotificationPermission();
  Future<String?> getInitialLaunchRoute();
  Future<void> showStoreReminder({
    required String storeId,
    required String storeName,
    required List<ShoppingItem> matchedItems,
    double? distanceMeters,
  });
}

/// Live Android/multi-platform implementation powered by `flutter_local_notifications`.
class DeviceLocalNotificationService implements LocalNotificationService {
  DeviceLocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'smart_shopping_reminders';
  static const String channelName = 'Store Proximity Reminders';
  static const String channelDescription =
      'Alerts when you enter a saved store geofence with pending shopping items.';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  void Function(String route)? _onTap;

  @override
  Future<void> initialize({
    void Function(String route)? onNotificationTap,
  }) async {
    _onTap = onNotificationTap;
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          final route = response.payload?.trim();
          if (route != null && route.isNotEmpty) {
            _onTap?.call(route);
          }
        },
      );

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.high,
        ),
      );
      _initialized = true;
    } on MissingPluginException {
      // Safe fallback when executed inside widget tests without Android host.
    }
  }

  @override
  Future<bool> areNotificationsPermitted() async {
    try {
      final status = await ph.Permission.notification.status;
      return status.isGranted;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> requestNotificationPermission() async {
    try {
      final status = await ph.Permission.notification.request();
      if (status.isGranted) return true;
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await androidPlugin?.requestNotificationsPermission() ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<String?> getInitialLaunchRoute() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp == true) {
        final payload = details?.notificationResponse?.payload?.trim();
        if (payload != null && payload.isNotEmpty) {
          return payload;
        }
      }
    } on MissingPluginException {
      // Ignore outside platform host.
    }
    return null;
  }

  @override
  Future<void> showStoreReminder({
    required String storeId,
    required String storeName,
    required List<ShoppingItem> matchedItems,
    double? distanceMeters,
  }) async {
    await initialize(onNotificationTap: _onTap);
    final body = ReminderDeduplicator.buildNotificationBody(
      matchedItems,
      distanceMeters: distanceMeters,
    );
    final title = 'Near $storeName • ${matchedItems.length} item(s)';
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
    );
    final details = NotificationDetails(android: androidDetails);

    try {
      await _plugin.show(
        id: ReminderDeduplicator.notificationIdForStore(storeId),
        title: title,
        body: body,
        notificationDetails: details,
        payload: AppRoutes.storeDetailsPath(storeId),
      );
    } on MissingPluginException {
      // Ignore outside platform host.
    }
  }
}
