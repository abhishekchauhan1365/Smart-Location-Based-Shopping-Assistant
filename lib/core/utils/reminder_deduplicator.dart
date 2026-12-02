import '../models/domain_models.dart';
import 'geo_distance.dart';

/// Pure-Dart helpers for reminder cooldown deduplication and notification formatting.
abstract final class ReminderDeduplicator {
  /// Returns true when [now] is still inside [cooldownMinutes] after [lastDeliveredAt].
  static bool isWithinCooldown({
    required DateTime? lastDeliveredAt,
    required DateTime now,
    required int cooldownMinutes,
  }) {
    if (lastDeliveredAt == null || cooldownMinutes <= 0) return false;
    final elapsed = now.difference(lastDeliveredAt);
    if (elapsed.isNegative) return true;
    return elapsed < Duration(minutes: cooldownMinutes);
  }

  /// Generates a deterministic non-negative Android notification ID per store so
  /// repeated alerts update cleanly without spamming multiple tray cards.
  static int notificationIdForStore(String storeId) {
    var hash = 0;
    for (final codeUnit in storeId.codeUnits) {
      hash = ((hash * 31) + codeUnit) & 0x7fffffff;
    }
    return hash == 0 ? 1001 : hash;
  }

  /// Formats a concise multi-item summary (e.g. "Milk, Eggs, +2 more") shared
  /// by native background snapshots and Flutter foreground notifications.
  static String summarizeItems(List<ShoppingItem> items, {int maxListed = 3}) {
    if (items.isEmpty) return '';
    final listed = items.take(maxListed).map((item) => item.name).join(', ');
    final extra = items.length - maxListed;
    if (extra > 0) {
      return '$listed, +$extra more';
    }
    return listed;
  }

  /// Builds the full local notification body text for a matched store.
  static String buildNotificationBody(
    List<ShoppingItem> items, {
    double? distanceMeters,
  }) {
    final summary = summarizeItems(items);
    if (summary.isEmpty) return 'Tap to view your store checklist.';
    if (distanceMeters == null) {
      return 'Needed here: $summary';
    }
    final distText = GeoDistance.formatMeters(distanceMeters);
    return '$distText away • Needed here: $summary';
  }
}
