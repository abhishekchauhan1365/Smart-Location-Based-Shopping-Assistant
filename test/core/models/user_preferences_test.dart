import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';

void main() {
  group('UserPreferences serialization', () {
    test('provides sensible defaults and round-trips through map', () {
      const defaults = UserPreferences();
      expect(
        defaults.defaultRadiusMeters,
        AppConstants.defaultGeofenceRadiusMeters,
      );
      expect(defaults.cooldownMinutes, AppConstants.defaultCooldownMinutes);
      expect(defaults.monitoringEnabled, isFalse);

      final updated = defaults.copyWith(
        defaultRadiusMeters: 400,
        cooldownMinutes: 120,
        monitoringEnabled: true,
        driveByFilterEnabled: false,
        maxDriveBySpeedMps: 10.5,
        dwellSeconds: 90,
      );

      final map = updated.toFirestoreMap('uid-123');
      expect(map['userId'], 'uid-123');

      final restored = UserPreferences.fromMap(map);
      expect(restored.defaultRadiusMeters, 400);
      expect(restored.cooldownMinutes, 120);
      expect(restored.monitoringEnabled, isTrue);
      expect(restored.driveByFilterEnabled, isFalse);
      expect(restored.maxDriveBySpeedMps, 10.5);
      expect(restored.dwellSeconds, 90);
    });

    test('handles partial or missing Firestore fields gracefully', () {
      final restored = UserPreferences.fromMap(<String, dynamic>{
        'defaultRadiusMeters': 500,
      });
      expect(restored.defaultRadiusMeters, 500);
      expect(restored.cooldownMinutes, AppConstants.defaultCooldownMinutes);
      expect(restored.notificationsEnabled, isTrue);
    });
  });
}
