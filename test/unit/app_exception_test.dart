import 'dart:io';

import 'package:aran/core/errors/app_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppException', () {
    test('parses ASP.NET ValidationProblemDetails on 400', () {
      final exception = AppException.fromHttpResponse(
        statusCode: 400,
        data: {
          'title': 'One or more validation errors occurred.',
          'status': 400,
          'errors': {
            'NewPassword': ['The NewPassword field must be at least 12 characters.'],
            'Email': ['The Email field is not a valid e-mail address.'],
          },
        },
      );

      expect(exception, isA<ValidationException>());
      expect(exception.statusCode, 400);
      expect(
        exception.message,
        'The NewPassword field must be at least 12 characters.',
      );
      expect(exception.fieldErrors['newPassword'], [
        'The NewPassword field must be at least 12 characters.',
      ]);
      expect(exception.fieldErrors['email'], [
        'The Email field is not a valid e-mail address.',
      ]);
    });

    test('parses ASP.NET ProblemDetails on 409', () {
      final exception = AppException.fromHttpResponse(
        statusCode: 409,
        data: {
          'title': 'A pending application already exists for this role.',
          'status': 409,
        },
      );

      expect(exception, isA<ConflictException>());
      expect(exception.statusCode, 409);
      expect(
        exception.message,
        'A pending application already exists for this role.',
      );
    });

    test('parses JSON message payloads across status codes', () {
      expect(
        AppException.fromHttpResponse(
          statusCode: 401,
          data: {'message': 'Invalid email or password.'},
        ),
        isA<UnauthorizedException>().having(
          (e) => e.message,
          'message',
          'Invalid email or password.',
        ),
      );

      expect(
        AppException.fromHttpResponse(
          statusCode: 429,
          data: {'message': 'Too many OTP requests. Try again later.'},
        ),
        isA<RateLimitException>().having(
          (e) => e.message,
          'message',
          'Too many OTP requests. Try again later.',
        ),
      );

      expect(
        AppException.fromHttpResponse(
          statusCode: 503,
          data: {'message': 'Token refresh is temporarily unavailable.'},
        ),
        isA<ServiceUnavailableException>().having(
          (e) => e.message,
          'message',
          'Token refresh is temporarily unavailable.',
        ),
      );
    });

    test('handles empty and non-JSON error responses safely without leaking markup', () {
      final empty401 = AppException.fromHttpResponse(statusCode: 401, data: null);
      expect(empty401, isA<UnauthorizedException>());
      expect(empty401.message, isNotEmpty);

      final html500 = AppException.fromHttpResponse(
        statusCode: 500,
        data: '<html><body>Internal Server Stack Trace</body></html>',
      );
      expect(html500, isA<ServerException>());
      expect(html500.message, isNot(contains('Stack Trace')));
      expect(html500.message, isNot(contains('<html>')));

      final forbidden = AppException.fromHttpResponse(statusCode: 403, data: '');
      expect(forbidden, isA<ForbiddenException>());

      final notFound = AppException.fromHttpResponse(statusCode: 404, data: null);
      expect(notFound, isA<NotFoundException>());
    });

    test('maps Dio timeout, connectivity, cancellation, and socket errors', () {
      final req = RequestOptions(path: '/auth/login');

      expect(
        AppException.fromDioException(
          DioException(
            requestOptions: req,
            type: DioExceptionType.connectionTimeout,
          ),
        ),
        isA<TimeoutException>(),
      );
      expect(
        AppException.fromDioException(
          DioException(
            requestOptions: req,
            type: DioExceptionType.receiveTimeout,
          ),
        ),
        isA<TimeoutException>(),
      );
      expect(
        AppException.fromDioException(
          DioException(
            requestOptions: req,
            type: DioExceptionType.connectionError,
          ),
        ),
        isA<NetworkException>(),
      );
      expect(
        AppException.fromDioException(
          DioException(
            requestOptions: req,
            type: DioExceptionType.cancel,
          ),
        ),
        isA<RequestCancelledException>(),
      );
      expect(
        AppException.fromDioException(
          DioException(
            requestOptions: req,
            type: DioExceptionType.unknown,
            error: const SocketException('Network unreachable'),
          ),
        ),
        isA<NetworkException>(),
      );
    });
  });
}
