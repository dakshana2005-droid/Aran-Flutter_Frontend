import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/rescuelink/donations/pickup_credential_api_repository.dart';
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

  test('issues donor pickup credentials through the delivery API', () async {
    final client = ApiClient(config: config);
    RequestOptions? request;
    client.setHttpClientAdapter(
      _RecordingAdapter((options, _, _) async {
        request = options;
        return _jsonBody({
          'deliveryId': '00000000-0000-4000-8000-000000000001',
          'qrPayload':
              'RESCUELINK:PICKUP:00000000-0000-4000-8000-000000000001:ABCD',
          'otp': '123456',
          'expiresAtUtc': '2026-12-09T10:00:00Z',
        }, 200);
      }),
    );

    final result = await PickupCredentialApiRepository(client)
        .issue(deliveryId: '00000000-0000-4000-8000-000000000001');

    expect(request?.method, 'POST');
    expect(
      request?.path,
      '/rescuelink/deliveries/00000000-0000-4000-8000-000000000001/pickup/credential',
    );
    expect(result.otp, '123456');
  });

  test('verifies pickup credential with delivery item quantities', () async {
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
          'id': '00000000-0000-4000-8000-000000000001',
          'status': 3,
        }, 200);
      }),
    );

    await PickupCredentialApiRepository(client).verify(
      deliveryId: '00000000-0000-4000-8000-000000000001',
      credentialType: 'otp',
      credential: '123456',
      confirmationOperationReference: 'pickup-operation-1',
      items: [
        {
          'deliveryItemId': '00000000-0000-4000-8000-000000000002',
          'pickedUpQuantity': 4,
        },
      ],
    );

    expect(requestBody?['credentialType'], 'otp');
    expect(requestBody?['credential'], '123456');
    expect(
      requestBody?['confirmationOperationReference'],
      'pickup-operation-1',
    );
    expect(requestBody?['items'], [
      {
        'deliveryItemId': '00000000-0000-4000-8000-000000000002',
        'pickedUpQuantity': 4,
      },
    ]);
  });
}
