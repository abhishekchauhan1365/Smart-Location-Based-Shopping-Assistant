import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';

/// Result returned from Google Places API (New) search endpoints.
class PlaceSearchResult {
  const PlaceSearchResult({
    required this.placeId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.inferredCategory,
  });

  final String placeId;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final StoreCategory inferredCategory;
}

/// Exception describing unconfigured or failed Google Places API requests.
class PlacesApiException implements Exception {
  const PlacesApiException(this.message, {this.isNotConfigured = false});

  final String message;
  final bool isNotConfigured;

  @override
  String toString() => message;
}

/// Calls Google Places API (New) to discover nearby supermarkets, pharmacies, and shops.
class GooglePlacesService {
  GooglePlacesService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _fieldMask =
      'places.id,places.displayName,places.formattedAddress,places.location,places.types';

  Future<List<PlaceSearchResult>> searchText({
    required String apiKey,
    required String query,
    double? biasLat,
    double? biasLng,
    double radiusMeters = 5000,
  }) async {
    _requireApiKey(apiKey);
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <PlaceSearchResult>[];

    final body = <String, dynamic>{
      'textQuery': trimmed,
      'maxResultCount': 12,
      if (biasLat != null && biasLng != null)
        'locationBias': <String, dynamic>{
          'circle': <String, dynamic>{
            'center': <String, dynamic>{
              'latitude': biasLat,
              'longitude': biasLng,
            },
            'radius': radiusMeters,
          },
        },
    };

    final response = await _client.post(
      Uri.https('places.googleapis.com', '/v1/places:searchText'),
      headers: _headers(apiKey),
      body: jsonEncode(body),
    );

    return _parsePlacesResponse(response);
  }

  Future<List<PlaceSearchResult>> searchNearby({
    required String apiKey,
    required double latitude,
    required double longitude,
    double radiusMeters = 3000,
  }) async {
    _requireApiKey(apiKey);

    final body = <String, dynamic>{
      'includedTypes': const <String>[
        'supermarket',
        'grocery_store',
        'pharmacy',
        'department_store',
        'electronics_store',
        'bakery',
      ],
      'maxResultCount': 15,
      'locationRestriction': <String, dynamic>{
        'circle': <String, dynamic>{
          'center': <String, dynamic>{
            'latitude': latitude,
            'longitude': longitude,
          },
          'radius': radiusMeters,
        },
      },
    };

    final response = await _client.post(
      Uri.https('places.googleapis.com', '/v1/places:searchNearby'),
      headers: _headers(apiKey),
      body: jsonEncode(body),
    );

    return _parsePlacesResponse(response);
  }

  /// Maps Google Places API `types` to the app's [StoreCategory].
  static StoreCategory inferStoreCategory(List<String> types) {
    if (types.contains('pharmacy') || types.contains('drugstore')) {
      return StoreCategory.pharmacy;
    }
    if (types.contains('supermarket')) {
      return StoreCategory.supermarket;
    }
    if (types.contains('grocery_store') ||
        types.contains('convenience_store')) {
      return StoreCategory.groceryStore;
    }
    if (types.contains('electronics_store')) {
      return StoreCategory.electronicsStore;
    }
    if (types.contains('bakery')) {
      return StoreCategory.bakery;
    }
    if (types.contains('department_store') ||
        types.contains('shopping_mall')) {
      return StoreCategory.departmentStore;
    }
    return StoreCategory.other;
  }

  void _requireApiKey(String apiKey) {
    if (apiKey.trim().isEmpty) {
      throw const PlacesApiException(
        'Google Places API key is not configured. Add MAPS_API_KEY (with Places API enabled) to android/local.properties.',
        isNotConfigured: true,
      );
    }
  }

  Map<String, String> _headers(String apiKey) => <String, String>{
    'Content-Type': 'application/json',
    'X-Goog-Api-Key': apiKey.trim(),
    'X-Goog-FieldMask': _fieldMask,
  };

  List<PlaceSearchResult> _parsePlacesResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Places search failed (${response.statusCode}).';
      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final error = decoded['error'] as Map<String, dynamic>?;
        final detail = error?['message'] as String?;
        if (detail != null && detail.isNotEmpty) {
          message = detail;
        }
      } catch (_) {}
      throw PlacesApiException(message);
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawPlaces = (decoded['places'] as List<dynamic>?) ?? const [];

    return rawPlaces.whereType<Map<String, dynamic>>().map((place) {
      final displayName = place['displayName'] as Map<String, dynamic>?;
      final location = place['location'] as Map<String, dynamic>?;
      final rawTypes = (place['types'] as List<dynamic>?) ?? const [];
      final types = rawTypes.whereType<String>().toList();

      return PlaceSearchResult(
        placeId: (place['id'] as String?) ?? '',
        name: (displayName?['text'] as String?) ?? 'Unnamed Place',
        address: (place['formattedAddress'] as String?) ?? 'Address unavailable',
        latitude: (location?['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (location?['longitude'] as num?)?.toDouble() ?? 0.0,
        inferredCategory: inferStoreCategory(types),
      );
    }).toList();
  }
}
