import '../constants/app_constants.dart';
import '../models/domain_models.dart';

/// Transparent rule-based restock recommendation derived from repeat purchase intervals.
class RecurringSuggestion {
  const RecurringSuggestion({
    required this.normalizedKey,
    required this.itemName,
    required this.category,
    required this.quantity,
    required this.unit,
    this.storeId,
    this.storeName,
    required this.purchaseCount,
    required this.averageIntervalDays,
    required this.daysSinceLastPurchase,
    required this.dueRatio,
    required this.lastPurchasedAt,
    required this.confidenceLabel,
    required this.explanation,
  });

  final String normalizedKey;
  final String itemName;
  final ShoppingCategory category;
  final int quantity;
  final String unit;
  final String? storeId;
  final String? storeName;
  final int purchaseCount;
  final double averageIntervalDays;
  final double daysSinceLastPurchase;
  final double dueRatio;
  final DateTime lastPurchasedAt;
  final String confidenceLabel;
  final String explanation;

  bool get isOverdue => dueRatio >= 1.0;

  /// Converts this recommendation into an active unpurchased [ShoppingItem].
  ShoppingItem toShoppingItem(String userId, {DateTime? createdAt}) {
    return ShoppingItem(
      id: '',
      userId: userId,
      name: itemName,
      category: category,
      quantity: quantity,
      unit: unit,
      isPurchased: false,
      storeId: storeId,
      createdAt: createdAt ?? DateTime.now(),
    );
  }
}

/// Deterministic rule-based engine detecting repeat purchase cycles from [ShoppingHistoryEntry] logs.
abstract final class RecurringSuggestionEngine {
  /// Default minimum purchase count required before suggesting an item.
  static const int minPurchasesRequired = 2;

  /// Default minimum average cadence in days to avoid accidental double-tap noise.
  static const double minAverageIntervalDays = 1.0;

  /// Ratio of elapsed time to average interval (`>= 0.85` means approaching or past due).
  static const double defaultDueThresholdRatio = 0.85;

  static List<RecurringSuggestion> generate({
    required List<ShoppingHistoryEntry> history,
    required List<ShoppingItem> activeListItems,
    bool enabled = true,
    DateTime? now,
    double dueThresholdRatio = defaultDueThresholdRatio,
    int maxSuggestions = 10,
  }) {
    if (!enabled || history.isEmpty) {
      return const <RecurringSuggestion>[];
    }

    final referenceNow = now ?? DateTime.now();
    final activeNormalizedNames = activeListItems
        .where((item) => !item.isPurchased)
        .map((item) => item.normalizedName)
        .where((name) => name.isNotEmpty)
        .toSet();

    final grouped = <String, List<ShoppingHistoryEntry>>{};
    for (final entry in history) {
      final key = entry.normalizedName;
      if (key.isEmpty || activeNormalizedNames.contains(key)) continue;
      grouped.putIfAbsent(key, () => <ShoppingHistoryEntry>[]).add(entry);
    }

    final suggestions = <RecurringSuggestion>[];
    for (final mapEntry in grouped.entries) {
      final entries = List<ShoppingHistoryEntry>.from(mapEntry.value)
        ..sort((a, b) => a.purchasedAt.compareTo(b.purchasedAt));
      if (entries.length < minPurchasesRequired) continue;

      final spanHours = entries.last.purchasedAt
          .difference(entries.first.purchasedAt)
          .inHours;
      if (spanHours < 24) continue;

      final intervalsDays = <double>[];
      for (var i = 1; i < entries.length; i++) {
        final hours = entries[i].purchasedAt
            .difference(entries[i - 1].purchasedAt)
            .inHours;
        final days = hours / 24.0;
        if (days >= 0.5) {
          intervalsDays.add(days);
        }
      }
      if (intervalsDays.isEmpty) continue;

      final avgDays =
          intervalsDays.reduce((a, b) => a + b) / intervalsDays.length;
      if (avgDays < minAverageIntervalDays) continue;

      final latest = entries.last;
      final elapsedHours = referenceNow
          .difference(latest.purchasedAt)
          .inHours
          .clamp(0, 1000000);
      final elapsedDays = elapsedHours / 24.0;
      final dueRatio = elapsedDays / avgDays;
      if (dueRatio < dueThresholdRatio) continue;

      final avgRounded = avgDays.round().clamp(1, 3650);
      final elapsedRounded = elapsedDays.round();
      final overdueDays = (elapsedDays - avgDays).round();
      final statusSummary = overdueDays >= 1
          ? 'overdue by $overdueDays day${overdueDays == 1 ? '' : 's'}'
          : 'due around now';
      final confidenceLabel = entries.length >= 3 ? 'High Confidence' : 'Pattern';

      suggestions.add(
        RecurringSuggestion(
          normalizedKey: mapEntry.key,
          itemName: latest.itemName,
          category: latest.category,
          quantity: latest.quantity,
          unit: latest.unit,
          storeId: latest.storeId,
          storeName: latest.storeName,
          purchaseCount: entries.length,
          averageIntervalDays: avgDays,
          daysSinceLastPurchase: elapsedDays,
          dueRatio: dueRatio,
          lastPurchasedAt: latest.purchasedAt,
          confidenceLabel: confidenceLabel,
          explanation:
              'Bought ${entries.length} times (avg every $avgRounded day${avgRounded == 1 ? '' : 's'}) • '
              'Last bought $elapsedRounded day${elapsedRounded == 1 ? '' : 's'} ago ($statusSummary)',
        ),
      );
    }

    suggestions.sort((a, b) {
      final ratioCmp = b.dueRatio.compareTo(a.dueRatio);
      if (ratioCmp != 0) return ratioCmp;
      return b.purchaseCount.compareTo(a.purchaseCount);
    });

    return suggestions.take(maxSuggestions).toList();
  }
}
