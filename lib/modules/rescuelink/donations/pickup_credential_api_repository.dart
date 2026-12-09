import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

class PickupCredentialResponseModel {
  final String deliveryId;
  final String qrPayload;
  final String otp;
  final DateTime expiresAtUtc;

  const PickupCredentialResponseModel({
    required this.deliveryId,
    required this.qrPayload,
    required this.otp,
    required this.expiresAtUtc,
  });

  factory PickupCredentialResponseModel.fromJson(Map<String, dynamic> json) {
    final expires = DateTime.tryParse(json['expiresAtUtc']?.toString() ?? '');
    if (expires == null ||
        json['deliveryId'] is! String ||
        json['qrPayload'] is! String ||
        json['otp'] is! String) {
      throw const FormatException('Pickup credential response is invalid.');
    }
    return PickupCredentialResponseModel(
      deliveryId: json['deliveryId'] as String,
      qrPayload: json['qrPayload'] as String,
      otp: json['otp'] as String,
      expiresAtUtc: expires,
    );
  }
}

class PickupCredentialApiRepository {
  final ApiClient _apiClient;

  const PickupCredentialApiRepository(this._apiClient);

  Future<PickupCredentialResponseModel> issue({
    required String deliveryId,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/rescuelink/deliveries/$deliveryId/pickup/credential',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    if (response.data == null) {
      throw const FormatException('Pickup credential response is missing.');
    }
    return PickupCredentialResponseModel.fromJson(response.data!);
  }

  Future<Map<String, dynamic>> verify({
    required String deliveryId,
    required String credentialType,
    required String credential,
    required String confirmationOperationReference,
    required List<Map<String, dynamic>> items,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/rescuelink/deliveries/$deliveryId/pickup/verify',
      requiresAuth: true,
      cancelToken: cancelToken,
      data: {
        'credentialType': credentialType,
        'credential': credential,
        'confirmationOperationReference': confirmationOperationReference,
        'items': items,
      },
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data ?? const {};
  }
}
