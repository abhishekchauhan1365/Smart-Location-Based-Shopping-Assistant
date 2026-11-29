import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';

/// Screen 13: Location permission diagnostics, monitoring controls, and drive-by filter config.
class LocationSettingsScreen extends StatefulWidget {
  const LocationSettingsScreen({super.key});

  @override
  State<LocationSettingsScreen> createState() => _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends State<LocationSettingsScreen> {
  bool _monitoringEnabled = false;
  bool _driveByFilterEnabled = true;
  double _defaultRadius = AppConstants.defaultGeofenceRadiusMeters;
  double _maxSpeedMps = AppConstants.defaultMaxDriveBySpeedMps;
  int _dwellSeconds = AppConstants.defaultDwellSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Location Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PhaseNoticeBanner(
            title: 'Native GPS & Geofencing (Phases 4–6)',
            description:
                'Live Android permission checks (Precise vs Approximate, Background Always, GPS enabled, Battery Optimization) connect in Phases 4–6.',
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
                    value: _monitoringEnabled,
                    onChanged: (value) {
                      setState(() => _monitoringEnabled = value);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Live Android GeofencingClient binding connects in Phase 5.',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Default Reminder Radius: ${_defaultRadius.round()} m',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: _defaultRadius,
                    min: AppConstants.minGeofenceRadiusMeters,
                    max: AppConstants.maxGeofenceRadiusMeters,
                    divisions: 39,
                    label: '${_defaultRadius.round()} m',
                    onChanged: (value) =>
                        setState(() => _defaultRadius = value),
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
                    value: _driveByFilterEnabled,
                    onChanged: (value) =>
                        setState(() => _driveByFilterEnabled = value),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Max Speed Threshold: ${_maxSpeedMps.toStringAsFixed(1)} m/s '
                    '(~${(_maxSpeedMps * 3.6).round()} km/h)',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: _maxSpeedMps,
                    min: 3.0,
                    max: 20.0,
                    divisions: 17,
                    onChanged: _driveByFilterEnabled
                        ? (value) => setState(() => _maxSpeedMps = value)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Minimum Dwell Delay: $_dwellSeconds seconds',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: _dwellSeconds.toDouble(),
                    min: 15,
                    max: 180,
                    divisions: 11,
                    onChanged: _driveByFilterEnabled
                        ? (value) =>
                              setState(() => _dwellSeconds = value.round())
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
