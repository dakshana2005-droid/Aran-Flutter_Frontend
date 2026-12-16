import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/core/errors/app_exception.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/nearfix/feedback/models/booking_rating.dart';
import 'package:aran/modules/nearfix/feedback/services/booking_rating_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Handler =
    ResponseBody Function(RequestOptions options, Object? jsonBody);

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

  final _Handler handler;
  final requests = <RequestOptions>[];
  final bodies = <Object?>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    Object? body;
    if (requestStream != null) {
      final raw = utf8.decode(await requestStream.expand((c) => c).toList());
      body = raw.isEmpty ? null : jsonDecode(raw);
    }
    bodies.add(body);
    return handler(options, body);
  }
}

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, Object?> _job(
  String bookingId, {
  String jobId = 'job-other',
  String status = 'Completed',
}) => {'jobId': jobId, 'bookingId': bookingId, 'status': status};

Map<String, Object?> _ratingView({
  String ratingId = 'rating-1',
  String jobId = 'job-1',
  String direction = 'CustomerToProvider',
  int stars = 4,
  String? reviewText = 'Great work',
  bool own = true,
  String? publishedAtUtc,
}) => {
  'ratingId': ratingId,
  'jobId': jobId,
  'direction': direction,
  'stars': stars,
  'reviewText': reviewText,
  'submittedAtUtc': '2026-12-13T10:00:00Z',
  'publishedAtUtc': publishedAtUtc,
  'moderationStatus': 'Clear',
  'isOwnRating': own,
};

void main() {
  late AppConfig config;

  setUp(() {
    config = AppConfig.resolve(
      environment: AppEnvironment.development,
      apiBaseUrlOverride: 'https://localhost:7193',
    );
  });

  (BookingRatingService, _RecordingAdapter) build(_Handler handler) {
    final client = ApiClient(
      config: config,
      accessTokenProvider: () => 'test-token',
    );
    final adapter = _RecordingAdapter(handler);
    client.setHttpClientAdapter(adapter);
    return (BookingRatingService(client), adapter);
  }

  group('BookingRatingScale', () {
    test('describes each star rating', () {
      expect(
        [for (var stars = 1; stars <= 5; stars++) BookingRatingScale.describe(stars)],
        ['Very Poor', 'Poor', 'Average', 'Good', 'Excellent'],
      );
      expect(BookingRatingScale.describe(0), isNull);
      expect(BookingRatingScale.describe(6), isNull);
      expect(BookingRatingScale.isValid(0), isFalse);
      expect(BookingRatingScale.isValid(1), isTrue);
      expect(BookingRatingScale.isValid(5), isTrue);
      expect(BookingRatingScale.isValid(6), isFalse);
    });
  });

  group('SubmittedBookingRating.tryParse', () {
    test('reads a server RatingView', () {
      final rating = SubmittedBookingRating.tryParse(_ratingView())!;
      expect(rating.ratingId, 'rating-1');
      expect(rating.jobId, 'job-1');
      expect(rating.stars, 4);
      expect(rating.reviewText, 'Great work');
      expect(rating.isOwnRating, isTrue);
      expect(rating.isCustomerToProvider, isTrue);
      expect(rating.isPublished, isFalse);
      expect(rating.submittedAt, isNotNull);
    });

    test('rejects payloads that do not prove a saved rating', () {
      expect(SubmittedBookingRating.tryParse(null), isNull);
      expect(SubmittedBookingRating.tryParse(const <String, dynamic>{}), isNull);
      expect(SubmittedBookingRating.tryParse(_ratingView(ratingId: '')), isNull);
      expect(SubmittedBookingRating.tryParse(_ratingView(stars: 0)), isNull);
      expect(SubmittedBookingRating.tryParse(_ratingView(stars: 6)), isNull);
      expect(SubmittedBookingRating.tryParse('not a map'), isNull);
    });
  });

  group('BookingRatingService', () {
    const bookingId = 'b7a0c1d2-0000-4000-8000-000000000001';

    test('finds the completed job of a booking across pages', () async {
      final (service, adapter) = build((options, _) {
        final page = options.uri.queryParameters['page'];
        if (page == '1') {
          return _json({
            'items': [
              for (var i = 0; i < BookingRatingService.jobPageSize; i++)
                _job('other-booking-$i'),
            ],
            'page': 1,
            'pageSize': 100,
          });
        }
        return _json({
          'items': [
            _job('another'),
            _job(bookingId.toUpperCase(), jobId: 'job-77'),
          ],
          'page': 2,
          'pageSize': 100,
        });
      });

      expect(await service.findCompletedJobId(bookingId), 'job-77');
      expect(adapter.requests, hasLength(2));
      for (final (index, request) in adapter.requests.indexed) {
        expect(request.method, 'GET');
        expect(request.uri.path, '/api/nearfix/jobs');
        expect(request.uri.queryParameters, {
          'status': 'Completed',
          'page': '${index + 1}',
          'pageSize': '100',
        });
        expect(request.headers['Authorization'], 'Bearer test-token');
      }
    });

    test('returns null when the booking has no completed job', () async {
      final (service, adapter) = build(
        (_, _) => _json({
          'items': [
            _job('another'),
            _job(bookingId, jobId: 'job-disputed', status: 'Disputed'),
          ],
          'page': 1,
          'pageSize': 100,
        }),
      );

      expect(await service.findCompletedJobId(bookingId), isNull);
      expect(adapter.requests, hasLength(1));
      expect(await service.findCompletedJobId('  '), isNull);
      expect(adapter.requests, hasLength(1));
    });

    test('submits stars and trimmed review text, returning the server copy', () async {
      final (service, adapter) = build(
        (_, body) => _json(
          _ratingView(
            stars: (body! as Map)['stars'] as int,
            reviewText: (body as Map)['reviewText'] as String?,
          ),
        ),
      );

      final saved = await service.submitRating(
        'job-1',
        stars: 4,
        reviewText: '  Great work  ',
      );

      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.uri.path, '/api/nearfix/jobs/job-1/reviews');
      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer test-token',
      );
      expect(adapter.bodies.single, {'stars': 4, 'reviewText': 'Great work'});
      expect(saved.ratingId, 'rating-1');
      expect(saved.stars, 4);
      expect(saved.reviewText, 'Great work');
    });

    test('omits an empty optional review', () async {
      final (service, adapter) = build(
        (_, _) => _json(_ratingView(stars: 5, reviewText: null)),
      );

      await service.submitRating('job-1', stars: 5, reviewText: '   ');

      expect(adapter.bodies.single, {'stars': 5});
    });

    test('never reports success without server confirmation', () async {
      final (emptyService, _) = build((_, _) => _json(const <String, Object>{}));
      await expectLater(
        emptyService.submitRating('job-1', stars: 3),
        throwsA(isA<MalformedResponseException>()),
      );

      final (mismatchService, _) = build((_, _) => _json(_ratingView(stars: 2)));
      await expectLater(
        mismatchService.submitRating('job-1', stars: 3),
        throwsA(isA<MalformedResponseException>()),
      );

      final (otherJobService, _) = build(
        (_, _) => _json(_ratingView(jobId: 'job-2', stars: 3)),
      );
      await expectLater(
        otherJobService.submitRating('job-1', stars: 3),
        throwsA(isA<MalformedResponseException>()),
      );
    });

    test('surfaces a duplicate review rejected by the server', () async {
      final (service, _) = build(
        (_, _) => _json({
          'status': 409,
          'title': 'Job conflict.',
          'detail': 'A rating was already submitted for this job and direction.',
        }, 409),
      );

      await expectLater(
        service.submitRating('job-1', stars: 5),
        throwsA(
          isA<ConflictException>().having(
            (error) => error.message,
            'message',
            contains('already submitted'),
          ),
        ),
      );
    });

    test('rejects an out-of-range rating without calling the server', () async {
      final (service, adapter) = build((_, _) => _json(_ratingView()));

      for (final stars in [0, 6, -1]) {
        await expectLater(
          service.submitRating('job-1', stars: stars),
          throwsA(isA<ValidationException>()),
        );
      }
      expect(adapter.requests, isEmpty);
    });

    test('finds only the customer\'s own customer-to-provider review', () async {
      final (service, adapter) = build(
        (_, _) => _json([
          _ratingView(
            ratingId: 'provider-rating',
            direction: 'ProviderToCustomer',
            own: false,
            stars: 2,
          ),
          _ratingView(ratingId: 'mine', stars: 5),
        ]),
      );

      final own = await service.findOwnRating('job-1');
      expect(own!.ratingId, 'mine');
      expect(own.stars, 5);
      expect(adapter.requests.single.uri.path, '/api/nearfix/jobs/job-1/reviews');

      final (noneService, _) = build(
        (_, _) => _json([
          _ratingView(direction: 'ProviderToCustomer', own: false),
        ]),
      );
      expect(await noneService.findOwnRating('job-1'), isNull);
    });
  });
}
