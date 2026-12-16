import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

/// Repository connecting NearFix customer bookings, chat messages, jobs,
/// payments, reviews, and complaints to the ASP.NET Core backend.
class NearFixBookingApiRepository {
  static const String bookingsPath = '/nearfix/bookings';
  static const String bookingsDashboardPath = '/nearfix/bookings/dashboard';
  static const String jobsPath = '/nearfix/jobs';
  static const String complaintsPath = '/nearfix/complaints';

  final ApiClient _apiClient;

  const NearFixBookingApiRepository({required this._apiClient});

  List<Map<String, dynamic>> _decodeList(dynamic json) {
    if (json is List) {
      return json
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (json is Map && json['items'] is List) {
      return (json['items'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const <Map<String, dynamic>>[];
  }

  Map<String, dynamic> _decodeMap(dynamic json) =>
      json is Map ? Map<String, dynamic>.from(json) : const <String, dynamic>{};

  Future<Map<String, dynamic>> createBooking({
    required String providerId,
    required String serviceId,
    String? workDescription,
    double? customerLatitude,
    double? customerLongitude,
    DateTime? preferredAtUtc,
    String? bookingType,
    String? transportRateConsentVersion,
    num? visibleLabourChargeLkr,
    String? labourPriceVersionId,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      bookingsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      data: <String, dynamic>{
        'providerId': providerId,
        'serviceId': serviceId,
        'workDescription': ?workDescription,
        'customerLatitude': ?customerLatitude,
        'customerLongitude': ?customerLongitude,
        if (preferredAtUtc != null)
          'preferredAtUtc': preferredAtUtc.toUtc().toIso8601String(),
        'bookingType': ?bookingType,
        'transportRateConsentVersion': ?transportRateConsentVersion,
        'visibleLabourChargeLkr': ?visibleLabourChargeLkr,
        'labourPriceVersionId': ?labourPriceVersionId,
      },
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getBookings({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      bookingsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> getBookingsDashboard({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      bookingsDashboardPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getBookingById(
    String bookingId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '$bookingsPath/$bookingId',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<void> cancelBooking(
    String bookingId, {
    String? reason,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$bookingsPath/$bookingId/cancel',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: reason != null ? {'reason': reason} : const <String, dynamic>{},
    );
  }

  /// Resends a pending next-day request after the provider did not reply
  /// (allowed once, after the 75-minute notice).
  Future<Map<String, dynamic>> resendBooking(
    String bookingId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '$bookingsPath/$bookingId/resend',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: const <String, dynamic>{},
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  /// After the cancellation period, asks an Admin to approve cancelling.
  Future<Map<String, dynamic>> requestCancellation(
    String bookingId, {
    required String reason,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '$bookingsPath/$bookingId/cancellation-requests',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {'reason': reason},
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  /// Cancellation requests for a booking, newest first.
  Future<List<Map<String, dynamic>>> getCancellationRequests(
    String bookingId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      '$bookingsPath/$bookingId/cancellation-requests',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<List<Map<String, dynamic>>> getMessages(
    String bookingId, {
    int? page,
    int? pageSize,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      '$bookingsPath/$bookingId/messages',
      queryParameters: {
        'page': ?page,
        'pageSize': ?pageSize,
      },
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> sendMessage(
    String bookingId,
    String content, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '$bookingsPath/$bookingId/messages',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {'content': content},
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  /// Marks a message from the other participant as read.
  Future<void> markMessageRead(
    String bookingId,
    String messageId, {
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<Map<String, dynamic>>(
      '$bookingsPath/$bookingId/messages/$messageId/read',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
  }

  Future<List<Map<String, dynamic>>> getJobs({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      jobsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> getJobById(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '$jobsPath/$jobId',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> reportArrival(
    String jobId, {
    required double latitude,
    required double longitude,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '$jobsPath/$jobId/arrival',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {'latitude': latitude, 'longitude': longitude},
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getArrival(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '$jobsPath/$jobId/arrival',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<void> confirmArrival(
    String jobId, {
    required String reportId,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$jobsPath/$jobId/arrival/confirm',
      requiresAuth: true,
      data: {'reportId': reportId},
      cancelToken: cancelToken,
    );
  }

  Future<void> disputeArrival(
    String jobId, {
    required String reportId,
    required String reason,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$jobsPath/$jobId/arrival/dispute',
      requiresAuth: true,
      data: {'reportId': reportId, 'reason': reason},
      cancelToken: cancelToken,
    );
  }

  Future<void> acceptJobStart(
    String jobId, {
    required String requestId,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$jobsPath/$jobId/start/accept',
      requiresAuth: true,
      data: {'requestId': requestId},
      cancelToken: cancelToken,
    );
  }

  Future<void> rejectJobStart(
    String jobId, {
    required String requestId,
    required String reason,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$jobsPath/$jobId/start/reject',
      requiresAuth: true,
      data: {'requestId': requestId, 'reason': reason},
      cancelToken: cancelToken,
    );
  }

  Future<void> confirmJobCompletion(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$jobsPath/$jobId/confirm',
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }

  Future<Map<String, dynamic>> getPayment(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '$jobsPath/$jobId/payment',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> payCash(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '$jobsPath/$jobId/payment/cash',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> payCard(
    String jobId, {
    Map<String, dynamic> payload = const {},
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '$jobsPath/$jobId/payment/card',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: payload,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> submitReview(
    String jobId, {
    required int stars,
    String? reviewText,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '$jobsPath/$jobId/reviews',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {
        'stars': stars,
        if (reviewText != null && reviewText.trim().isNotEmpty)
          'reviewText': reviewText.trim(),
      },
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> submitComplaint({
    required String idempotencyKey,
    required String category,
    required String description,
    String? jobId,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      complaintsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {
        'idempotencyKey': idempotencyKey,
        'category': category,
        'description': description,
        'jobId': ?jobId,
      },
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }
}
