import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../models/emergency_contact_model.dart';

class EmergencyContactApiRepository {
  static const String emergencyContactsPath = '/rescuelink/emergency-contacts';

  final ApiClient _apiClient;

  const EmergencyContactApiRepository(this._apiClient);

  Future<List<EmergencyContactModel>> list({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<List<EmergencyContactModel>>(
      emergencyContactsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: (json) {
        if (json is! List) {
          throw const FormatException(
            'Emergency contact list response is invalid.',
          );
        }
        return json
            .map(
              (item) => EmergencyContactModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(growable: false);
      },
    );
    return response.data ?? const <EmergencyContactModel>[];
  }

  Future<EmergencyContactModel> create({
    required String name,
    required String phoneNumber,
    String? relationship,
    bool notifyOnSos = true,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      emergencyContactsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {
        'name': name,
        'phoneNumber': phoneNumber,
        'relationship': relationship,
        'notifyOnSos': notifyOnSos,
      },
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    if (response.data == null) {
      throw const FormatException(
        'Emergency contact creation response is invalid.',
      );
    }
    return EmergencyContactModel.fromJson(response.data!);
  }

  Future<EmergencyContactModel> update({
    required String id,
    required String name,
    required String phoneNumber,
    String? relationship,
    bool notifyOnSos = true,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      '$emergencyContactsPath/$id',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {
        'name': name,
        'phoneNumber': phoneNumber,
        'relationship': relationship,
        'notifyOnSos': notifyOnSos,
      },
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    if (response.data == null) {
      throw const FormatException(
        'Emergency contact update response is invalid.',
      );
    }
    return EmergencyContactModel.fromJson(response.data!);
  }

  Future<void> delete({required String id, CancelToken? cancelToken}) async {
    await _apiClient.delete<void>(
      '$emergencyContactsPath/$id',
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }
}
