import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

class NearFixQuotationApiRepository {
  final ApiClient apiClient;

  const NearFixQuotationApiRepository({required this.apiClient});

  Map<String, dynamic> _decodeMap(dynamic json) =>
      json is Map ? Map<String, dynamic>.from(json) : const <String, dynamic>{};

  Future<Map<String, dynamic>> createQuotation({
    required String bookingId,
    required List<Map<String, dynamic>> items,
    CancelToken? cancelToken,
  }) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      '/nearfix/bookings/$bookingId/quotation',
      requiresAuth: true,
      data: {'items': items},
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getQuotation({
    required String bookingId,
    CancelToken? cancelToken,
  }) async {
    final response = await apiClient.get<Map<String, dynamic>>(
      '/nearfix/bookings/$bookingId/quotation',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> approveQuotation({
    required String bookingId,
    CancelToken? cancelToken,
  }) async {
    final response = await apiClient.patch<Map<String, dynamic>>(
      '/nearfix/bookings/$bookingId/quotation/approve',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<Map<String, dynamic>> rejectQuotation({
    required String bookingId,
    required String reason,
    CancelToken? cancelToken,
  }) async {
    final response = await apiClient.patch<Map<String, dynamic>>(
      '/nearfix/bookings/$bookingId/quotation/reject',
      requiresAuth: true,
      data: {'reason': reason},
      cancelToken: cancelToken,
      decoder: _decodeMap,
    );
    return response.data ?? const <String, dynamic>{};
  }
}
