import 'package:aran/app/config/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig', () {
    test('uses HTTPS localhost origin by default in development on web/desktop', () {
      final config = AppConfig.resolve(
        environment: AppEnvironment.development,
        isWebOverride: true,
      );

      expect(config.originUrl, 'https://localhost:7193');
      expect(config.apiBaseUrl, 'https://localhost:7193/api');
      expect(config.connectTimeout, AppConfig.defaultConnectTimeout);
      expect(config.sendTimeout, AppConfig.defaultSendTimeout);
      expect(config.receiveTimeout, AppConfig.defaultReceiveTimeout);
    });

    test('uses Android emulator host 10.0.2.2 in development on Android', () {
      final config = AppConfig.resolve(
        environment: AppEnvironment.development,
        platformOverride: TargetPlatform.android,
        isWebOverride: false,
      );

      expect(config.originUrl, 'https://10.0.2.2:7193');
      expect(config.apiBaseUrl, 'https://10.0.2.2:7193/api');
    });

    test('normalizes /api prefix and trailing slashes without duplication', () {
      final withApiAndSlash = AppConfig.resolve(
        environment: AppEnvironment.development,
        apiBaseUrlOverride: 'https://localhost:7193/api/',
      );
      expect(withApiAndSlash.originUrl, 'https://localhost:7193');
      expect(withApiAndSlash.apiBaseUrl, 'https://localhost:7193/api');
      expect(
        withApiAndSlash.endpointUri('/api/auth/login').toString(),
        'https://localhost:7193/api/auth/login',
      );
      expect(
        withApiAndSlash.endpointUri('auth/login').toString(),
        'https://localhost:7193/api/auth/login',
      );
      expect(
        withApiAndSlash.resolveEndpointPath('/api/profiles/me'),
        '/profiles/me',
      );
    });

    test('supports explicit device-specific URL overrides in development', () {
      final lanConfig = AppConfig.resolve(
        environment: AppEnvironment.development,
        apiBaseUrlOverride: 'https://192.168.1.45:7193',
        platformOverride: TargetPlatform.android,
        isWebOverride: false,
      );
      expect(lanConfig.apiBaseUrl, 'https://192.168.1.45:7193/api');

      final httpDevConfig = AppConfig.resolve(
        environment: AppEnvironment.development,
        apiBaseUrlOverride: AppConfig.devHttpReferenceOrigin,
      );
      expect(httpDevConfig.apiBaseUrl, 'http://localhost:5226/api');
    });

    test('rejects missing, non-HTTPS, malformed, or loopback production URLs', () {
      expect(
        () => AppConfig.resolve(environment: AppEnvironment.production),
        throwsFormatException,
      );
      expect(
        () => AppConfig.resolve(
          environment: AppEnvironment.staging,
          apiBaseUrlOverride: 'http://staging.aran.example',
        ),
        throwsFormatException,
      );
      expect(
        () => AppConfig.resolve(
          environment: AppEnvironment.production,
          apiBaseUrlOverride: 'https://localhost:7193',
        ),
        throwsFormatException,
      );
      expect(
        () => AppConfig.resolve(
          environment: AppEnvironment.development,
          apiBaseUrlOverride: 'not-a-valid-url',
        ),
        throwsFormatException,
      );
      expect(
        () => AppConfig.resolve(
          environment: AppEnvironment.production,
          apiBaseUrlOverride: 'https://user:pass@api.aran.example',
        ),
        throwsFormatException,
      );
    });

    test('accepts valid HTTPS URL in production', () {
      final prod = AppConfig.resolve(
        environment: AppEnvironment.production,
        apiBaseUrlOverride: 'https://api.aran.example/v1/api/',
      );
      expect(prod.originUrl, 'https://api.aran.example/v1');
      expect(prod.apiBaseUrl, 'https://api.aran.example/v1/api');
      expect(prod.isProduction, isTrue);
      expect(prod.enableSanitizedHttpLogging, isFalse);
    });
  });
}
