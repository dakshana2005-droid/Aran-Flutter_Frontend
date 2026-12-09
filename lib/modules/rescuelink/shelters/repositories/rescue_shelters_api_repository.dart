import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';

class RescueSheltersApiRepository {
  static const String sheltersPath = '/rescuelink/shelters';

  final ApiClient _apiClient;

  RescueSheltersApiRepository(ApiClient apiClient) : _apiClient = apiClient;

  Future<List<Map<String, dynamic>>> list({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      sheltersPath,
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: (json) => json is List
          ? json
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
          : const <Map<String, dynamic>>[],
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }
}
