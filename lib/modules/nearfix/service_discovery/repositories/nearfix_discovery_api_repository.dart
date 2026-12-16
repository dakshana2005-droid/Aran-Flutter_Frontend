import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

/// Repository connecting NearFix service discovery and provider lookup to
/// the live ASP.NET Core backend.
class NearFixDiscoveryApiRepository {
  static const String categoriesPath = '/service-discovery/categories';
  static const String nearfixCategoriesPath = '/nearfix/service-categories';
  static const String searchPath = '/service-discovery/search';
  static const String reverseGeocodePath = '/service-discovery/reverse-geocode';
  static const String servicesPath = '/services';
  static const String providersPath = '/providers';
  static const String nearbyProvidersPath = '/providers/nearby';
  static const String transportChargePath = '/nearfix/settings/transport-charge';

  final ApiClient _apiClient;

  const NearFixDiscoveryApiRepository({required this._apiClient});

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

  Future<List<Map<String, dynamic>>> getCategories({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      categoriesPath,
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  /// Readable address ("Galle Road, Kollupitiya, Colombo") for a GPS point,
  /// or null when the backend cannot resolve it.
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      reverseGeocodePath,
      queryParameters: {'latitude': latitude, 'longitude': longitude},
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: (json) =>
          json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{},
    );
    final label = response.data?['label'];
    return label is String && label.trim().isNotEmpty ? label.trim() : null;
  }

  Future<List<Map<String, dynamic>>> getServiceCategories({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      nearfixCategoriesPath,
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<List<Map<String, dynamic>>> searchServices({
    String? query,
    String? categoryId,
    double? latitude,
    double? longitude,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      searchPath,
      queryParameters: {
        if (query != null && query.trim().isNotEmpty) 'keyword': query.trim(),
        if (categoryId != null && categoryId.trim().isNotEmpty)
          'categoryId': categoryId.trim(),
        if (latitude != null && longitude != null) ...{
          'latitude': latitude,
          'longitude': longitude,
        },
      },
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<List<Map<String, dynamic>>> getServices({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      servicesPath,
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  /// Every active catalog service of one category. The API returns at most
  /// 100 services a page, so all pages are read.
  Future<List<Map<String, dynamic>>> getServicesInCategory(
    String categoryId, {
    CancelToken? cancelToken,
  }) async {
    const pageSize = 100;
    final services = <Map<String, dynamic>>[];
    for (var page = 1; page <= 100; page++) {
      final response = await _apiClient.get<List<Map<String, dynamic>>>(
        servicesPath,
        queryParameters: {
          'categoryId': categoryId,
          'page': page,
          'pageSize': pageSize,
        },
        requiresAuth: false,
        cancelToken: cancelToken,
        decoder: _decodeList,
      );
      final rows = response.data ?? const <Map<String, dynamic>>[];
      services.addAll(rows);
      if (rows.length < pageSize) break;
    }
    return services;
  }

  Future<List<Map<String, dynamic>>> getProviders({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      providersPath,
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<List<Map<String, dynamic>>> getNearbyProviders({
    double? latitude,
    double? longitude,
    double? radiusKm,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      nearbyProvidersPath,
      queryParameters: {
        'latitude': ?latitude,
        'longitude': ?longitude,
        if (radiusKm != null) 'radiusMeters': radiusKm * 1000,
      },
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> getProviderById(
    String providerId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '$providersPath/$providerId',
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data ?? const <String, dynamic>{};
  }

  /// The provider's registered mobile number (signed-in users only), or null
  /// when the provider has none.
  Future<String?> getProviderPhone(
    String providerId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '$providersPath/$providerId/contact',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: (json) =>
          json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{},
    );
    final phone = response.data?['phone'];
    return phone is String && phone.trim().isNotEmpty ? phone.trim() : null;
  }

  Future<List<Map<String, dynamic>>> getProviderServices(
    String providerId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      '$providersPath/$providerId/services',
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: _decodeList,
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> getProviderAvailability(
    String providerId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '$providersPath/$providerId/availability',
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data ?? const <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getProviderReviews(
    String providerId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<List<Map<String, dynamic>>>(
      '/nearfix/providers/$providerId/reviews',
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: (json) =>
          json is Map && json['reviews'] != null
              ? _decodeList(json['reviews'])
              : _decodeList(json),
    );
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> getTransportChargeSettings({
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      transportChargePath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data ?? const <String, dynamic>{};
  }
}
