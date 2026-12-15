import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../models/booking_rating.dart';

/// Talks to the existing NearFix rating endpoints for the customer
/// "Rate Your Experience" card.
///
/// Endpoints reused (no new backend API was needed):
/// - `GET  /api/nearfix/jobs?status=Completed` to find the job of a booking.
/// - `GET  /api/nearfix/jobs/{jobId}/reviews` to detect an existing review.
/// - `POST /api/nearfix/jobs/{jobId}/reviews` to save a review.
///
/// The server checks booking ownership, the customer role, the completed job
/// status, the 1 to 5 star range and duplicate reviews; this class never
/// treats a review as saved unless the server confirms it.
class BookingRatingService {
  BookingRatingService(this._apiClient);

  final ApiClient _apiClient;

  static const String jobsPath = '/nearfix/jobs';
  static const String completedJobStatus = 'Completed';

  /// Largest page the jobs endpoint accepts.
  static const int jobPageSize = 100;

  /// Upper bound on pages scanned while looking up a booking's job.
  static const int maxJobPages = 20;

  /// Returns the backend job id for the completed booking [bookingId], or
  /// null when the signed-in customer has no completed job for it.
  Future<String?> findCompletedJobId(
    String bookingId, {
    CancelToken? cancelToken,
  }) async {
    final target = bookingId.trim().toLowerCase();
    if (target.isEmpty) return null;
    for (var page = 1; page <= maxJobPages; page++) {
      final response = await _apiClient.get<List<Map<String, dynamic>>>(
        jobsPath,
        queryParameters: {
          'status': completedJobStatus,
          'page': page,
          'pageSize': jobPageSize,
        },
        requiresAuth: true,
        cancelToken: cancelToken,
        decoder: _decodeList,
      );
      final rows = response.data ?? const <Map<String, dynamic>>[];
      for (final row in rows) {
        if (row['bookingId']?.toString().trim().toLowerCase() != target ||
            row['status']?.toString() != completedJobStatus) {
          continue;
        }
        final jobId = row['jobId']?.toString().trim() ?? '';
        if (jobId.isNotEmpty) return jobId;
      }
      if (rows.length < jobPageSize) break;
    }
    return null;
  }

  /// The customer's own review of job [jobId], if one was already saved.
  Future<SubmittedBookingRating?> findOwnRating(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      _reviewsPath(jobId),
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    for (final row in response.data ?? const <Map<String, dynamic>>[]) {
      final rating = SubmittedBookingRating.tryParse(row);
      if (rating != null && rating.isOwnRating && rating.isCustomerToProvider) {
        return rating;
      }
    }
    return null;
  }

  /// Saves the customer's review of job [jobId] and returns the server's
  /// saved copy. Throws an [AppException] when the server rejects the review
  /// or does not confirm it.
  Future<SubmittedBookingRating> submitRating(
    String jobId, {
    required int stars,
    String? reviewText,
    CancelToken? cancelToken,
  }) async {
    if (!BookingRatingScale.isValid(stars)) {
      throw const ValidationException(
        message: 'Select a rating from 1 to 5 stars.',
      );
    }
    final text = reviewText?.trim();
    final response = await _apiClient.post<Map<String, dynamic>>(
      _reviewsPath(jobId),
      requiresAuth: true,
      cancelToken: cancelToken,
      data: <String, dynamic>{
        'stars': stars,
        if (text != null && text.isNotEmpty) 'reviewText': text,
      },
      decoder: _decodeMap,
    );
    final saved = SubmittedBookingRating.tryParse(response.data);
    if (saved == null ||
        saved.jobId.toLowerCase() != jobId.trim().toLowerCase() ||
        saved.stars != stars ||
        !saved.isCustomerToProvider) {
      throw const MalformedResponseException(
        message: 'The server did not confirm your review. Please try again.',
      );
    }
    return saved;
  }

  static String _reviewsPath(String jobId) =>
      '$jobsPath/${Uri.encodeComponent(jobId.trim())}/reviews';

  static List<Map<String, dynamic>> _decodeList(dynamic json) {
    final items = json is Map ? json['items'] : json;
    if (items is! List) return const <Map<String, dynamic>>[];
    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Map<String, dynamic> _decodeMap(dynamic json) =>
      json is Map ? Map<String, dynamic>.from(json) : const <String, dynamic>{};
}

/// Rating service bound to the app's authenticated [ApiClient].
final bookingRatingServiceProvider = Provider<BookingRatingService>(
  (ref) => BookingRatingService(ref.watch(apiClientProvider)),
);
