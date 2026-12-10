import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/aran/authentication/controllers/registration_controller.dart';
import 'package:aran/modules/aran/authentication/controllers/registration_state.dart';
import 'package:aran/modules/aran/authentication/repositories/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _MockAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);
}

ResponseBody _json(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late AppConfig config;

  setUp(() {
    config = AppConfig.resolve(
      environment: AppEnvironment.development,
      apiBaseUrlOverride: 'https://localhost:7193',
    );
  });

  RegistrationController buildController(
    Future<ResponseBody> Function(RequestOptions options) handler,
  ) {
    final client = ApiClient(config: config);
    client.setHttpClientAdapter(_MockAdapter(handler));
    return RegistrationController(repository: AuthRepository(apiClient: client));
  }

  group('RegistrationController', () {
    test('submits normal_user registration, returns sanitized context, and prevents duplicate submission', () async {
      var calls = 0;
      final completer = Completer<ResponseBody>();
      final controller = buildController((options) {
        calls++;
        return completer.future;
      });

      final futureA = controller.submitCustomerRegistration(
        email: 'kamal@example.com',
        password: 'Password123',
        displayName: 'Kamal Perera',
        mobileNumber: '+94771234567',
        acceptTerms: true,
        acceptPrivacy: true,
      );
      expect(controller.state.isSubmitting, isTrue);

      // Duplicate submission while in-flight is ignored.
      final futureB = controller.submitCustomerRegistration(
        email: 'kamal@example.com',
        password: 'Password123',
        displayName: 'Kamal Perera',
        mobileNumber: '+94771234567',
        acceptTerms: true,
        acceptPrivacy: true,
      );

      completer.complete(
        _json({
          'userId': 'u-reg-1',
          'role': 'normal_user',
          'accountStatus': 'pending',
          'verificationRequired': true,
        }, 201),
      );

      final ctxA = await futureA;
      final ctxB = await futureB;

      expect(calls, 1);
      expect(ctxB, isNull);
      expect(ctxA?.userId, 'u-reg-1');
      expect(ctxA?.email, 'kamal@example.com');
      expect(ctxA?.role, 'normal_user');
      expect(controller.state.status, RegistrationStatus.verificationRequired);
      controller.dispose();
    });

    test('rejects missing consent without calling backend', () async {
      var calls = 0;
      final controller = buildController((_) async {
        calls++;
        return _json({}, 201);
      });

      final result = await controller.submitCustomerRegistration(
        email: 'kamal@example.com',
        password: 'Password123',
        displayName: 'Kamal Perera',
        mobileNumber: '+94771234567',
        acceptTerms: true,
        acceptPrivacy: false,
      );

      expect(calls, 0);
      expect(result, isNull);
      expect(controller.state.status, RegistrationStatus.validationFailure);
      controller.dispose();
    });

    test('maps validation, conflict (409), and rate limit (429) errors safely', () async {
      final controller409 = buildController(
        (_) async => _json({
          'message': 'Registration could not be completed due to a conflict.',
        }, 409),
      );
      final res409 = await controller409.submitCustomerRegistration(
        email: 'kamal@example.com',
        password: 'Password123',
        displayName: 'Kamal Perera',
        mobileNumber: '+94771234567',
        acceptTerms: true,
        acceptPrivacy: true,
      );
      expect(res409, isNull);
      expect(controller409.state.status, RegistrationStatus.validationFailure);
      expect(controller409.state.errorMessage, contains('conflict'));
      controller409.dispose();

      final controller429 = buildController(
        (_) async => _json({'message': 'Too many registration attempts.'}, 429),
      );
      final res429 = await controller429.submitCustomerRegistration(
        email: 'kamal@example.com',
        password: 'Password123',
        displayName: 'Kamal Perera',
        mobileNumber: '+94771234567',
        acceptTerms: true,
        acceptPrivacy: true,
      );
      expect(res429, isNull);
      expect(controller429.state.status, RegistrationStatus.temporaryFailure);
      controller429.dispose();
    });
  });
}
