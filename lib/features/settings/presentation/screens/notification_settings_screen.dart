import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';

/// Screen 12: Configures notification channels, duplicate suppression cooldown, and alert logs.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _remindersEnabled = true;
  int _cooldownMinutes = AppConstants.defaultCooldownMinutes;

  static const List<int> _cooldownOptions = [60, 120, 240, 480];

  String _formatCooldown(int minutes) {
    final hours = minutes ~/ 60;
    return hours == 1 ? '1 hour' : '$hours hours';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notification Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PhaseNoticeBanner(
            title: 'Android Notification Channels (Phase 5)',
            description:
                'Local notifications, POST_NOTIFICATIONS runtime permission, and Firestore reminder deduplication activate in Phase 5.',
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
                  value: _remindersEnabled,
                  onChanged: (value) =>
                      setState(() => _remindersEnabled = value),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Duplicate Cooldown Window'),
                  subtitle: Text(
                    'Suppress repeat alerts for the same store within ${_formatCooldown(_cooldownMinutes)}',
                  ),
                  trailing: DropdownButton<int>(
                    value: _cooldownMinutes,
                    underline: const SizedBox.shrink(),
                    items: _cooldownOptions
                        .map(
                          (minutes) => DropdownMenuItem(
                            value: minutes,
                            child: Text(_formatCooldown(minutes)),
                          ),
                        )
                        .toList(),
                    onChanged: _remindersEnabled
                        ? (value) {
                            if (value != null) {
                              setState(() => _cooldownMinutes = value);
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
