import 'dart:io';

import 'package:dio/dio.dart';

/// Base exception for all network, API, and storage errors surfaced to ARAN layers.
///
/// User-facing [message] values are sanitized and never expose raw stack traces,
/// internal hostnames, connection strings, or credentials.
sealed class AppException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, List<String>> fieldErrors;

  const AppException({
    required this.message,
    this.statusCode,
    this.code,
    this.fieldErrors = const {},
  });

  @override
  String toString() => '$runtimeType(statusCode: $statusCode, message: $message)';

  /// Converts a [DioException] into a typed, sanitized [AppException].
  factory AppException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const TimeoutException();
      case DioExceptionType.cancel:
        return const RequestCancelledException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badCertificate:
        return const NetworkException(
          message:
              'Secure connection could not be verified. Please check your trusted certificate configuration.',
        );
      case DioExceptionType.badResponse:
        final response = error.response;
        if (response == null) {
          return const MalformedResponseException();
        }
        return AppException.fromHttpResponse(
          statusCode: response.statusCode,
          data: response.data,
        );
      case DioExceptionType.unknown:
        if (error.error is SocketException) {
          return const NetworkException();
        }
        return const NetworkException(
          message: 'Unable to reach the server. Please check your connection and try again.',
        );
    }
  }

  /// Parses an HTTP error response into a typed [AppException].
  ///
  /// Handles ASP.NET `ValidationProblemDetails`, `ProblemDetails`,
  /// `{"message": "..."}` payloads, empty bodies, and non-JSON payloads.
  factory AppException.fromHttpResponse({
    required int? statusCode,
    dynamic data,
  }) {
    final parsed = _ParsedErrorBody.parse(data);

    switch (statusCode) {
      case 400:
        return ValidationException(
          message: parsed.message ??
              'Please check the entered details and try again.',
          fieldErrors: parsed.fieldErrors,
        );
      case 401:
        return UnauthorizedException(
          message: parsed.message ??
              'Authentication is required or your session has expired.',
        );
      case 403:
        return ForbiddenException(
          message: parsed.message ??
              'You do not have permission to perform this action.',
        );
      case 404:
        return NotFoundException(
          message: parsed.message ?? 'The requested resource was not found.',
        );
      case 409:
        return ConflictException(
          message: parsed.message ??
              'This request conflicts with the current account or resource state.',
        );
      case 429:
        return RateLimitException(
          message: parsed.message ??
              'Too many requests. Please wait a moment and try again.',
        );
      case 503:
        return ServiceUnavailableException(
          message: parsed.message ??
              'The service is temporarily unavailable. Please try again later.',
        );
      default:
        if (statusCode != null && statusCode >= 500) {
          return ServerException(
            statusCode: statusCode,
            message: parsed.message ??
                'Something went wrong on the server. Please try again later.',
          );
        }
        return MalformedResponseException(
          statusCode: statusCode,
          message: parsed.message ??
              'Unexpected response received from the server.',
        );
    }
  }
}

final class NetworkException extends AppException {
  const NetworkException({
    super.message =
        'Unable to connect to the server. Please check your network connection.',
  }) : super(code: 'network_error');
}

final class TimeoutException extends AppException {
  const TimeoutException({
    super.message = 'The request timed out. Please try again.',
  }) : super(code: 'timeout');
}

final class RequestCancelledException extends AppException {
  const RequestCancelledException({
    super.message = 'The request was cancelled.',
  }) : super(code: 'cancelled');
}

final class ValidationException extends AppException {
  const ValidationException({
    required super.message,
    super.fieldErrors = const {},
  }) : super(statusCode: 400, code: 'validation_error');
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException({
    required super.message,
  }) : super(statusCode: 401, code: 'unauthorized');
}

final class ForbiddenException extends AppException {
  const ForbiddenException({
    required super.message,
  }) : super(statusCode: 403, code: 'forbidden');
}

final class NotFoundException extends AppException {
  const NotFoundException({
    required super.message,
  }) : super(statusCode: 404, code: 'not_found');
}

final class ConflictException extends AppException {
  const ConflictException({
    required super.message,
  }) : super(statusCode: 409, code: 'conflict');
}

final class RateLimitException extends AppException {
  const RateLimitException({
    required super.message,
  }) : super(statusCode: 429, code: 'rate_limited');
}

final class ServerException extends AppException {
  const ServerException({
    super.statusCode = 500,
    required super.message,
  }) : super(code: 'server_error');
}

final class ServiceUnavailableException extends AppException {
  const ServiceUnavailableException({
    required super.message,
  }) : super(statusCode: 503, code: 'service_unavailable');
}

final class MalformedResponseException extends AppException {
  const MalformedResponseException({
    super.statusCode,
    super.message = 'Received an unexpected or malformed response from the server.',
  }) : super(code: 'malformed_response');
}

class _ParsedErrorBody {
  final String? message;
  final Map<String, List<String>> fieldErrors;

  const _ParsedErrorBody({
    this.message,
    this.fieldErrors = const {},
  });

  static _ParsedErrorBody parse(dynamic data) {
    if (data == null) {
      return const _ParsedErrorBody();
    }

    if (data is String) {
      // Non-JSON error bodies (e.g. HTML proxy pages or empty strings) must
      // not leak raw markup or stack details to users.
      return const _ParsedErrorBody();
    }

    if (data is! Map) {
      return const _ParsedErrorBody();
    }

    final map = data.map((k, v) => MapEntry(k.toString(), v));
    final fieldErrors = <String, List<String>>{};

    final rawErrors = map['errors'];
    if (rawErrors is Map) {
      for (final entry in rawErrors.entries) {
        final fieldKey = _normalizeFieldKey(entry.key.toString());
        final rawMessages = entry.value;
        if (rawMessages is List) {
          final messages = rawMessages
              .map((item) => item?.toString().trim() ?? '')
              .where((item) => item.isNotEmpty)
              .toList(growable: false);
          if (messages.isNotEmpty) {
            fieldErrors[fieldKey] = messages;
          }
        } else if (rawMessages is String && rawMessages.trim().isNotEmpty) {
          fieldErrors[fieldKey] = [rawMessages.trim()];
        }
      }
    }

    String? message;
    final directMessage = _cleanText(map['message']);
    final detail = _cleanText(map['detail']);
    final title = _cleanText(map['title']);

    if (directMessage != null) {
      message = directMessage;
    } else if (fieldErrors.isNotEmpty) {
      message = fieldErrors.values.first.first;
    } else if (detail != null) {
      message = detail;
    } else if (title != null &&
        title != 'One or more validation errors occurred.') {
      message = title;
    }

    return _ParsedErrorBody(
      message: message,
      fieldErrors: Map.unmodifiable(fieldErrors),
    );
  }

  static String _normalizeFieldKey(String key) {
    if (key.isEmpty) return key;
    return key[0].toLowerCase() + key.substring(1);
  }

  static String? _cleanText(dynamic raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    // Guard against accidental HTML or overly long internal traces.
    if (trimmed.startsWith('<') || trimmed.length > 500) {
      return null;
    }
    return trimmed;
  }
}
