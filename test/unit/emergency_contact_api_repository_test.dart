import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/rescuelink/home/repositories/emergency_contact_api_repository.dart';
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

Map<String, dynamic> _contactJson() => {
  'id': 'contact-1',
  'name': 'Maya',
  'phoneNumber': '+94712345678',
  'relationship': 'Family',
  'notifyOnSos': true,
};

void main() {
  final config = AppConfig.resolve(
    environment: AppEnvironment.development,
    apiBaseUrlOverride: 'https://localhost:7193',
  );

  test('list retrieves account-owned emergency contacts', () async {
    final client = ApiClient(config: config);
    RequestOptions? request;
    client.setHttpClientAdapter(
      _RecordingAdapter((options, _, _) async {
        request = options;
        return _jsonBody([_contactJson()], 200);
      }),
    );

    final result = await EmergencyContactApiRepository(client).list();

    expect(request?.method, 'GET');
    expect(request?.path, EmergencyContactApiRepository.emergencyContactsPath);
    expect(result.single.id, 'contact-1');
    expect(result.single.phoneNumber, '+94712345678');
  });

  test(
    'create sends name, phone, relationship and notification flag',
    () async {
      final client = ApiClient(config: config);
      Map<String, dynamic>? requestBody;
      client.setHttpClientAdapter(
        _RecordingAdapter((options, stream, _) async {
          if (stream != null) {
            requestBody = jsonDecode(
              utf8.decode(await stream.expand((chunk) => chunk).toList()),
            ) as Map<String, dynamic>;
          }
          return _jsonBody(_contactJson(), 201);
        }),
      );

      await EmergencyContactApiRepository(client).create(
        name: 'Maya',
        phoneNumber: '+94712345678',
        relationship: 'Family',
        notifyOnSos: true,
      );

      expect(requestBody?['name'], 'Maya');
      expect(requestBody?['phoneNumber'], '+94712345678');
      expect(requestBody?['relationship'], 'Family');
      expect(requestBody?['notifyOnSos'], true);
    },
  );

  test('update targets the contact identifier', () async {
    final client = ApiClient(config: config);
    RequestOptions? request;
    client.setHttpClientAdapter(
      _RecordingAdapter((options, _, _) async {
        request = options;
        return _jsonBody(_contactJson(), 200);
      }),
    );

    await EmergencyContactApiRepository(client).update(
      id: 'contact-1',
      name: 'Maya',
      phoneNumber: '+94712345678',
      relationship: 'Family',
      notifyOnSos: false,
    );

    expect(
      request?.path,
      '${EmergencyContactApiRepository.emergencyContactsPath}/contact-1',
    );
    expect(request?.method, 'PUT');
  });

  test('delete targets the contact identifier', () async {
    final client = ApiClient(config: config);
    RequestOptions? request;
    client.setHttpClientAdapter(
      _RecordingAdapter((options, _, _) async {
        request = options;
        return _jsonBody('', 204);
      }),
    );

    await EmergencyContactApiRepository(client).delete(id: 'contact-1');

    expect(
      request?.path,
      '${EmergencyContactApiRepository.emergencyContactsPath}/contact-1',
    );
    expect(request?.method, 'DELETE');
  });
}
