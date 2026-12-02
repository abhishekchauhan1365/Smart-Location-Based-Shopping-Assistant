import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

enum LocationPermissionState {
  granted,
  denied,
  permanentlyDenied,
}

enum LocationAccuracyMode {
  precise,
  approximate,
  unknown,
}

/// Snapshot of current Android location, permission, GPS, and battery state.
class LocationDiagnostics {
  const LocationDiagnostics({
    required this.locationServicesEnabled,
    required this.foregroundPermission,
    required this.backgroundPermission,
    required this.accuracyMode,
    required this.batteryOptimizationIgnored,
  });

  final bool locationServicesEnabled;
  final LocationPermissionState foregroundPermission;
  final LocationPermissionState backgroundPermission;
  final LocationAccuracyMode accuracyMode;
  final bool batteryOptimizationIgnored;

  bool get hasForegroundAccess =>
      foregroundPermission == LocationPermissionState.granted;

  bool get hasBackgroundAccess =>
      backgroundPermission == LocationPermissionState.granted;
}

/// Immutable GPS coordinate reading with optional accuracy and speed.
class LocationSnapshot {
  const LocationSnapshot({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.speedMps,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final double? speedMps;
  final DateTime timestamp;
}

/// User-friendly error thrown when GPS or location permissions prevent lookup.
class LocationIssueException implements Exception {
  const LocationIssueException(
    this.message, {
    this.isPermissionDenied = false,
    this.isPermanentlyDenied = false,
    this.isServiceDisabled = false,
  });

  final String message;
  final bool isPermissionDenied;
  final bool isPermanentlyDenied;
  final bool isServiceDisabled;

  @override
  String toString() => message;
}

/// Abstraction over device GPS, permissions, and Android settings navigation.
abstract class LocationService {
  Future<LocationDiagnostics> getDiagnostics();
  Future<LocationDiagnostics> requestForegroundPermission();
  Future<LocationDiagnostics> requestBackgroundPermission();
  Future<LocationDiagnostics> requestBatteryOptimizationExemption();
  Future<LocationSnapshot> getCurrentPosition();
  Stream<bool> watchServiceStatus();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

/// Live Android/device implementation powered by `geolocator` and `permission_handler`.
class DeviceLocationService implements LocationService {
  @override
  Future<LocationDiagnostics> getDiagnostics() async {
    final servicesEnabled = await Geolocator.isLocationServiceEnabled();
    final fgStatus = await ph.Permission.locationWhenInUse.status;
    final bgStatus = await ph.Permission.locationAlways.status;
    final batteryStatus = await ph.Permission.ignoreBatteryOptimizations.status;

    var accuracyMode = LocationAccuracyMode.unknown;
    if (fgStatus.isGranted) {
      try {
        final accuracy = await Geolocator.getLocationAccuracy();
        accuracyMode = accuracy == LocationAccuracyStatus.precise
            ? LocationAccuracyMode.precise
            : LocationAccuracyMode.approximate;
      } catch (_) {
        accuracyMode = LocationAccuracyMode.unknown;
      }
    }

    return LocationDiagnostics(
      locationServicesEnabled: servicesEnabled,
      foregroundPermission: _mapStatus(fgStatus),
      backgroundPermission: _mapStatus(bgStatus),
      accuracyMode: accuracyMode,
      batteryOptimizationIgnored: batteryStatus.isGranted,
    );
  }

  @override
  Future<LocationDiagnostics> requestForegroundPermission() async {
    await ph.Permission.locationWhenInUse.request();
    return getDiagnostics();
  }

  @override
  Future<LocationDiagnostics> requestBackgroundPermission() async {
    final fg = await ph.Permission.locationWhenInUse.status;
    if (!fg.isGranted) {
      final afterFg = await ph.Permission.locationWhenInUse.request();
      if (!afterFg.isGranted) {
        return getDiagnostics();
      }
    }
    // Android 11+ requires background location to be requested only after foreground approval.
    await ph.Permission.locationAlways.request();
    return getDiagnostics();
  }

  @override
  Future<LocationDiagnostics> requestBatteryOptimizationExemption() async {
    await ph.Permission.ignoreBatteryOptimizations.request();
    return getDiagnostics();
  }

  @override
  Future<LocationSnapshot> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationIssueException(
        'GPS / Location services are disabled. Turn on device location to detect your position.',
        isServiceDisabled: true,
      );
    }

    var fgStatus = await ph.Permission.locationWhenInUse.status;
    if (!fgStatus.isGranted) {
      fgStatus = await ph.Permission.locationWhenInUse.request();
    }

    if (fgStatus.isPermanentlyDenied) {
      throw const LocationIssueException(
        'Location permission is permanently denied. Enable it from App Settings.',
        isPermissionDenied: true,
        isPermanentlyDenied: true,
      );
    }

    if (!fgStatus.isGranted) {
      throw const LocationIssueException(
        'Location permission was denied. Grant location access to detect nearby stores.',
        isPermissionDenied: true,
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );

    return LocationSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      speedMps: position.speed >= 0 ? position.speed : null,
      timestamp: position.timestamp,
    );
  }

  @override
  Stream<bool> watchServiceStatus() {
    return Geolocator.getServiceStatusStream().map(
      (status) => status == ServiceStatus.enabled,
    );
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => ph.openAppSettings();

  LocationPermissionState _mapStatus(ph.PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return LocationPermissionState.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return LocationPermissionState.permanentlyDenied;
    }
    return LocationPermissionState.denied;
  }
}
