import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/services/location_service.dart';
import 'package:smart_shopping_assistant/core/utils/geo_distance.dart';
import 'package:smart_shopping_assistant/core/utils/store_matcher.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/core/widgets/section_header.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/location/application/location_providers.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

/// Screen 10: Interactive store map (when Maps SDK key is present), live GPS distances, and saved stores.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  GoogleMapController? _mapController;

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _detectAndCenterGps() async {
    final snapshot = await ref
        .read(currentPositionProvider.notifier)
        .detectCurrentPosition();
    if (snapshot != null && _mapController != null) {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(snapshot.latitude, snapshot.longitude),
          14.5,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final storesAsync = ref.watch(savedStoresProvider);
    final items =
        ref.watch(shoppingItemsProvider).value ?? const <ShoppingItem>[];
    final positionAsync = ref.watch(currentPositionProvider);
    final diagnostics = ref.watch(locationDiagnosticsProvider).value;
    final apiConfig = ref.watch(apiConfigProvider).value;
    final distances = ref.watch(storeDistancesProvider);

    final stores = storesAsync.value ?? const <SavedStore>[];
    final sortedStores = List<SavedStore>.from(stores);
    if (distances.isNotEmpty) {
      sortedStores.sort((a, b) {
        final da = distances[a.id] ?? double.infinity;
        final db = distances[b.id] ?? double.infinity;
        return da.compareTo(db);
      });
    }

    final pos = positionAsync.value;
    final isMapsConfigured = apiConfig?.isMapsConfigured ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Map'),
        actions: [
          IconButton(
            tooltip: 'Detect Current GPS',
            onPressed: positionAsync.isLoading ? null : _detectAndCenterGps,
            icon: const Icon(Icons.my_location),
          ),
          IconButton(
            tooltip: 'Location Settings',
            onPressed: () => context.push(AppRoutes.locationSettings),
            icon: const Icon(Icons.tune_outlined),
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
          _GpsStatusCard(
            positionAsync: positionAsync,
            diagnostics: diagnostics,
            onDetect: _detectAndCenterGps,
            onOpenSettings: () => context.push(AppRoutes.locationSettings),
          ),
          const SizedBox(height: 12),
          if (isMapsConfigured)
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 260,
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: pos != null
                        ? LatLng(pos.latitude, pos.longitude)
                        : (sortedStores.isNotEmpty
                              ? LatLng(
                                  sortedStores.first.latitude,
                                  sortedStores.first.longitude,
                                )
                              : const LatLng(28.6139, 77.2090)),
                    zoom: pos != null || sortedStores.isNotEmpty ? 14 : 11,
                  ),
                  myLocationEnabled: diagnostics?.hasForegroundAccess ?? false,
                  myLocationButtonEnabled: true,
                  onMapCreated: (controller) => _mapController = controller,
                  markers: sortedStores.map((store) {
                    final pending = StoreMatcher.pendingItemsForStore(
                      items,
                      store,
                    ).length;
                    final dist = distances[store.id];
                    final snippetParts = <String>[
                      if (dist != null) GeoDistance.formatMeters(dist),
                      '$pending pending items',
                    ];
                    return Marker(
                      markerId: MarkerId(store.id),
                      position: LatLng(store.latitude, store.longitude),
                      infoWindow: InfoWindow(
                        title: store.name,
                        snippet: snippetParts.join(' • '),
                        onTap: () =>
                            context.push(AppRoutes.storeDetailsPath(store.id)),
                      ),
                    );
                  }).toSet(),
                  circles: sortedStores
                      .where((s) => s.isActive)
                      .map(
                        (store) => Circle(
                          circleId: CircleId('fence-${store.id}'),
                          center: LatLng(store.latitude, store.longitude),
                          radius: store.radiusMeters,
                          fillColor: colors.primary.withValues(alpha: 0.14),
                          strokeColor: colors.primary,
                          strokeWidth: 2,
                        ),
                      )
                      .toSet(),
                ),
              ),
            )
          else
            const PhaseNoticeBanner(
              title: 'Google Maps Key Not Yet Configured',
              description:
                  'Live GPS detection and distance calculations below are active. '
                  'To render the interactive Google Map, add MAPS_API_KEY=your_key to android/local.properties and rebuild.',
            ),
          const SizedBox(height: 20),
          SectionHeader(
            title: distances.isEmpty
                ? 'Your Saved Stores (${sortedStores.length})'
                : 'Stores by Distance (${sortedStores.length})',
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
            data: (_) {
              if (sortedStores.isEmpty) {
                return EmptyStateView(
                  icon: Icons.place_outlined,
                  title: 'No Saved Store Pins',
                  message:
                      'Add a store manually with GPS coordinates or search Google Places to view distances and prepare geofence reminders.',
                  actionLabel: 'Open Store Discovery',
                  onAction: () => context.push(AppRoutes.storeDiscovery),
                );
              }

              return Column(
                children: sortedStores.map((store) {
                  final pendingCount = StoreMatcher.pendingItemsForStore(
                    items,
                    store,
                  ).length;
                  final dist = distances[store.id];
                  final withinRadius =
                      dist != null && dist <= store.radiusMeters;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: withinRadius
                              ? colors.primary
                              : colors.primaryContainer,
                          child: Icon(
                            store.category.icon,
                            color: withinRadius
                                ? colors.onPrimary
                                : colors.onPrimaryContainer,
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
                                if (dist != null)
                                  StatusBadge(
                                    label: withinRadius
                                        ? '${GeoDistance.formatMeters(dist)} (In radius)'
                                        : GeoDistance.formatMeters(dist),
                                    icon: Icons.near_me_outlined,
                                    backgroundColor: withinRadius
                                        ? colors.primaryContainer
                                        : null,
                                    foregroundColor: withinRadius
                                        ? colors.onPrimaryContainer
                                        : null,
                                  ),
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

class _GpsStatusCard extends StatelessWidget {
  const _GpsStatusCard({
    required this.positionAsync,
    required this.diagnostics,
    required this.onDetect,
    required this.onOpenSettings,
  });

  final AsyncValue<LocationSnapshot?> positionAsync;
  final LocationDiagnostics? diagnostics;
  final VoidCallback onDetect;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pos = positionAsync.value;
    final err = positionAsync.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  err != null
                      ? Icons.location_off_outlined
                      : Icons.gps_fixed_outlined,
                  color: err != null ? colors.error : colors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pos != null
                            ? 'GPS: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}'
                            : 'Current GPS Location',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (positionAsync.isLoading)
                        const Text('Detecting current location...')
                      else if (err != null)
                        Text(
                          err.toString(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                          ),
                        )
                      else if (pos != null)
                        Text(
                          'Accuracy: ±${pos.accuracyMeters?.round() ?? 0} m'
                          '${diagnostics?.accuracyMode == LocationAccuracyMode.approximate ? ' (Approximate)' : ''}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        )
                      else
                        Text(
                          'Tap Detect to calculate live distances to your saved stores.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: positionAsync.isLoading ? null : onDetect,
                  child: const Text('Detect'),
                ),
              ],
            ),
            if (err != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onOpenSettings,
                  child: const Text('Open Location Diagnostics'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
