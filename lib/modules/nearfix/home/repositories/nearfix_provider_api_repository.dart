import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

/// Repository connecting NearFix provider operations (dashboard, bookings,
/// jobs, availability, service coverage, services, earnings, and commission)
/// to the ASP.NET Core backend.
class NearFixProviderApiRepository {
  static const String providerBookingsPath = '/nearfix/provider/bookings';
  static const String providerDashboardPath =
      '/nearfix/provider/bookings/dashboard';
  static const String earningsPath = '/nearfix/provider/earnings';
  static const String earningsHistoryPath =
      '/nearfix/provider/earnings/history';
  static const String commissionPath = '/nearfix/provider/commission';
  static const String commissionHistoryPath =
      '/nearfix/provider/commission/history';
  static const String activeJobPath = '/providers/me/active-job';
  static const String availabilityPath = '/providers/me/availability';
  static const String schedulePath = '/providers/me/schedule';
  static const String coveragePath = '/providers/me/service-coverage';
  static const String myServicesPath = '/providers/me/services';
  static const String jobsPath = '/nearfix/jobs';

  final ApiClient _apiClient;

  const NearFixProviderApiRepository({required this._apiClient});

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

  Future<Map<String, dynamic>> getDashboard({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      providerDashboardPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getBookings({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      providerBookingsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> getBookingById(
    String bookingId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '$providerBookingsPath/$bookingId',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getNavigation(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/nearfix/jobs/$jobId/navigation',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> acceptBooking(
    String bookingId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '$providerBookingsPath/$bookingId/accept',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<void> rejectBooking(
    String bookingId, {
    String? reason,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$providerBookingsPath/$bookingId/reject',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: reason != null ? {'reason': reason} : const <String, dynamic>{},
    );
  }

  Future<void> cancelBooking(
    String bookingId, {
    String? reason,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$providerBookingsPath/$bookingId/cancel',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: reason != null ? {'reason': reason} : const <String, dynamic>{},
    );
  }

  /// After the direct cancellation period: asks Admin to cancel the booking
  /// (POST provider/bookings/{id}/cancellation-requests, reason 3–1000 chars).
  Future<void> requestCancellation(
    String bookingId, {
    required String reason,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.post<void>(
      '$providerBookingsPath/$bookingId/cancellation-requests',
      requiresAuth: true,
      data: {'reason': reason},
      cancelToken: cancelToken,
    );
  }

  Future<Map<String, dynamic>> getMyActiveJob({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      activeJobPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<void> recordArrival(
    String jobId, {
    required double latitude,
    required double longitude,
    CancelToken? cancelToken,
  }) async {
    await _apiClient.post<void>(
      '$jobsPath/$jobId/arrival',
      requiresAuth: true,
      data: {'latitude': latitude, 'longitude': longitude},
      cancelToken: cancelToken,
    );
  }

  Future<void> requestJobStart(String jobId, {CancelToken? cancelToken}) async {
    await _apiClient.patch<void>(
      '$jobsPath/$jobId/start',
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }

  Future<void> completeJob(String jobId, {CancelToken? cancelToken}) async {
    await _apiClient.patch<void>(
      '$jobsPath/$jobId/complete',
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }

  Future<void> confirmCashPayment(
    String jobId, {
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$jobsPath/$jobId/payment/cash/confirm',
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }

  Future<Map<String, dynamic>> getMyAvailability({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      availabilityPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>?> getMySchedule() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      schedulePath,
      requiresAuth: true,
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data;
  }

  Future<Map<String, dynamic>> setMySchedule(
    Map<String, dynamic> schedule,
  ) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      schedulePath,
      data: schedule,
      requiresAuth: true,
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    final result = response.data;
    if (result == null) throw StateError('Schedule response is missing.');
    return result;
  }

  Future<Map<String, dynamic>> setMyAvailability(
    String status, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      availabilityPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {'status': status},
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getMyServiceCoverage({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      coveragePath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  /// Saves the radius and, when [serviceArea] is given, moves the registered
  /// service centre to that district (one of Sri Lanka's 25 districts).
  Future<Map<String, dynamic>> setMyServiceCoverage(
    int? serviceRadiusKm, {
    String? serviceArea,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      coveragePath,
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {'serviceRadiusKm': serviceRadiusKm, 'serviceArea': ?serviceArea},
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  /// The services the signed-in provider chose in My Services
  /// (GET /api/providers/me/services). Empty means they have not chosen yet
  /// and customers see every bookable service of their approved categories.
  Future<List<Map<String, dynamic>>> getMyServices({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      myServicesPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<void> registerMyService(
    String serviceId, {
    CancelToken? cancelToken,
  }) async {
    await _apiClient.post<void>(
      myServicesPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {'serviceId': serviceId},
    );
  }

  Future<void> deleteMyService(
    String serviceId, {
    CancelToken? cancelToken,
  }) async {
    await _apiClient.delete<void>(
      '$myServicesPath/$serviceId',
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }

  /// Published customer reviews and rating summary for [providerId]
  /// (GET /api/nearfix/providers/{id}/reviews).
  Future<Map<String, dynamic>> getProviderReviews(
    String providerId, {
    int pageSize = 100,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/nearfix/providers/$providerId/reviews',
      queryParameters: {'page': 1, 'pageSize': pageSize},
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getEarnings({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      earningsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getEarningsHistory({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      earningsHistoryPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> getCommission({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      commissionPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getCommissionHistory({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      commissionHistoryPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }
}
