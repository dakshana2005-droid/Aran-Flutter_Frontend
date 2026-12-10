import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';

class DisasterInformationApiRepository {
  static const String disastersPath = '/rescuelink/disasters';

  final ApiClient _apiClient;

  const DisasterInformationApiRepository(this._apiClient);

  Future<List<Map<String, dynamic>>> list({
    String? category,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      disastersPath,
      queryParameters: category == null
          ? null
          : <String, dynamic>{'category': category},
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
