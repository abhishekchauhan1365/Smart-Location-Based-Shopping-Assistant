import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/core/widgets/section_header.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';

/// Screen 5: Home dashboard summarizing user account, monitoring preferences, items, and stores.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = ref.watch(authStateProvider).value;
    final prefs = ref.watch(userPreferencesProvider).value;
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
                        label: monitoringEnabled ? 'Preference On' : 'Paused',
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
                    'Geofence reminders activate after GPS permissions and saved stores are configured in Phases 4 and 5.',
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
          const Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Pending Items',
                  value: '0',
                  icon: Icons.pending_actions_outlined,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  label: 'Purchased',
                  value: '0',
                  icon: Icons.task_alt_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const PhaseNoticeBanner(
            title: 'Phase 2 Firebase Auth & Preferences Active',
            description:
                'Your account and preferences sync with Cloud Firestore. Shopping list and store collections connect in Phase 3.',
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Nearby Relevant Stores',
            actionLabel: 'Explore Map',
            onAction: () => context.go(AppRoutes.map),
          ),
          const SizedBox(height: 10),
          EmptyStateView(
            icon: Icons.storefront_outlined,
            title: 'No Saved Stores Yet',
            message:
                'Save your regular supermarkets or pharmacies to trigger reminders when you arrive nearby.',
            actionLabel: 'Add or Discover Store',
            onAction: () => context.push(AppRoutes.storeDiscovery),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Recent Shopping Activity',
            actionLabel: 'History',
            onAction: () => context.go(AppRoutes.history),
          ),
          const SizedBox(height: 10),
          const EmptyStateView(
            icon: Icons.receipt_long_outlined,
            title: 'No Completed Purchases Yet',
            message:
                'Purchased items will appear here and power recurring shopping suggestions in Phase 7.',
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
