import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/services/geofence_platform_service.dart';
import 'package:smart_shopping_assistant/core/utils/context_aware_reminder_engine.dart';

void main() {
  const filteredPrefs = UserPreferences(
    driveByFilterEnabled: true,
    maxDriveBySpeedMps: 7,
  );

  NativeGeofenceEvent event({
    required String transition,
    double? speed,
    double? accuracy,
  }) => NativeGeofenceEvent(
    storeId: 'store-1',
    storeName: 'FreshMart',
    transitionType: transition,
    timestamp: DateTime(2026, 12, 2),
    speedMps: speed,
    accuracyMeters: accuracy,
  );

  group('ContextAwareReminderEngine', () {
    test('waits for dwell after a normal enter trigger', () {
      final decision = ContextAwareReminderEngine.evaluate(
        event: event(transition: 'enter', speed: 1.2),
        preferences: filteredPrefs,
      );

      expect(decision.shouldDeliver, isFalse);
      expect(decision.suppressionReason, contains('dwell confirmation'));
    });

    test('allows a slow, accurate dwell trigger', () {
      final decision = ContextAwareReminderEngine.evaluate(
        event: event(transition: 'dwell', speed: 1.2, accuracy: 18),
        preferences: filteredPrefs,
      );

      expect(decision.shouldDeliver, isTrue);
    });

    test('filters high speed and inaccurate positions', () {
      final fast = ContextAwareReminderEngine.evaluate(
        event: event(transition: 'dwell', speed: 8),
        preferences: filteredPrefs,
      );
      final inaccurate = ContextAwareReminderEngine.evaluate(
        event: event(transition: 'dwell', accuracy: 101),
        preferences: filteredPrefs,
      );

      expect(fast.suppressionReason, contains('Likely drive-by'));
      expect(inaccurate.suppressionReason, contains('accuracy'));
    });

    test('allows enter triggers when the user turns filtering off', () {
      final decision = ContextAwareReminderEngine.evaluate(
        event: event(transition: 'enter', speed: 30, accuracy: 500),
        preferences: const UserPreferences(driveByFilterEnabled: false),
      );

      expect(decision.shouldDeliver, isTrue);
    });
  });
}
