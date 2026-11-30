import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/utils/store_matcher.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/core/widgets/section_header.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

/// Screen 10: Saved stores directory and interactive map container (Google Maps SDK connects in Phase 4).
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final storesAsync = ref.watch(savedStoresProvider);
    final items =
        ref.watch(shoppingItemsProvider).value ?? const <ShoppingItem>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Map'),
        actions: [
          IconButton(
            tooltip: 'Location Settings',
            onPressed: () => context.push(AppRoutes.locationSettings),
            icon: const Icon(Icons.my_location_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'map_add_store_fab',
        onPressed: () => context.push(AppRoutes.storeDiscovery),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add Store'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.map_outlined, size: 42, color: colors.primary),
                    const SizedBox(height: 10),
                    Text(
                      'Google Maps View (Phase 4)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Displays live GPS location, saved store pins, and geofence circles once your Maps SDK key is configured.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const PhaseNoticeBanner(
            title: 'Saved Stores Active; Live Map & GPS in Phase 4',
            description:
                'Manage your saved store locations and geofence radii below. Live Google Maps rendering connects in Phase 4.',
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Your Saved Stores',
            actionLabel: 'Add Store',
            onAction: () => context.push(AppRoutes.storeDiscovery),
          ),
          const SizedBox(height: 10),
          storesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => EmptyStateView(
              icon: Icons.error_outline,
              title: 'Unable to Load Stores',
              message: err.toString(),
            ),
            data: (stores) {
              if (stores.isEmpty) {
                return EmptyStateView(
                  icon: Icons.place_outlined,
                  title: 'No Saved Store Pins',
                  message:
                      'Add a store manually with coordinates and preferred radius to prepare geofence reminders.',
                  actionLabel: 'Open Store Discovery',
                  onAction: () => context.push(AppRoutes.storeDiscovery),
                );
              }

              return Column(
                children: stores.map((store) {
                  final pendingCount = StoreMatcher.pendingItemsForStore(
                    items,
                    store,
                  ).length;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: colors.primaryContainer,
                          child: Icon(
                            store.category.icon,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        title: Text(
                          store.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(store.address),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                StatusBadge(
                                  label: '${store.radiusMeters.round()}m radius',
                                  icon: Icons.radar_outlined,
                                ),
                                StatusBadge(
                                  label: '$pendingCount pending',
                                  icon: Icons.shopping_basket_outlined,
                                ),
                              ],
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            context.push(AppRoutes.storeDetailsPath(store.id)),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
