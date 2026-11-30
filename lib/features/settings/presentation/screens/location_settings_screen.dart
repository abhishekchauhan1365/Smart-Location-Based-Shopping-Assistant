import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';

/// Screen 13: Location diagnostics and Firestore-persisted geofence & drive-by preferences.
class LocationSettingsScreen extends ConsumerWidget {
  const LocationSettingsScreen({super.key});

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
          content: Text('Failed to save location settings: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final prefsAsync = ref.watch(userPreferencesProvider);
    final prefs = prefsAsync.value ?? const UserPreferences();

    return Scaffold(
      appBar: AppBar(title: const Text('Location Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PhaseNoticeBanner(
            title: 'Preferences Synced; Native GPS/Geofencing in Phases 4–6',
            description:
                'Your settings below save to Cloud Firestore now. Live Android permission checks and GeofencingClient connect in Phases 4–6.',
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Permission & Device Diagnostics',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _DiagnosticRow(
                    label: 'Foreground Location (Fine / Approximate)',
                    status: 'Pending Phase 4 check',
                    icon: Icons.gps_fixed_outlined,
                    colors: colors,
                  ),
                  const Divider(height: 20),
                  _DiagnosticRow(
                    label: 'Background Location (Allow all the time)',
                    status: 'Pending Phase 5 check',
                    icon: Icons.radar_outlined,
                    colors: colors,
                  ),
                  const Divider(height: 20),
                  _DiagnosticRow(
                    label: 'Battery Optimization Exemption',
                    status: 'Pending Phase 5 check',
                    icon: Icons.battery_saver_outlined,
                    colors: colors,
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
                    title: const Text('Enable Background Monitoring'),
                    subtitle: const Text(
                      'Register saved store geofences with Android GeofencingClient',
                    ),
                    value: prefs.monitoringEnabled,
                    onChanged: (value) {
                      _savePrefs(
                        context,
                        ref,
                        prefs.copyWith(monitoringEnabled: value),
                      );
                    },
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Default Reminder Radius: ${prefs.defaultRadiusMeters.round()} m',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: prefs.defaultRadiusMeters.clamp(
                      AppConstants.minGeofenceRadiusMeters,
                      AppConstants.maxGeofenceRadiusMeters,
                    ),
                    min: AppConstants.minGeofenceRadiusMeters,
                    max: AppConstants.maxGeofenceRadiusMeters,
                    divisions: 39,
                    label: '${prefs.defaultRadiusMeters.round()} m',
                    onChanged: (value) {
                      _savePrefs(
                        context,
                        ref,
                        prefs.copyWith(defaultRadiusMeters: value),
                      );
                    },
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
                    title: const Text('Drive-By Detection Filter'),
                    subtitle: const Text(
                      'Reduce alerts when passing a store quickly without dwelling',
                    ),
                    value: prefs.driveByFilterEnabled,
                    onChanged: (value) {
                      _savePrefs(
                        context,
                        ref,
                        prefs.copyWith(driveByFilterEnabled: value),
                      );
                    },
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Max Speed Threshold: ${prefs.maxDriveBySpeedMps.toStringAsFixed(1)} m/s '
                    '(~${(prefs.maxDriveBySpeedMps * 3.6).round()} km/h)',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: prefs.maxDriveBySpeedMps.clamp(3.0, 20.0),
                    min: 3.0,
                    max: 20.0,
                    divisions: 17,
                    onChanged: prefs.driveByFilterEnabled
                        ? (value) => _savePrefs(
                            context,
                            ref,
                            prefs.copyWith(maxDriveBySpeedMps: value),
                          )
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Minimum Dwell Delay: ${prefs.dwellSeconds} seconds',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: prefs.dwellSeconds.toDouble().clamp(15, 180),
                    min: 15,
                    max: 180,
                    divisions: 11,
                    onChanged: prefs.driveByFilterEnabled
                        ? (value) => _savePrefs(
                            context,
                            ref,
                            prefs.copyWith(dwellSeconds: value.round()),
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Note: GPS cannot definitively verify physical store entry; speed and dwell filters are best-effort heuristics.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  const _DiagnosticRow({
    required this.label,
    required this.status,
    required this.icon,
    required this.colors,
  });

  final String label;
  final String status;
  final IconData icon;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 20, color: colors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 6),
              StatusBadge(
                label: status,
                icon: Icons.schedule_outlined,
                backgroundColor: colors.surfaceContainerHighest,
                foregroundColor: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
