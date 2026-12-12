import 'package:flutter/foundation.dart';

/// Supported runtime environments for the ARAN Flutter client.
enum AppEnvironment {
  development,
  staging,
  production;

  static AppEnvironment fromName(String raw) {
    final normalized = raw.trim().toLowerCase();
    switch (normalized) {
      case 'prod':
      case 'production':
        return AppEnvironment.production;
      case 'stage':
      case 'staging':
        return AppEnvironment.staging;
      case 'dev':
      case 'development':
      case '':
        return AppEnvironment.development;
      default:
        throw FormatException(
          'Unsupported APP_ENV "$raw". Expected development, staging, or production.',
        );
    }
  }
}

/// Central application network and environment configuration for ARAN.
///
/// Reads `API_BASE_URL` and `APP_ENV` from compile-time `--dart-define`
/// values, normalizes the `/api` prefix without duplication, and validates
/// that non-development environments use an explicit, valid HTTPS origin.
class AppConfig {
  /// Default local ASP.NET Core HTTPS origin from `launchSettings.json`.
  static const String devHttpsOrigin = 'https://localhost:7193';

  /// Local ASP.NET Core HTTP origin reference (subject to HTTPS redirection).
  static const String devHttpReferenceOrigin = 'http://localhost:5226';

  /// Default Android emulator host-loopback HTTPS origin.
  static const String androidEmulatorHttpsOrigin = 'https://10.0.2.2:7193';

  /// Deployed team backend on Render. Used whenever no `API_BASE_URL`
  /// dart-define is given, so a fresh clone works with plain `flutter run`.
  /// Pass `--dart-define=API_BASE_URL=https://localhost:7193` for a local API.
  static const String hostedOrigin = 'https://olympus-backend-0vcq.onrender.com';

  /// Shared API route prefix used by the ARAN backend.
  static const String apiPrefix = '/api';

  static const Duration defaultConnectTimeout = Duration(seconds: 15);
  static const Duration defaultSendTimeout = Duration(seconds: 15);
  static const Duration defaultReceiveTimeout = Duration(seconds: 20);

  final AppEnvironment environment;

  /// Normalized origin URI (scheme, host, optional port, optional base path,
  /// without trailing slash or duplicated `/api`).
  final Uri originUri;

  /// Normalized API base URI ending with `/api` (no trailing slash).
  final Uri apiBaseUri;

  final Duration connectTimeout;
  final Duration sendTimeout;
  final Duration receiveTimeout;
  final bool enableSanitizedHttpLogging;

  const AppConfig._({
    required this.environment,
    required this.originUri,
    required this.apiBaseUri,
    required this.connectTimeout,
    required this.sendTimeout,
    required this.receiveTimeout,
    required this.enableSanitizedHttpLogging,
  });

  /// Creates an [AppConfig] from `--dart-define` environment values.
  factory AppConfig.fromEnvironment({
    TargetPlatform? platformOverride,
    bool? isWebOverride,
  }) {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: '');
    const rawBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');

    final env = rawEnv.isNotEmpty
        ? AppEnvironment.fromName(rawEnv)
        : (kReleaseMode
              ? AppEnvironment.production
              : AppEnvironment.development);

    return AppConfig.resolve(
      environment: env,
      apiBaseUrlOverride: rawBaseUrl.isEmpty ? hostedOrigin : rawBaseUrl,
      platformOverride: platformOverride,
      isWebOverride: isWebOverride,
    );
  }

  /// Resolves and validates an [AppConfig] for the given parameters.
  ///
  /// Throws a [FormatException] when [apiBaseUrlOverride] is malformed or when
  /// a non-development environment omits an explicit HTTPS `API_BASE_URL`.
  factory AppConfig.resolve({
    AppEnvironment environment = AppEnvironment.development,
    String? apiBaseUrlOverride,
    TargetPlatform? platformOverride,
    bool? isWebOverride,
    Duration connectTimeout = defaultConnectTimeout,
    Duration sendTimeout = defaultSendTimeout,
    Duration receiveTimeout = defaultReceiveTimeout,
    bool? enableSanitizedHttpLogging,
  }) {
    final bool isWeb = isWebOverride ?? kIsWeb;
    final TargetPlatform platform = platformOverride ?? defaultTargetPlatform;

    final String rawUrl;
    final trimmedOverride = apiBaseUrlOverride?.trim() ?? '';
    if (trimmedOverride.isNotEmpty) {
      rawUrl = trimmedOverride;
    } else if (environment == AppEnvironment.development) {
      rawUrl = (!isWeb && platform == TargetPlatform.android)
          ? androidEmulatorHttpsOrigin
          : devHttpsOrigin;
    } else {
      throw const FormatException(
        'API_BASE_URL must be explicitly provided for staging and production builds.',
      );
    }

    final parsed = _parseAndValidateUri(rawUrl, environment: environment);
    final normalizedOrigin = _stripTrailingApiAndSlash(parsed);
    final apiBasePath = normalizedOrigin.path.isEmpty
        ? apiPrefix
        : '${normalizedOrigin.path}$apiPrefix';
    final apiBaseUri = normalizedOrigin.replace(path: apiBasePath);

    return AppConfig._(
      environment: environment,
      originUri: normalizedOrigin,
      apiBaseUri: apiBaseUri,
      connectTimeout: connectTimeout,
      sendTimeout: sendTimeout,
      receiveTimeout: receiveTimeout,
      enableSanitizedHttpLogging:
          enableSanitizedHttpLogging ??
          (kDebugMode && environment == AppEnvironment.development),
    );
  }

  /// String form of [apiBaseUri] without trailing slash (e.g. `https://localhost:7193/api`).
  String get apiBaseUrl => apiBaseUri.toString();

  /// String form of [originUri] without trailing slash (e.g. `https://localhost:7193`).
  String get originUrl => originUri.toString();

  bool get isDevelopment => environment == AppEnvironment.development;
  bool get isProduction => environment == AppEnvironment.production;

  /// Resolves an endpoint path relative to `/api`, stripping any redundant
  /// leading `/api` or `/` so `/api/api/...` never occurs.
  String resolveEndpointPath(String path) {
    var normalized = path.trim();
    if (normalized.isEmpty || normalized == '/') {
      return '';
    }
    if (!normalized.startsWith('/')) {
      normalized = '/$normalized';
    }
    if (normalized == apiPrefix) {
      return '';
    }
    if (normalized.startsWith('$apiPrefix/')) {
      normalized = normalized.substring(apiPrefix.length);
    }
    return normalized;
  }

  /// Builds the full [Uri] for an API endpoint path (e.g. `/auth/login` or `/api/auth/login`).
  Uri endpointUri(String path, {Map<String, dynamic>? queryParameters}) {
    final relativePath = resolveEndpointPath(path);
    final fullPath = '${apiBaseUri.path}$relativePath';
    return apiBaseUri.replace(
      path: fullPath,
      queryParameters: queryParameters?.map(
        (key, value) => MapEntry(key, value?.toString()),
      ),
    );
  }

  static Uri _parseAndValidateUri(
    String rawUrl, {
    required AppEnvironment environment,
  }) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null ||
        !uri.hasScheme ||
        !uri.hasAuthority ||
        uri.host.trim().isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw FormatException('Invalid API_BASE_URL "$rawUrl".');
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') {
      throw FormatException(
        'API_BASE_URL must use http or https scheme: "$rawUrl".',
      );
    }

    if (environment != AppEnvironment.development && scheme != 'https') {
      throw FormatException(
        'API_BASE_URL must use HTTPS in ${environment.name} environments.',
      );
    }

    if (environment == AppEnvironment.production &&
        (uri.host == 'localhost' ||
            uri.host == '127.0.0.1' ||
            uri.host == '10.0.2.2')) {
      throw FormatException(
        'Production API_BASE_URL cannot target a local loopback address ("${uri.host}").',
      );
    }

    return uri.replace(scheme: scheme);
  }

  static Uri _stripTrailingApiAndSlash(Uri uri) {
    var path = uri.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (path == apiPrefix) {
      path = '';
    } else if (path.endsWith(apiPrefix)) {
      path = path.substring(0, path.length - apiPrefix.length);
    }
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return uri.replace(path: path);
  }
}
