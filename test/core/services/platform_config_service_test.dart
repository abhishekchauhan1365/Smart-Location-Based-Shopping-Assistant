import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/services/platform_config_service.dart';

void main() {
  group('ApiConfigStatus', () {
    test('does not enable features for Android or sample placeholders', () {
      const androidPlaceholder = ApiConfigStatus(
        mapsApiKey: 'UNCONFIGURED',
        placesApiKey: 'UNCONFIGURED',
      );
      const samplePlaceholder = ApiConfigStatus(
        mapsApiKey: 'your_google_maps_android_api_key',
        placesApiKey: 'your_google_places_api_key',
      );

      expect(androidPlaceholder.isMapsConfigured, isFalse);
      expect(androidPlaceholder.isPlacesConfigured, isFalse);
      expect(samplePlaceholder.isMapsConfigured, isFalse);
      expect(samplePlaceholder.isPlacesConfigured, isFalse);
    });

    test('enables features for supplied API keys', () {
      const status = ApiConfigStatus(
        mapsApiKey: 'AIza-valid-maps-key',
        placesApiKey: 'AIza-valid-places-key',
      );

      expect(status.isMapsConfigured, isTrue);
      expect(status.isPlacesConfigured, isTrue);
    });
  });
}
