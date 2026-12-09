import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/rescuelink/relief/repositories/relief_request_api_repository.dart';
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

Map<String, dynamic> _requestResponse() => {
  'id': 'relief-1',
  'ownerId': null,
  'affectedPersonCount': 4,
  'urgency': 'High',
  'locationDescription': 'Kaduwela Centre',
  'latitude': null,
  'longitude': null,
  'status': 'Submitted',
  'createdAt': '2026-03-10T00:00:00Z',
  'updatedAt': '2026-03-10T00:00:00Z',
  'items': [
    {
      'id': 'item-1',
      'category': 'Drinking Water',
      'itemName': 'Bottled water',
      'unit': 'bottle',
      'quantity': 12,
    },
  ],
  'statusHistory': [],
};

void main() {
  final config = AppConfig.resolve(
    environment: AppEnvironment.development,
    apiBaseUrlOverride: 'https://localhost:7193',
  );

  test(
    'guest submission targets Relief with idempotency and separate payload',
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
          return _jsonBody(_requestResponse(), 201);
        }),
      );

      final result = await ReliefRequestApiRepository(client).submit(
        idempotencyKey: 'relief-idempotency-1',
        affectedPersonCount: 4,
        urgency: 2,
        locationDescription: 'Kaduwela Centre',
        itemCategory: 'Drinking Water',
        itemName: 'Bottled water',
        itemUnit: 'bottle',
        itemQuantity: 12,
        guestToken: 'guest-token',
      );

      expect(request?.path, ReliefRequestApiRepository.reliefRequestsPath);
      expect(request?.method, 'POST');
      expect(request?.headers['Authorization'], 'Guest guest-token');
      expect(request?.headers['Idempotency-Key'], 'relief-idempotency-1');
      expect(requestBody?['affectedPersonCount'], 4);
      expect(requestBody?['urgency'], 2);
      expect(requestBody?['items'], [
        {
          'category': 'Drinking Water',
          'itemName': 'Bottled water',
          'unit': 'bottle',
          'quantity': 12.0,
        },
      ]);
      expect(result.id, 'relief-1');
      expect(result.items.single.category, 'Drinking Water');
    },
  );

  test(
    'owner history uses the Relief-only endpoint and parses the list',
    () async {
      final client = ApiClient(config: config);
      RequestOptions? request;
      client.setHttpClientAdapter(
        _RecordingAdapter((options, _, _) async {
          request = options;
          return _jsonBody([_requestResponse()], 200);
        }),
      );

      final results = await ReliefRequestApiRepository(client)
          .listMine(guestToken: 'guest-token');

      expect(
        request?.path,
        '${ReliefRequestApiRepository.reliefRequestsPath}/me',
      );
      expect(request?.method, 'GET');
      expect(request?.headers['Authorization'], 'Guest guest-token');
      expect(results.single.id, 'relief-1');
    },
  );
}
