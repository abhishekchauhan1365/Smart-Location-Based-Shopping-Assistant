import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/services/location_service.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/location/application/location_providers.dart';
import 'package:smart_shopping_assistant/features/notifications/application/notification_providers.dart';

/// Screen 13: Live Android GPS/permission/battery diagnostics and persisted geofence preferences.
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

  String _foregroundStatusLabel(LocationDiagnostics diag) {
    switch (diag.foregroundPermission) {
      case LocationPermissionState.granted:
        switch (diag.accuracyMode) {
          case LocationAccuracyMode.precise:
            return 'Granted (Precise)';
          case LocationAccuracyMode.approximate:
            return 'Granted (Approximate only)';
          case LocationAccuracyMode.unknown:
            return 'Granted';
        }
      case LocationPermissionState.permanentlyDenied:
        return 'Permanently Denied';
      case LocationPermissionState.denied:
        return 'Not Granted';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final prefs =
        ref.watch(userPreferencesProvider).value ?? const UserPreferences();
    final diagnosticsAsync = ref.watch(locationDiagnosticsProvider);
    final positionAsync = ref.watch(currentPositionProvider);
    final geofenceStatusAsync = ref.watch(geofenceStatusProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Location Settings'),
        actions: [
          IconButton(
            tooltip: 'Refresh Diagnostics',
            onPressed: () =>
                ref.read(locationDiagnosticsProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: diagnosticsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => Text(
                  'Unable to inspect device diagnostics: $err',
                  style: TextStyle(color: colors.error),
                ),
                data: (diag) {
                  final diagNotifier = ref.read(
                    locationDiagnosticsProvider.notifier,
                  );

                  return Column(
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
                        label: 'Device GPS / Location Services',
                        status: diag.locationServicesEnabled
                            ? 'Enabled'
                            : 'GPS Disabled',
                        isHealthy: diag.locationServicesEnabled,
                        icon: Icons.gps_fixed_outlined,
                        actionLabel: diag.locationServicesEnabled
                            ? null
                            : 'Enable GPS',
                        onAction: diagNotifier.openLocationSettings,
                      ),
                      const Divider(height: 20),
                      _DiagnosticRow(
                        label: 'Foreground Location (Fine vs Approximate)',
                        status: _foregroundStatusLabel(diag),
                        isHealthy:
                            diag.hasForegroundAccess &&
                            diag.accuracyMode !=
                                LocationAccuracyMode.approximate,
                        icon: Icons.my_location_outlined,
                        actionLabel: !diag.hasForegroundAccess
                            ? (diag.foregroundPermission ==
                                      LocationPermissionState.permanentlyDenied
                                  ? 'App Settings'
                                  : 'Allow')
                            : (diag.accuracyMode ==
                                      LocationAccuracyMode.approximate
                                  ? 'Upgrade Precise'
                                  : null),
                        onAction:
                            diag.foregroundPermission ==
                                LocationPermissionState.permanentlyDenied
                            ? diagNotifier.openAppSettings
                            : diagNotifier.requestForeground,
                      ),
                      const Divider(height: 20),
                      _DiagnosticRow(
                        label: 'Background Location (Allow all the time)',
                        status: diag.hasBackgroundAccess
                            ? 'Always Granted'
                            : (diag.backgroundPermission ==
                                      LocationPermissionState.permanentlyDenied
                                  ? 'Open Settings'
                                  : 'Not Granted'),
                        isHealthy: diag.hasBackgroundAccess,
                        icon: Icons.radar_outlined,
                        actionLabel: diag.hasBackgroundAccess
                            ? null
                            : (diag.backgroundPermission ==
                                      LocationPermissionState.permanentlyDenied
                                  ? 'Settings'
                                  : 'Allow Always'),
                        onAction:
                            diag.backgroundPermission ==
                                LocationPermissionState.permanentlyDenied
                            ? diagNotifier.openAppSettings
                            : diagNotifier.requestBackground,
                      ),
                      if (!diag.hasBackgroundAccess) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Why background location? Native Android geofences need "Allow all the time" to alert you near saved stores even when the app is closed.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const Divider(height: 20),
                      _DiagnosticRow(
                        label: 'Battery Optimization Exemption',
                        status: diag.batteryOptimizationIgnored
                            ? 'Unrestricted'
                            : 'Optimized (May Delay)',
                        isHealthy: diag.batteryOptimizationIgnored,
                        icon: Icons.battery_saver_outlined,
                        actionLabel: diag.batteryOptimizationIgnored
                            ? null
                            : 'Allow',
                        onAction: diagNotifier.requestBatteryExemption,
                      ),
                    ],
                  );
                },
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Live GPS Fix Test',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: positionAsync.isLoading
                            ? null
                            : () => ref
                                  .read(currentPositionProvider.notifier)
                                  .detectCurrentPosition(),
                        icon: positionAsync.isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.location_searching, size: 18),
                        label: const Text('Detect Now'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  positionAsync.when(
                    loading: () => const Text('Reading GPS satellites...'),
                    error: (err, _) => Text(
                      err.toString(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                    data: (pos) {
                      if (pos == null) {
                        return Text(
                          'Tap "Detect Now" to read your current coordinates and horizontal accuracy.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        );
                      }
                      final accText = pos.accuracyMeters == null
                          ? 'unknown accuracy'
                          : '±${pos.accuracyMeters!.round()} m';
                      final speedText = pos.speedMps == null
                          ? 'speed unavailable'
                          : '${pos.speedMps!.toStringAsFixed(1)} m/s';
                      return Text(
                        'Lat: ${pos.latitude.toStringAsFixed(5)}, '
                        'Lng: ${pos.longitude.toStringAsFixed(5)}\n'
                        'Accuracy: $accText • Speed: $speedText',
                        style: theme.textTheme.bodyMedium,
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
                    title: const Text('Enable Background Monitoring'),
                    subtitle: const Text(
                      'Register saved store geofences with Android GeofencingClient (re-restores after reboot)',
                    ),
                    value: prefs.monitoringEnabled,
                    onChanged: (value) async {
                      await _savePrefs(
                        context,
                        ref,
                        prefs.copyWith(monitoringEnabled: value),
                      );
                      await ref
                          .read(geofenceCoordinatorProvider)
                          .syncNow(force: true);
                    },
                  ),
                  const SizedBox(height: 8),
                  geofenceStatusAsync.when(
                    loading: () => const Text('Checking native geofence client...'),
                    error: (err, _) => Text(
                      'Geofencing status unavailable: $err',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                    data: (geoStatus) {
                      final activeLabel = !geoStatus.supported
                          ? 'Android Play Services Inactive (Host Unsupported)'
                          : (geoStatus.registeredCount > 0
                                ? '${geoStatus.registeredCount} active store geofence(s) registered'
                                : (prefs.monitoringEnabled
                                      ? 'Waiting for active saved stores or permissions'
                                      : 'Monitoring paused'));
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              StatusBadge(
                                label: activeLabel,
                                icon: geoStatus.registeredCount > 0
                                    ? Icons.radar
                                    : Icons.location_searching_outlined,
                                backgroundColor: geoStatus.registeredCount > 0
                                    ? colors.primaryContainer
                                    : colors.surfaceContainerHighest,
                                foregroundColor: geoStatus.registeredCount > 0
                                    ? colors.onPrimaryContainer
                                    : colors.onSurfaceVariant,
                              ),
                              OutlinedButton.icon(
                                onPressed: () => ref
                                    .read(geofenceCoordinatorProvider)
                                    .syncNow(force: true),
                                icon: const Icon(Icons.sync, size: 16),
                                label: const Text('Sync Now'),
                              ),
                            ],
                          ),
                          if (geoStatus.lastError != null &&
                              geoStatus.lastError!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              geoStatus.lastError!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.error,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            'Android Boot Recovery: Active stores persist locally so BOOT_COMPLETED re-registers Play Services geofences automatically after restart (max 95 active geofences).',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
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
    required this.isHealthy,
    required this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String label;
  final String status;
  final bool isHealthy;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            icon,
            size: 20,
            color: isHealthy ? colors.primary : colors.error,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(
                    label: status,
                    icon: isHealthy
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_outlined,
                    backgroundColor: isHealthy
                        ? colors.primaryContainer
                        : colors.errorContainer,
                    foregroundColor: isHealthy
                        ? colors.onPrimaryContainer
                        : colors.onErrorContainer,
                  ),
                  if (actionLabel != null && onAction != null)
                    TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(actionLabel!),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
