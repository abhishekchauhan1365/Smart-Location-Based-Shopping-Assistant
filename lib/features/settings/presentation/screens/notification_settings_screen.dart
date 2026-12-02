import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/utils/geo_distance.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/notifications/application/notification_providers.dart';

/// Screen 12: Configures notification permissions, duplicate cooldown, test delivery, and live alert history.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  static const List<int> _cooldownOptions = [60, 120, 240, 480];

  String _formatCooldown(int minutes) {
    final hours = minutes ~/ 60;
    return hours == 1 ? '1 hour' : '$hours hours';
  }

  Future<void> _savePrefs(
    BuildContext context,
    WidgetRef ref,
    UserPreferences updated,
  ) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    try {
      await ref.read(preferencesRepositoryProvider).savePreferences(uid, updated);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save notification settings: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _sendTestReminder(BuildContext context, WidgetRef ref) async {
    final permissionGranted = await ref
        .read(notificationPermissionProvider.notifier)
        .requestPermission();
    if (!context.mounted) return;

    if (!permissionGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notification permission is required on Android 13+ to display reminders.',
          ),
        ),
      );
      return;
    }

    try {
      final entry = await ref
          .read(geofenceCoordinatorProvider)
          .sendVerificationNotification();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Delivered reminder for ${entry.storeName} (${entry.itemCount} item(s)) and logged to history.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to send test notification: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _clearLogs(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    await ref.read(notificationRepositoryProvider).clearHistory(uid);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final prefs =
        ref.watch(userPreferencesProvider).value ?? const UserPreferences();
    final permAsync = ref.watch(notificationPermissionProvider);
    final historyAsync = ref.watch(notificationHistoryProvider);
    final selectedCooldown = _cooldownOptions.contains(prefs.cooldownMinutes)
        ? prefs.cooldownMinutes
        : 240;

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(
                permAsync.value == true
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                color: permAsync.value == true ? colors.primary : colors.error,
              ),
              title: const Text('Android Notification Permission'),
              subtitle: Text(
                permAsync.isLoading
                    ? 'Checking POST_NOTIFICATIONS permission...'
                    : (permAsync.value == true
                          ? 'Allowed • Alerts can appear in the notification shade'
                          : 'Required on Android 13+ to show background proximity reminders'),
              ),
              trailing: permAsync.value == true
                  ? StatusBadge(
                      label: 'Allowed',
                      icon: Icons.check_circle_outline,
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                    )
                  : FilledButton.tonal(
                      onPressed: () => ref
                          .read(notificationPermissionProvider.notifier)
                          .requestPermission(),
                      child: const Text('Allow'),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Store Arrival Reminders'),
                  subtitle: const Text(
                    'Notify when approaching a store with pending items',
                  ),
                  value: prefs.notificationsEnabled,
                  onChanged: (value) {
                    _savePrefs(
                      context,
                      ref,
                      prefs.copyWith(notificationsEnabled: value),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Duplicate Cooldown Window'),
                  subtitle: Text(
                    'Suppress repeat alerts for the same store within ${_formatCooldown(selectedCooldown)}',
                  ),
                  trailing: DropdownButton<int>(
                    value: selectedCooldown,
                    underline: const SizedBox.shrink(),
                    items: _cooldownOptions
                        .map(
                          (minutes) => DropdownMenuItem(
                            value: minutes,
                            child: Text(_formatCooldown(minutes)),
                          ),
                        )
                        .toList(),
                    onChanged: prefs.notificationsEnabled
                        ? (value) {
                            if (value != null) {
                              _savePrefs(
                                context,
                                ref,
                                prefs.copyWith(cooldownMinutes: value),
                              );
                            }
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _sendTestReminder(context, ref),
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Send Test Reminder Notification'),
          ),
          const SizedBox(height: 20),
          historyAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Text(
              'Failed to load alert history: $err',
              style: TextStyle(color: colors.error),
            ),
            data: (entries) {
              if (entries.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.notifications_paused_outlined,
                  title: 'No Notification History',
                  message:
                      'Delivered and cooldown-suppressed store reminders will appear here.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent Reminder Log (${entries.length})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _clearLogs(context, ref),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final entry in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          leading: Icon(
                            entry.wasSuppressed
                                ? Icons.block_outlined
                                : Icons.notifications_outlined,
                            color: entry.wasSuppressed
                                ? colors.onSurfaceVariant
                                : colors.primary,
                          ),
                          title: Text(entry.storeName),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                entry.wasSuppressed
                                    ? (entry.suppressionReason ??
                                          'Suppressed by notification rules')
                                    : (entry.matchedItemNames.isEmpty
                                          ? '${entry.itemCount} item(s) matched'
                                          : 'Items: ${entry.matchedItemNames.join(', ')}'),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                [
                                  DateFormat.yMMMd().add_jm().format(
                                    entry.sentAt,
                                  ),
                                  entry.transitionType.toUpperCase(),
                                  if (entry.distanceMeters != null)
                                    GeoDistance.formatMeters(
                                      entry.distanceMeters!,
                                    ),
                                ].join(' • '),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          trailing: StatusBadge(
                            label: entry.wasSuppressed ? 'Suppressed' : 'Sent',
                            icon: entry.wasSuppressed
                                ? Icons.block_outlined
                                : Icons.check_circle_outline,
                            backgroundColor: entry.wasSuppressed
                                ? colors.surfaceContainerHighest
                                : colors.primaryContainer,
                            foregroundColor: entry.wasSuppressed
                                ? colors.onSurfaceVariant
                                : colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
