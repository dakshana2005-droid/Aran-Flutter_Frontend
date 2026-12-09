import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/rescuelink/sos/repositories/rescue_sos_api_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
  Future<void>? cancelFuture,
);

class _RecordingAdapter implements HttpClientAdapter {
  final _AdapterHandler handler;

  _RecordingAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options, requestStream, cancelFuture);
}

ResponseBody _jsonBody(Object body, int statusCode) => ResponseBody.fromString(
  jsonEncode(body),
  statusCode,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  final config = AppConfig.resolve(
    environment: AppEnvironment.development,
    apiBaseUrlOverride: 'https://localhost:7193',
  );

  test(
    'registered SOS submission sends location and selected contacts',
    () async {
      final client = ApiClient(config: config);
      RequestOptions? request;
      Map<String, dynamic>? requestBody;
      client.setHttpClientAdapter(
        _RecordingAdapter((options, stream, _) async {
          request = options;
          if (stream != null) {
            requestBody = jsonDecode(
              utf8.decode(await stream.expand((chunk) => chunk).toList()),
            ) as Map<String, dynamic>;
          }
          return _jsonBody({
            'id': 'sos-1',
            'clientRequestId': '00000000-0000-4000-8000-000000000001',
            'serverReceiptStatus': 'Received',
            'serverReceivedAtUtc': '2026-12-08T10:00:00Z',
          }, 201);
        }),
      );

      final capturedAt = DateTime.utc(2026, 12, 8, 10);
      final result = await RescueSosApiRepository(client).submit(
        clientRequestId: '00000000-0000-4000-8000-000000000001',
        emergencyCategory: 'Flood',
        locationDescription: 'Galle Road',
        nearbyLandmark: 'Near the school',
        reporterPhone: '0712345678',
        latitude: 6.9271,
        longitude: 79.8612,
        locationAccuracyMeters: 12.5,
        locationCapturedAtUtc: capturedAt,
        affectedPeopleCount: 3,
        urgency: 'High',
        description: 'Water rising',
        selectedEmergencyContactIds: const ['contact-1'],
      );

      expect(request?.method, 'POST');
      expect(request?.path, RescueSosApiRepository.sosPath);
      expect(requestBody?['latitude'], 6.9271);
      expect(requestBody?['longitude'], 79.8612);
      expect(requestBody?['locationAccuracyMeters'], 12.5);
      expect(requestBody?['locationCapturedAtUtc'], '2026-12-08T10:00:00.000Z');
      expect(requestBody?['selectedEmergencyContactIds'], ['contact-1']);
      expect(requestBody?['nearbyLandmark'], 'Near the school');
      expect(result['id'], 'sos-1');
    },
  );

  test('SOS submission can omit location and selected contacts', () async {
    final client = ApiClient(config: config);
    Map<String, dynamic>? requestBody;
    client.setHttpClientAdapter(
      _RecordingAdapter((options, stream, _) async {
        if (stream != null) {
          requestBody = jsonDecode(
            utf8.decode(await stream.expand((chunk) => chunk).toList()),
          ) as Map<String, dynamic>;
        }
        return _jsonBody({
          'id': 'sos-2',
          'serverReceiptStatus': 'Received',
        }, 201);
      }),
    );

    await RescueSosApiRepository(client).submit(
      clientRequestId: '00000000-0000-4000-8000-000000000002',
      emergencyCategory: 'Medical',
    );

    expect(requestBody?.containsKey('latitude'), isFalse);
    expect(requestBody?.containsKey('longitude'), isFalse);
    expect(requestBody?['selectedEmergencyContactIds'], isEmpty);
  });
}
