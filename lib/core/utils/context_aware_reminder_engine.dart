import '../constants/app_constants.dart';
import '../models/domain_models.dart';
import '../services/geofence_platform_service.dart';

/// The result of applying proximity context checks to a geofence trigger.
class ReminderContextDecision {
  const ReminderContextDecision._(this.suppressionReason);

  const ReminderContextDecision.deliver() : suppressionReason = null;

  final String? suppressionReason;

  bool get shouldDeliver => suppressionReason == null;

  static ReminderContextDecision suppress(String reason) =>
      ReminderContextDecision._(reason);
}

/// Stateless, testable heuristics that reduce reminders caused by drive-bys.
///
/// A native `DWELL` trigger remains the strongest signal that somebody stayed
/// near the store. When filtering is on, `ENTER` triggers are retained in the
/// audit history but do not show a reminder until Android reports `DWELL`.
abstract final class ContextAwareReminderEngine {
  static ReminderContextDecision evaluate({
    required NativeGeofenceEvent event,
    required UserPreferences preferences,
  }) {
    if (!preferences.driveByFilterEnabled) {
      return const ReminderContextDecision.deliver();
    }

    final accuracy = event.accuracyMeters;
    if (accuracy != null && accuracy > AppConstants.maxReminderAccuracyMeters) {
      return ReminderContextDecision.suppress(
        'Location accuracy (±${accuracy.round()} m) is too low for a reliable reminder',
      );
    }

    final speed = event.speedMps;
    if (speed != null && speed > preferences.maxDriveBySpeedMps) {
      return ReminderContextDecision.suppress(
        'Likely drive-by: ${speed.toStringAsFixed(1)} m/s exceeds the ${preferences.maxDriveBySpeedMps.toStringAsFixed(1)} m/s limit',
      );
    }

    if (event.transitionType == 'enter') {
      return const ReminderContextDecision._(
        'Waiting for dwell confirmation to avoid a drive-by reminder',
      );
    }

    return const ReminderContextDecision.deliver();
  }
}
