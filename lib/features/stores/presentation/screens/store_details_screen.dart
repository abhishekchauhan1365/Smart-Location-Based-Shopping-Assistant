import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';

/// Screen 9: Displays store coordinates, geofence radius configuration, and assigned items.
class StoreDetailsScreen extends StatefulWidget {
  const StoreDetailsScreen({super.key, required this.storeId});

  final String storeId;

  @override
  State<StoreDetailsScreen> createState() => _StoreDetailsScreenState();
}

class _StoreDetailsScreenState extends State<StoreDetailsScreen> {
  double _radiusMeters = AppConstants.defaultGeofenceRadiusMeters;
  bool _geofenceActive = true;

  Future<void> _confirmDelete() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Store'),
          content: const Text(
            'Deleting saved stores and unregistering their Android geofences activates in Phases 3 and 5.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Details'),
        actions: [
          IconButton(
            tooltip: 'Delete Store',
            onPressed: _confirmDelete,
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
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 28,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Store ID: ${widget.storeId}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Store coordinates and address load from Firestore in Phase 3.',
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
                  StatusBadge(
                    label: _geofenceActive
                        ? 'Geofence Ready (${_radiusMeters.round()}m)'
                        : 'Geofence Paused',
                    icon: _geofenceActive
                        ? Icons.radar
                        : Icons.pause_circle_outline,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const PhaseNoticeBanner(
            title: 'Geofence Binding Pending Phase 3 & 5',
            description:
                'Saved store records and native Android GeofencingClient registration connect in Phases 3 and 5.',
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
                      'Trigger smart reminders near this location',
                    ),
                    value: _geofenceActive,
                    onChanged: (value) =>
                        setState(() => _geofenceActive = value),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Geofence Radius: ${_radiusMeters.round()} meters',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: _radiusMeters,
                    min: AppConstants.minGeofenceRadiusMeters,
                    max: AppConstants.maxGeofenceRadiusMeters,
                    divisions: 39,
                    label: '${_radiusMeters.round()} m',
                    onChanged: (value) => setState(() => _radiusMeters = value),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          EmptyStateView(
            icon: Icons.shopping_basket_outlined,
            title: 'No Items Assigned to This Store',
            message:
                'Associate shopping items with this store or its store category to receive arrival reminders.',
            actionLabel: 'Add Shopping Item',
            onAction: () => context.push(AppRoutes.shoppingItemForm),
          ),
        ],
      ),
    );
  }
}
