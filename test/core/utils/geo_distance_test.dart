import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/utils/geo_distance.dart';

void main() {
  group('GeoDistance', () {
    test('calculates accurate Haversine distances', () {
      expect(
        GeoDistance.metersBetween(
          startLat: 28.6139,
          startLng: 77.2090,
          endLat: 28.6139,
          endLng: 77.2090,
        ),
        0,
      );

      // India Gate (28.6129, 77.2295) to Connaught Place (28.6315, 77.2167) ~ 2.41 km.
      final meters = GeoDistance.metersBetween(
        startLat: 28.6129,
        startLng: 77.2295,
        endLat: 28.6315,
        endLng: 77.2167,
      );
      expect(meters, greaterThan(2200));
      expect(meters, lessThan(2600));
    });

    test('evaluates store proximity and formats readable strings', () {
      const store = SavedStore(
        id: 's1',
        userId: 'u1',
        name: 'Local Mart',
        address: 'Sector 1',
        category: StoreCategory.supermarket,
        latitude: 28.6139,
        longitude: 77.2090,
        radiusMeters: 250,
      );

      expect(
        GeoDistance.isWithinStoreRadius(
          lat: 28.6145,
          lng: 77.2095,
          store: store,
        ),
        isTrue,
      );
      expect(
        GeoDistance.isWithinStoreRadius(
          lat: 28.6250,
          lng: 77.2200,
          store: store,
        ),
        isFalse,
      );

      expect(GeoDistance.formatMeters(185.4), '185 m');
      expect(GeoDistance.formatMeters(1450.0), '1.5 km');
    });
  });
}
