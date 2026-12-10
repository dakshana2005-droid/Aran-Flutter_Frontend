import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/aran/authentication/controllers/registration_otp_controller.dart';
import 'package:aran/modules/aran/authentication/controllers/registration_otp_state.dart';
import 'package:aran/modules/aran/authentication/repositories/auth_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTimer implements Timer {
  final void Function(Timer timer) callback;
  bool cancelled = false;
  int _tick = 0;

  _FakeTimer(this.callback);

  void fire() {
    if (!cancelled) {
      _tick++;
      callback(this);
    }
  }

  @override
  void cancel() {
    cancelled = true;
  }

  @override
  bool get isActive => !cancelled;

  @override
  int get tick => _tick;
}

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

ResponseBody _json(Object body, int statusCode, {Map<String, List<String>>? headers}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...?headers,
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

  group('RegistrationOtpController', () {
    test('validates 6-digit OTP format and verifies against backend', () async {
      var calls = 0;
      final client = ApiClient(config: config);
      client.setHttpClientAdapter(
        _MockAdapter((options) async {
          calls++;
          final body = options.data as Map<String, dynamic>;
          if (body['otp'] == '123456') {
            return _json({
              'message': 'Email verified. You can now log in if your account is approved.',
            }, 200);
          }
          return _json({
            'message': 'The registration code is invalid or expired.',
          }, 400);
        }),
      );

      final controller = RegistrationOtpController(
        repository: AuthRepository(apiClient: client),
        startInitialCooldown: false,
      );

      // Invalid format does not hit backend.
      expect(await controller.verifyOtp(email: 'a@b.com', otp: '12ab'), isFalse);
      expect(calls, 0);

      // Incorrect OTP fails.
      expect(await controller.verifyOtp(email: 'a@b.com', otp: '000000'), isFalse);
      expect(calls, 1);
      expect(controller.state.status, RegistrationOtpStatus.failed);

      // Valid OTP succeeds.
      expect(await controller.verifyOtp(email: 'a@b.com', otp: '123456'), isTrue);
      expect(controller.state.status, RegistrationOtpStatus.verified);
      controller.dispose();
    });

    test('enforces 60s resend cooldown with deterministic timer, prevents duplicates, and disposes timer', () async {
      final timers = <_FakeTimer>[];
      var resendCalls = 0;
      var return429 = false;

      final client = ApiClient(config: config);
      client.setHttpClientAdapter(
        _MockAdapter((options) async {
          resendCalls++;
          if (return429) {
            return _json(
              {'message': 'Too many requests.'},
              429,
              headers: {'retry-after': ['45']},
            );
          }
          return _json({
            'message': 'If the address is eligible, a registration code will be sent.',
          }, 202);
        }),
      );

      final controller = RegistrationOtpController(
        repository: AuthRepository(apiClient: client),
        cooldownSeconds: 60,
        timerFactory: (_, cb) {
          final t = _FakeTimer(cb);
          timers.add(t);
          return t;
        },
      );

      expect(controller.state.secondsRemaining, 60);
      expect(controller.state.canResend, isFalse);
      expect(await controller.resendOtp(email: 'a@b.com'), isFalse);
      expect(resendCalls, 0);

      // Advance 60 deterministic ticks.
      for (var i = 0; i < 60; i++) {
        timers.last.fire();
      }
      expect(controller.state.secondsRemaining, 0);
      expect(controller.state.canResend, isTrue);

      // Successful resend restarts 60s cooldown.
      expect(await controller.resendOtp(email: 'a@b.com'), isTrue);
      expect(resendCalls, 1);
      expect(controller.state.secondsRemaining, 60);

      // Expire again and test 429 rate limit handling.
      for (var i = 0; i < 60; i++) {
        timers.last.fire();
      }
      return429 = true;
      expect(await controller.resendOtp(email: 'a@b.com'), isFalse);
      expect(controller.state.secondsRemaining, 60);

      controller.dispose();
      expect(timers.last.cancelled, isTrue);
    });
  });
}
