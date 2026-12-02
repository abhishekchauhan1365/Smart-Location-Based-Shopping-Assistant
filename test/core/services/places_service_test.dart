import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/services/places_service.dart';

void main() {
  group('GooglePlacesService', () {
    test('throws PlacesApiException when API key is missing', () async {
      final service = GooglePlacesService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      await expectLater(
        service.searchText(apiKey: '', query: 'supermarket'),
        throwsA(
          isA<PlacesApiException>().having(
            (e) => e.isNotConfigured,
            'isNotConfigured',
            isTrue,
          ),
        ),
      );
    });

    test('parses Places API (New) text search results and infers store categories', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'places': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'place-1',
                'displayName': <String, dynamic>{'text': 'Apollo Pharmacy'},
                'formattedAddress': 'MG Road, Sector 14',
                'location': <String, dynamic>{
                  'latitude': 28.4595,
                  'longitude': 77.0266,
                },
                'types': <String>['pharmacy', 'health'],
              },
              <String, dynamic>{
                'id': 'place-2',
                'displayName': <String, dynamic>{'text': 'Reliance Smart'},
                'formattedAddress': 'City Center',
                'location': <String, dynamic>{
                  'latitude': 28.4601,
                  'longitude': 77.0300,
                },
                'types': <String>['supermarket'],
              },
            ],
          }),
          200,
        );
      });

      final service = GooglePlacesService(client: client);
      final results = await service.searchText(
        apiKey: 'test-key-123',
        query: 'pharmacy',
        biasLat: 28.4595,
        biasLng: 77.0266,
      );

      expect(capturedRequest.headers['X-Goog-Api-Key'], 'test-key-123');
      expect(capturedRequest.headers['X-Goog-FieldMask'], contains('places.id'));
      expect(results, hasLength(2));
      expect(results[0].name, 'Apollo Pharmacy');
      expect(results[0].inferredCategory, StoreCategory.pharmacy);
      expect(results[1].inferredCategory, StoreCategory.supermarket);
    });

    test('surfaces API error message on non-2xx HTTP status', () async {
      final service = GooglePlacesService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(<String, dynamic>{
              'error': <String, dynamic>{'message': 'API key not valid.'},
            }),
            403,
          ),
        ),
      );

      await expectLater(
        service.searchNearby(
          apiKey: 'bad-key',
          latitude: 28.61,
          longitude: 77.20,
        ),
        throwsA(
          isA<PlacesApiException>().having(
            (e) => e.message,
            'message',
            'API key not valid.',
          ),
        ),
      );
    });
  });
}
