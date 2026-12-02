import 'dart:math' as math;

import '../models/domain_models.dart';

/// Pure-Dart geographic distance and proximity helpers using the Haversine formula.
abstract final class GeoDistance {
  static const double _earthRadiusMeters = 6371000.0;

  /// Computes great-circle distance in meters between two WGS84 coordinates.
  static double metersBetween({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    final dLat = _toRadians(endLat - startLat);
    final dLng = _toRadians(endLng - startLng);
    final lat1 = _toRadians(startLat);
    final lat2 = _toRadians(endLat);

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  /// Returns true when ([lat], [lng]) lies inside [store]'s configured geofence radius.
  static bool isWithinStoreRadius({
    required double lat,
    required double lng,
    required SavedStore store,
  }) {
    final dist = metersBetween(
      startLat: lat,
      startLng: lng,
      endLat: store.latitude,
      endLng: store.longitude,
    );
    return dist <= store.radiusMeters;
  }

  /// Formats meters into readable units (`240 m` or `1.8 km`).
  static String formatMeters(double meters) {
    final safeMeters = meters < 0 ? 0.0 : meters;
    if (safeMeters < 1000) {
      return '${safeMeters.round()} m';
    }
    final tenths = (safeMeters / 100).round();
    return '${tenths ~/ 10}.${tenths % 10} km';
  }

  static double _toRadians(double degrees) => degrees * (math.pi / 180.0);
}
