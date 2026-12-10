import 'package:dio/dio.dart';

import '../../../../../core/errors/app_exception.dart';
import '../../../../../core/network/api_client.dart';
import '../models/relief_request_model.dart';

class ReliefRequestApiRepository {
  static const String reliefRequestsPath = '/rescuelink/relief-requests';

  final ApiClient _apiClient;

  const ReliefRequestApiRepository(this._apiClient);

  Future<ReliefRequestModel> submit({
    required String idempotencyKey,
    required int affectedPersonCount,
    required int urgency,
    required String locationDescription,
    required String itemCategory,
    required String itemName,
    required String itemUnit,
    required double itemQuantity,
    String? guestToken,
    CancelToken? cancelToken,
  }) async {
    final headers = <String, String>{
      if (guestToken != null) ...{
        'Authorization': 'Guest ${guestToken.trim()}',
        'Idempotency-Key': idempotencyKey,
      },
    };
    final response = await _apiClient.post<Map<String, dynamic>>(
      reliefRequestsPath,
      headers: headers.isEmpty ? null : headers,
      requiresAuth: guestToken == null,
      cancelToken: cancelToken,
      data: <String, dynamic>{
        'affectedPersonCount': affectedPersonCount,
        'urgency': urgency,
        'locationDescription': locationDescription,
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'category': itemCategory,
            'itemName': itemName,
            'unit': itemUnit,
            'quantity': itemQuantity,
          },
        ],
      },
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    final data = response.data;
    if (data == null) throw const MalformedResponseException();
    return ReliefRequestModel.fromJson(data);
  }

  Future<List<ReliefRequestModel>> listMine({
    String? guestToken,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<ReliefRequestModel>>(
      '$reliefRequestsPath/me',
      headers: guestToken == null
          ? null
          : <String, String>{'Authorization': 'Guest ${guestToken.trim()}'},
      requiresAuth: guestToken == null,
      cancelToken: cancelToken,
      decoder: (json) {
        if (json is! List) {
          throw const FormatException('Relief request list response is invalid.');
        }
        return json
            .map(
              (item) => ReliefRequestModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(growable: false);
      },
    );
    final data = response.data;
    if (data == null) throw const MalformedResponseException();
    return data;
  }
}
