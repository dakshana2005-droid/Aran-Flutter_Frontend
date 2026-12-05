import 'dart:async';

import 'package:dio/dio.dart';

import '../../app/config/app_config.dart';
import '../errors/app_exception.dart';

/// Provides the current transient in-memory access token, if any.
typedef AccessTokenProvider = FutureOr<String?> Function();

/// Attempts to refresh the mobile session using a single-flight lock.
///
/// Must return the new access token if refresh succeeded, or `null` if the
/// session is invalid/expired and local credentials were cleared.
typedef TokenRefreshCallback = Future<String?> Function();

/// Callback invoked when refresh fails or a session is irreversibly invalid.
typedef SessionInvalidatedCallback = FutureOr<void> Function();

/// Sanitized log sink used for development diagnostics (never logs secrets).
typedef ApiLogSink = void Function(String message);

/// Typed HTTP response wrapper returned by [ApiClient].
class ApiResponse<T> {
  final int statusCode;
  final T? data;
  final Map<String, List<String>> headers;

  const ApiResponse({
    required this.statusCode,
    required this.data,
    this.headers = const {},
  });

  bool get isEmpty => statusCode == 204 || data == null;
}

/// Shared Dio-based HTTP client for the ARAN backend.
///
/// Features:
/// - Configurable [AppConfig] with `/api` prefix normalization.
/// - JSON content negotiation and HTTP 204 empty-response support.
/// - Optional Bearer authorization via [AccessTokenProvider].
/// - Single-flight refresh coordination via [TokenRefreshCallback], preventing
///   concurrent refresh calls and infinite retry loops.
/// - Never refreshes on login, registration, OTP, password recovery, or refresh
///   endpoints.
/// - Sanitized development logging (never logs passwords, OTPs, tokens, or
///   `Authorization` headers).
class ApiClient {
  static const String _retriedExtraKey = '_aran_auth_retried';
  static const String _requiresAuthExtraKey = '_aran_requires_auth';

  static const Set<String> _nonRefreshableAuthPaths = {
    '/auth/login',
    '/auth/register',
    '/auth/register/verify-otp',
    '/auth/register/resend-otp',
    '/auth/otp/request',
    '/auth/otp/verify',
    '/auth/forgot-password',
    '/auth/forgot-password/resend-otp',
    '/auth/forgot-password/verify-otp',
    '/auth/reset-password',
    '/auth/refresh',
    '/auth/admin/refresh',
    '/auth/logout',
  };

  final AppConfig config;
  final Dio _dio;
  final AccessTokenProvider? _accessTokenProvider;
  final TokenRefreshCallback? _onRefreshToken;
  final SessionInvalidatedCallback? _onSessionInvalidated;
  final ApiLogSink? _logSink;

  Future<String?>? _inFlightRefresh;

  ApiClient({
    required this.config,
    Dio? dio,
    this._accessTokenProvider,
    this._onRefreshToken,
    this._onSessionInvalidated,
    this._logSink,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: config.apiBaseUrl,
               connectTimeout: config.connectTimeout,
               sendTimeout: config.sendTimeout,
               receiveTimeout: config.receiveTimeout,
               headers: const {
                 'Accept': 'application/json',
                 'Content-Type': 'application/json',
               },
             ),
           ) {
    _dio.options.baseUrl = config.apiBaseUrl;
    _dio.options.connectTimeout = config.connectTimeout;
    _dio.options.sendTimeout = config.sendTimeout;
    _dio.options.receiveTimeout = config.receiveTimeout;
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _handleRequest,
        onResponse: _handleResponse,
        onError: _handleError,
      ),
    );
  }

  /// Exposes the underlying [Dio] adapter slot for unit testing only.
  @visibleForTesting
  void setHttpClientAdapter(HttpClientAdapter adapter) {
    _dio.httpClientAdapter = adapter;
  }

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = false,
    CancelToken? cancelToken,
    T Function(dynamic json)? decoder,
  }) {
    return _send<T>(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      cancelToken: cancelToken,
      decoder: decoder,
    );
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = false,
    CancelToken? cancelToken,
    T Function(dynamic json)? decoder,
  }) {
    return _send<T>(
      method: 'POST',
      path: path,
      data: data,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      cancelToken: cancelToken,
      decoder: decoder,
    );
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    CancelToken? cancelToken,
    T Function(dynamic json)? decoder,
  }) {
    return _send<T>(
      method: 'PUT',
      path: path,
      data: data,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      cancelToken: cancelToken,
      decoder: decoder,
    );
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    CancelToken? cancelToken,
    T Function(dynamic json)? decoder,
  }) {
    return _send<T>(
      method: 'PATCH',
      path: path,
      data: data,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      cancelToken: cancelToken,
      decoder: decoder,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    CancelToken? cancelToken,
    T Function(dynamic json)? decoder,
  }) {
    return _send<T>(
      method: 'DELETE',
      path: path,
      data: data,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      cancelToken: cancelToken,
      decoder: decoder,
    );
  }

  Future<ApiResponse<T>> _send<T>({
    required String method,
    required String path,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    required bool requiresAuth,
    CancelToken? cancelToken,
    T Function(dynamic json)? decoder,
  }) async {
    final normalizedPath = config.resolveEndpointPath(path);
    final options = Options(
      method: method,
      contentType: data is FormData ? Headers.multipartFormDataContentType : null,
      headers: <String, dynamic>{
        'Accept': 'application/json',
        if (data != null && data is! FormData) 'Content-Type': 'application/json',
        if (_isAuthEndpoint(normalizedPath) || requiresAuth)
          'Cache-Control': 'no-store',
        ...?headers,
      },
      extra: <String, dynamic>{
        _requiresAuthExtraKey: requiresAuth,
      },
    );

    try {
      final response = await _dio.request<dynamic>(
        normalizedPath,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

      final statusCode = response.statusCode ?? 200;
      if (statusCode == 204 ||
          response.data == null ||
          (response.data is String && (response.data as String).isEmpty)) {
        return ApiResponse<T>(
          statusCode: statusCode,
          data: null,
          headers: response.headers.map,
        );
      }

      final decoded = decoder != null
          ? decoder(response.data)
          : response.data as T;

      return ApiResponse<T>(
        statusCode: statusCode,
        data: decoded,
        headers: response.headers.map,
      );
    } on DioException catch (error) {
      if (error.error is AppException) {
        throw error.error! as AppException;
      }
      throw AppException.fromDioException(error);
    } on TypeError {
      throw const MalformedResponseException();
    }
  }

  Future<void> _handleRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final requiresAuth = options.extra[_requiresAuthExtraKey] == true;
    if (requiresAuth && _accessTokenProvider != null) {
      final token = await _accessTokenProvider();
      if (token != null && token.trim().isNotEmpty) {
        options.headers['Authorization'] = 'Bearer ${token.trim()}';
      } else {
        options.headers.remove('Authorization');
      }
    } else {
      options.headers.remove('Authorization');
    }

    _log('-> ${options.method} ${options.path}');
    handler.next(options);
  }

  void _handleResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log(
      '<- ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.path}',
    );
    handler.next(response);
  }

  Future<void> _handleError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final options = err.requestOptions;
    _log('<- ERR ${statusCode ?? err.type.name} ${options.method} ${options.path}');

    if (_shouldAttemptRefresh(err)) {
      final refreshedToken = await _coordinateSingleFlightRefresh();
      if (refreshedToken != null && refreshedToken.trim().isNotEmpty) {
        try {
          final retryOptions = options.copyWith(
            headers: <String, dynamic>{
              ...options.headers,
              'Authorization': 'Bearer ${refreshedToken.trim()}',
            },
            extra: <String, dynamic>{
              ...options.extra,
              _retriedExtraKey: true,
            },
          );
          final retryResponse = await _dio.fetch<dynamic>(retryOptions);
          handler.resolve(retryResponse);
          return;
        } on DioException catch (retryError) {
          handler.reject(retryError);
          return;
        }
      }
      if (_onSessionInvalidated != null) {
        await _onSessionInvalidated();
      }
    }

    handler.next(err);
  }

  bool _shouldAttemptRefresh(DioException err) {
    if (_onRefreshToken == null) return false;
    if (err.response?.statusCode != 401) return false;
    final options = err.requestOptions;
    if (options.extra[_requiresAuthExtraKey] != true) return false;
    if (options.extra[_retriedExtraKey] == true) return false;

    final normalizedPath = config.resolveEndpointPath(options.path);
    if (_nonRefreshableAuthPaths.contains(normalizedPath)) {
      return false;
    }
    return true;
  }

  /// Serializes concurrent refresh attempts so only one refresh request runs at
  /// a time, preventing rotating-token replay revocation.
  Future<String?> _coordinateSingleFlightRefresh() async {
    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }

    final future = _onRefreshToken!.call();
    _inFlightRefresh = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    }
  }

  bool _isAuthEndpoint(String normalizedPath) =>
      normalizedPath == '/auth' || normalizedPath.startsWith('/auth/');

  void _log(String message) {
    if (!config.enableSanitizedHttpLogging || _logSink == null) {
      return;
    }
    _logSink(message);
  }
}

/// Visible for testing annotation substitute without extra imports.
const visibleForTesting = _VisibleForTesting();

class _VisibleForTesting {
  const _VisibleForTesting();
}
