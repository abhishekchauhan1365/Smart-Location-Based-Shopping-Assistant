import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';

/// Screen 12: Configures notification channels and Firestore-persisted duplicate cooldown window.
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs =
        ref.watch(userPreferencesProvider).value ?? const UserPreferences();
    final selectedCooldown = _cooldownOptions.contains(prefs.cooldownMinutes)
        ? prefs.cooldownMinutes
        : 240;

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PhaseNoticeBanner(
            title: 'Preferences Synced; Android Channels in Phase 5',
            description:
                'Your reminder preferences save to Cloud Firestore now. Local notification delivery and alert logging activate in Phase 5.',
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
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Local notification delivery will be tested on Android in Phase 5.',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Test Reminder Notification (Phase 5)'),
          ),
          const SizedBox(height: 20),
          const EmptyStateView(
            icon: Icons.notifications_paused_outlined,
            title: 'No Notification History',
            message:
                'Sent and suppressed store alerts will be logged here for transparency and debugging.',
          ),
        ],
      ),
    );
  }
}
