import 'package:flutter/services.dart';

/// Configuration status for Google Maps Platform & Places API keys.
class ApiConfigStatus {
  const ApiConfigStatus({
    required this.mapsApiKey,
    required this.placesApiKey,
  });

  final String mapsApiKey;
  final String placesApiKey;

  bool get isMapsConfigured => _isUsableApiKey(mapsApiKey);
  bool get isPlacesConfigured => _isUsableApiKey(placesApiKey);

  static bool _isUsableApiKey(String value) {
    final key = value.trim();
    // Values used by the Android manifest and the checked-in example must
    // never enable a network/map feature as though they were real secrets.
    return key.isNotEmpty &&
        key != 'UNCONFIGURED' &&
        !key.startsWith('your_') &&
        !key.startsWith('YOUR_');
  }
}

/// Reads Google Maps & Places API keys injected from `android/local.properties` or `--dart-define`.
class PlatformConfigService {
  static const MethodChannel _channel = MethodChannel(
    'com.capstone.smart_shopping_assistant/config',
  );

  static const String _dartDefineMapsKey = String.fromEnvironment(
    'MAPS_API_KEY',
  );
  static const String _dartDefinePlacesKey = String.fromEnvironment(
    'PLACES_API_KEY',
  );

  Future<ApiConfigStatus> loadApiConfig() async {
    if (_dartDefineMapsKey.isNotEmpty || _dartDefinePlacesKey.isNotEmpty) {
      final places = _dartDefinePlacesKey.isNotEmpty
          ? _dartDefinePlacesKey
          : _dartDefineMapsKey;
      return ApiConfigStatus(
        mapsApiKey: _dartDefineMapsKey,
        placesApiKey: places,
      );
    }

    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getApiConfig',
      );
      final mapsKey = (raw?['mapsApiKey'] as String?) ?? '';
      final placesKey = (raw?['placesApiKey'] as String?) ?? mapsKey;
      return ApiConfigStatus(mapsApiKey: mapsKey, placesApiKey: placesKey);
    } on MissingPluginException {
      return const ApiConfigStatus(mapsApiKey: '', placesApiKey: '');
    } on PlatformException {
      return const ApiConfigStatus(mapsApiKey: '', placesApiKey: '');
    }
  }
}
