import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/utils/geo_distance.dart';
import 'package:smart_shopping_assistant/core/utils/store_matcher.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/section_header.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/location/application/location_providers.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

/// Screen 9: Live store coordinates, distance check, radius configuration, and matched items.
class StoreDetailsScreen extends ConsumerStatefulWidget {
  const StoreDetailsScreen({super.key, required this.storeId});

  final String storeId;

  @override
  ConsumerState<StoreDetailsScreen> createState() => _StoreDetailsScreenState();
}

class _StoreDetailsScreenState extends ConsumerState<StoreDetailsScreen> {
  double? _pendingSliderRadius;

  Future<void> _confirmDelete(SavedStore store) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Store'),
          content: Text(
            'Remove "${store.name}" from your saved stores? '
            'Items explicitly assigned to it will revert to category matching.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await ref.read(storeControllerProvider.notifier).deleteStore(store);
      if (mounted) {
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final storesAsync = ref.watch(savedStoresProvider);
    final items =
        ref.watch(shoppingItemsProvider).value ?? const <ShoppingItem>[];
    final distances = ref.watch(storeDistancesProvider);
    final positionLoading = ref.watch(currentPositionProvider).isLoading;

    if (storesAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Store Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final stores = storesAsync.value ?? const <SavedStore>[];
    final store = findStoreById(stores, widget.storeId);

    if (store == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Store Details')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: EmptyStateView(
            icon: Icons.store_mall_directory_outlined,
            title: 'Store Not Found',
            message: 'This store may have been deleted.',
            actionLabel: 'Back',
            onAction: () => context.pop(),
          ),
        ),
      );
    }

    final displayRadius = (_pendingSliderRadius ?? store.radiusMeters).clamp(
      AppConstants.minGeofenceRadiusMeters,
      AppConstants.maxGeofenceRadiusMeters,
    );
    final matchingItems = StoreMatcher.pendingItemsForStore(
      items,
      store,
      requireActive: false,
    );
    final distanceMeters = distances[store.id];
    final withinRadius =
        distanceMeters != null && distanceMeters <= displayRadius;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Details'),
        actions: [
          IconButton(
            tooltip: 'Check Distance',
            onPressed: positionLoading
                ? null
                : () => ref
                      .read(currentPositionProvider.notifier)
                      .detectCurrentPosition(),
            icon: const Icon(Icons.my_location_outlined),
          ),
          IconButton(
            tooltip: 'Edit Store',
            onPressed: () => context.push(AppRoutes.storeEditPath(store.id)),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete Store',
            onPressed: () => _confirmDelete(store),
            icon: Icon(Icons.delete_outline, color: colors.error),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        store.category.icon,
                        size: 30,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              store.name,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              store.address,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Coords: ${store.latitude.toStringAsFixed(5)}, '
                              '${store.longitude.toStringAsFixed(5)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        label: store.category.label,
                        icon: store.category.icon,
                      ),
                      StatusBadge(
                        label: store.isActive
                            ? 'Geofence Ready (${displayRadius.round()}m)'
                            : 'Geofence Paused',
                        icon: store.isActive
                            ? Icons.radar
                            : Icons.pause_circle_outline,
                      ),
                      if (distanceMeters != null)
                        StatusBadge(
                          label: withinRadius
                              ? '${GeoDistance.formatMeters(distanceMeters)} (Inside zone)'
                              : '${GeoDistance.formatMeters(distanceMeters)} away',
                          icon: Icons.near_me_outlined,
                          backgroundColor: withinRadius
                              ? colors.primaryContainer
                              : null,
                          foregroundColor: withinRadius
                              ? colors.onPrimaryContainer
                              : null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Monitor This Store'),
                    subtitle: const Text(
                      'Trigger smart reminders near this location (Phases 5–6)',
                    ),
                    value: store.isActive,
                    onChanged: (value) {
                      ref
                          .read(storeControllerProvider.notifier)
                          .toggleActive(store, value);
                    },
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Geofence Radius: ${displayRadius.round()} meters',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: displayRadius,
                    min: AppConstants.minGeofenceRadiusMeters,
                    max: AppConstants.maxGeofenceRadiusMeters,
                    divisions: 39,
                    label: '${displayRadius.round()} m',
                    onChanged: (value) =>
                        setState(() => _pendingSliderRadius = value),
                    onChangeEnd: (value) async {
                      setState(() => _pendingSliderRadius = null);
                      await ref
                          .read(storeControllerProvider.notifier)
                          .updateRadius(store, value);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Pending Items Here (${matchingItems.length})',
            actionLabel: 'Add Item',
            onAction: () => context.push(
              AppRoutes.shoppingItemFormPath(storeId: store.id),
            ),
          ),
          const SizedBox(height: 10),
          if (matchingItems.isEmpty)
            EmptyStateView(
              icon: Icons.shopping_basket_outlined,
              title: 'No Pending Items Matched',
              message:
                  'Add an item linked to "${store.name}" or "${store.category.label}".',
              actionLabel: 'Add Item for This Store',
              onAction: () => context.push(
                AppRoutes.shoppingItemFormPath(storeId: store.id),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < matchingItems.length; i++) ...[
                    CheckboxListTile(
                      value: matchingItems[i].isPurchased,
                      title: Text(matchingItems[i].name),
                      subtitle: Text(
                        '${matchingItems[i].quantity} ${matchingItems[i].unit} • '
                        '${matchingItems[i].category.label}',
                      ),
                      onChanged: (_) {
                        ref
                            .read(shoppingListControllerProvider.notifier)
                            .togglePurchased(
                              matchingItems[i],
                              isPurchased: true,
                              storeName: store.name,
                            );
                      },
                    ),
                    if (i < matchingItems.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
