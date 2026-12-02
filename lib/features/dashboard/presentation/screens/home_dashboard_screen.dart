import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/utils/geo_distance.dart';
import 'package:smart_shopping_assistant/core/utils/store_matcher.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/section_header.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/history/application/history_providers.dart';
import 'package:smart_shopping_assistant/features/location/application/location_providers.dart';
import 'package:smart_shopping_assistant/features/notifications/application/notification_providers.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

/// Screen 5: Home dashboard summarizing live shopping counts, nearby stores, activity, and monitoring status.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = ref.watch(authStateProvider).value;
    final prefs = ref.watch(userPreferencesProvider).value;
    final items =
        ref.watch(shoppingItemsProvider).value ?? const <ShoppingItem>[];
    final stores = ref.watch(savedStoresProvider).value ?? const <SavedStore>[];
    final distances = ref.watch(storeDistancesProvider);
    final positionState = ref.watch(currentPositionProvider);
    final geofenceStatus = ref.watch(geofenceStatusProvider).value;
    final historyEntries =
        ref.watch(shoppingHistoryProvider).value ??
        const <ShoppingHistoryEntry>[];
    final suggestions = ref.watch(recurringSuggestionsProvider);

    final pendingItems = items.where((item) => !item.isPurchased).toList();
    final purchasedItems = items.where((item) => item.isPurchased).toList()
      ..sort((a, b) {
        final aTime = a.purchasedAt ?? a.createdAt;
        final bTime = b.purchasedAt ?? b.createdAt;
        return bTime.compareTo(aTime);
      });

    final sortedStores = List<SavedStore>.from(stores);
    if (distances.isNotEmpty) {
      sortedStores.sort((a, b) {
        final da = distances[a.id] ?? double.infinity;
        final db = distances[b.id] ?? double.infinity;
        return da.compareTo(db);
      });
    }

    final monitoringEnabled = prefs?.monitoringEnabled ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Dashboard'),
            if (user != null)
              Text(
                'Signed in as ${user.displayName}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Location Settings',
            onPressed: () => context.push(AppRoutes.locationSettings),
            icon: const Icon(Icons.my_location_outlined),
          ),
          IconButton(
            tooltip: 'Notification Settings',
            onPressed: () => context.push(AppRoutes.notificationSettings),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'dashboard_quick_add_fab',
        onPressed: () => context.push(AppRoutes.shoppingItemForm),
        icon: const Icon(Icons.add),
        label: const Text('Quick Add'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Location Monitoring',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      StatusBadge(
                        label: geofenceStatus != null &&
                                geofenceStatus.registeredCount > 0
                            ? '${geofenceStatus.registeredCount} Geofence(s) Active'
                            : (monitoringEnabled ? 'Monitoring On' : 'Paused'),
                        icon: monitoringEnabled
                            ? Icons.radar_outlined
                            : Icons.location_disabled_outlined,
                        backgroundColor: monitoringEnabled
                            ? colors.primaryContainer
                            : colors.surfaceContainerHighest,
                        foregroundColor: monitoringEnabled
                            ? colors.onPrimaryContainer
                            : colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    positionState.value != null
                        ? 'Last GPS fix: ${positionState.value!.latitude.toStringAsFixed(4)}, '
                              '${positionState.value!.longitude.toStringAsFixed(4)}. '
                              '${monitoringEnabled ? 'Play Services geofencing synced with active stores.' : 'Enable background monitoring in Location Controls for arrival reminders.'}'
                        : (monitoringEnabled
                              ? 'Native geofencing synced (${geofenceStatus?.registeredCount ?? 0} store(s)). Tap Detect GPS for live distances.'
                              : 'Tap Detect GPS to compute live distances or enable background monitoring for arrival alerts.'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: positionState.isLoading
                            ? null
                            : () => ref
                                  .read(currentPositionProvider.notifier)
                                  .detectCurrentPosition(),
                        icon: const Icon(Icons.gps_fixed_outlined, size: 18),
                        label: const Text('Detect GPS'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            context.push(AppRoutes.locationSettings),
                        icon: const Icon(Icons.tune, size: 18),
                        label: const Text('Location Controls'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.push(AppRoutes.storeDiscovery),
                        icon: const Icon(Icons.add_business_outlined, size: 18),
                        label: const Text('Add Store'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Pending Items',
                  value: '${pendingItems.length}',
                  icon: Icons.pending_actions_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  label: 'Purchased',
                  value: '${historyEntries.isNotEmpty ? historyEntries.length : purchasedItems.length}',
                  icon: Icons.task_alt_outlined,
                ),
              ),
            ],
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.auto_awesome_outlined,
                  color: colors.primary,
                ),
                title: Text(
                  '${suggestions.length} Recurring Item(s) Due',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Suggested restock: ${suggestions.take(3).map((s) => s.itemName).join(', ')}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(AppRoutes.history),
              ),
            ),
          ],
          const SizedBox(height: 20),
          SectionHeader(
            title: distances.isEmpty
                ? 'Saved Relevant Stores'
                : 'Nearby Relevant Stores',
            actionLabel: 'Explore Map',
            onAction: () => context.go(AppRoutes.map),
          ),
          const SizedBox(height: 10),
          if (sortedStores.isEmpty)
            EmptyStateView(
              icon: Icons.storefront_outlined,
              title: 'No Saved Stores Yet',
              message:
                  'Save your regular supermarkets or pharmacies to trigger reminders when you arrive nearby.',
              actionLabel: 'Add or Discover Store',
              onAction: () => context.push(AppRoutes.storeDiscovery),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < sortedStores.take(3).length; i++) ...[
                    Builder(
                      builder: (context) {
                        final store = sortedStores[i];
                        final matchCount = StoreMatcher.pendingItemsForStore(
                          items,
                          store,
                        ).length;
                        final dist = distances[store.id];
                        return ListTile(
                          leading: Icon(
                            store.category.icon,
                            color: colors.primary,
                          ),
                          title: Text(
                            store.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            dist != null
                                ? '${GeoDistance.formatMeters(dist)} away • ${store.radiusMeters.round()}m radius'
                                : '${store.category.label} • ${store.radiusMeters.round()}m radius',
                          ),
                          trailing: StatusBadge(
                            label: '$matchCount items',
                            icon: Icons.shopping_basket_outlined,
                          ),
                          onTap: () => context.push(
                            AppRoutes.storeDetailsPath(store.id),
                          ),
                        );
                      },
                    ),
                    if (i < sortedStores.take(3).length - 1)
                      const Divider(height: 1),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Recent Shopping Activity',
            actionLabel: 'History',
            onAction: () => context.go(AppRoutes.history),
          ),
          const SizedBox(height: 10),
          if (historyEntries.isEmpty && purchasedItems.isEmpty)
            const EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title: 'No Completed Purchases Yet',
              message:
                  'Mark items as purchased in your shopping list to see recent activity here.',
            )
          else if (historyEntries.isNotEmpty)
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < historyEntries.take(4).length; i++) ...[
                    Builder(
                      builder: (context) {
                        final entry = historyEntries[i];
                        return ListTile(
                          leading: Icon(
                            Icons.check_circle_outline,
                            color: colors.primary,
                          ),
                          title: Text(entry.itemName),
                          subtitle: Text(
                            '${entry.quantity} ${entry.unit} • ${entry.category.label}'
                            '${entry.storeName != null ? ' • ${entry.storeName}' : ''}',
                          ),
                          trailing: Text(
                            DateFormat.MMMd().format(entry.purchasedAt),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                    if (i < historyEntries.take(4).length - 1)
                      const Divider(height: 1),
                  ],
                ],
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < purchasedItems.take(4).length; i++) ...[
                    Builder(
                      builder: (context) {
                        final entry = purchasedItems[i];
                        final when = entry.purchasedAt ?? entry.createdAt;
                        return ListTile(
                          leading: Icon(
                            Icons.check_circle_outline,
                            color: colors.primary,
                          ),
                          title: Text(entry.name),
                          subtitle: Text(
                            '${entry.quantity} ${entry.unit} • ${entry.category.label}',
                          ),
                          trailing: Text(
                            DateFormat.MMMd().format(when),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                    if (i < purchasedItems.take(4).length - 1)
                      const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
