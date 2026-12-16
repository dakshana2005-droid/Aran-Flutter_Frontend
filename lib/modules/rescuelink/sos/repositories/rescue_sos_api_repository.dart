import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';

class RescueSosApiRepository {
  static const String sosPath = '/rescuelink/sos';

  final ApiClient _apiClient;

  RescueSosApiRepository(ApiClient apiClient) : _apiClient = apiClient;

  Future<Map<String, dynamic>> submit({
    required String clientRequestId,
    String? emergencyCategory,
    String? locationDescription,
    String? reporterPhone,
    bool isForSelf = true,
    String? affectedPersonName,
    String? affectedPersonPhone,
    String? nearbyLandmark,
    double? latitude,
    double? longitude,
    double? locationAccuracyMeters,
    DateTime? locationCapturedAtUtc,
    int? affectedPeopleCount,
    String? urgency,
    String? description,
    List<String> selectedEmergencyContactIds = const <String>[],
    List<Map<String, dynamic>> guestContacts = const <Map<String, dynamic>>[],
    String? guestToken,
    CancelToken? cancelToken,
  }) async {
    final headers = guestToken == null
        ? null
        : <String, String>{'Authorization': 'Guest ${guestToken.trim()}'};
    final response = await _apiClient.post<Map<String, dynamic>>(
      sosPath,
      headers: headers,
      requiresAuth: guestToken == null,
      cancelToken: cancelToken,
      data: <String, dynamic>{
        'clientRequestId': clientRequestId,
        'isForSelf': isForSelf,
        'affectedPersonName': ?affectedPersonName,
        'emergencyCategory': ?emergencyCategory,
        'description': ?description,
        'reporterPhone': ?(reporterPhone?.trim().isNotEmpty == true
            ? reporterPhone
            : null),
        'affectedPersonPhone': ?(affectedPersonPhone?.trim().isNotEmpty == true
            ? affectedPersonPhone
            : null),
        'locationDescription': ?(locationDescription?.trim().isNotEmpty == true
            ? locationDescription
            : null),
        'nearbyLandmark': ?(nearbyLandmark?.trim().isNotEmpty == true
            ? nearbyLandmark
            : null),
        'latitude': ?latitude,
        'longitude': ?longitude,
        'locationAccuracyMeters': ?locationAccuracyMeters,
        'locationCapturedAtUtc': ?locationCapturedAtUtc
            ?.toUtc()
            .toIso8601String(),
        'affectedPeopleCount': ?affectedPeopleCount,
        'urgency': ?urgency,
        'selectedEmergencyContactIds': selectedEmergencyContactIds,
        'guestContacts': guestContacts,
      },
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data ?? const <String, dynamic>{};
  }

  /// Server SMS gateway fallback for numbers the phone could not text.
  /// Returns `{results: [{recipient, status}], deliveryConfirmed: false}`.
  Future<Map<String, dynamic>> sendSmsFallback({
    required Map<String, dynamic> body,
    String? guestToken,
    CancelToken? cancelToken,
  }) async {
    final headers = guestToken == null
        ? null
        : <String, String>{'Authorization': 'Guest ${guestToken.trim()}'};
    final response = await _apiClient.post<Map<String, dynamic>>(
      '$sosPath/sms-fallback',
      headers: headers,
      requiresAuth: guestToken == null,
      cancelToken: cancelToken,
      data: body,
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> listMine({
    String? guestToken,
    CancelToken? cancelToken,
  }) async {
    final headers = guestToken == null
        ? null
        : <String, String>{'Authorization': 'Guest ${guestToken.trim()}'};
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      sosPath,
      headers: headers,
      requiresAuth: guestToken == null,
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
