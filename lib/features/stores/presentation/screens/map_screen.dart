import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';

/// Screen 10: Interactive store map shell prepared for Google Maps Platform integration in Phase 4.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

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
            height: 240,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.map_outlined,
                      size: 48,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Google Maps View (Phase 4)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Displays live GPS coordinates, saved store markers, and visual geofence circles once your Maps SDK key is added.',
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
            title: 'GPS & Maps SDK Configuration',
            description:
                'Phase 4 adds Google Maps Platform, current GPS location detection, distance calculations, and Places store lookup.',
          ),
          const SizedBox(height: 16),
          EmptyStateView(
            icon: Icons.place_outlined,
            title: 'No Saved Store Pins',
            message:
                'Add a store manually or search nearby via Google Places to inspect its geofence radius on the map.',
            actionLabel: 'Open Store Discovery',
            onAction: () => context.push(AppRoutes.storeDiscovery),
          ),
        ],
      ),
    );
  }
}
