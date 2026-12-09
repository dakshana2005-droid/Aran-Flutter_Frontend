import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';

/// Guest usage quota returned by `GET /api/guests/usage` and `POST /api/guests/session`.
class GuestUsage {
  final int used;
  final int remaining;
  final bool registrationRequired;

  const GuestUsage({
    required this.used,
    required this.remaining,
    required this.registrationRequired,
  });

  factory GuestUsage.fromJson(dynamic json) {
    final map = json is Map<String, dynamic>
        ? json
        : Map<String, dynamic>.from(json as Map);
    return GuestUsage(
      used: (map['used'] as num?)?.toInt() ?? 0,
      remaining: (map['remaining'] as num?)?.toInt() ?? 0,
      registrationRequired: map['registrationRequired'] == true,
    );
  }
}

/// Guest session payload returned by `POST /api/guests/session` and `GET /api/guests/me`.
class GuestSessionInfo {
  final String guestId;
  final String? sessionToken;
  final String tokenType;
  final DateTime? expiresAtUtc;
  final GuestUsage usage;

  const GuestSessionInfo({
    required this.guestId,
    this.sessionToken,
    this.tokenType = 'Guest',
    this.expiresAtUtc,
    required this.usage,
  });

  factory GuestSessionInfo.fromJson(dynamic json) {
    final map = json is Map<String, dynamic>
        ? json
        : Map<String, dynamic>.from(json as Map);
    final rawExpiry = map['expiresAtUtc'] as String?;
    return GuestSessionInfo(
      guestId: map['guestId']?.toString() ?? '',
      sessionToken: map['sessionToken'] as String?,
      tokenType: map['tokenType'] as String? ?? 'Guest',
      expiresAtUtc: rawExpiry != null ? DateTime.tryParse(rawExpiry) : null,
      usage: map['usage'] != null
          ? GuestUsage.fromJson(map['usage'])
          : const GuestUsage(
              used: 0,
              remaining: 3,
              registrationRequired: false,
            ),
    );
  }
}

/// Repository encapsulating ARAN guest session, location, usage, and conversion APIs.
class GuestRepository {
  static const String sessionPath = '/guests/session';
  static const String mePath = '/guests/me';
  static const String usagePath = '/guests/usage';
  static const String locationPath = '/guests/location';
  static const String convertPath = '/guests/convert';

  final ApiClient _apiClient;

  const GuestRepository({required this._apiClient});

  Map<String, String> _guestHeaders(String guestToken) => {
    'Authorization': 'Guest ${guestToken.trim()}',
  };

  /// Creates a new anonymous guest session via `POST /api/guests/session`.
  Future<GuestSessionInfo> createSession({
    required bool agreementAccepted,
    String agreementVersion = 'ARAN-GUEST-v1',
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<GuestSessionInfo>(
      sessionPath,
      data: <String, dynamic>{
        'agreementAccepted': agreementAccepted,
        'agreementVersion': agreementVersion,
      },
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: GuestSessionInfo.fromJson,
    );
    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Restores the active guest session via `GET /api/guests/me`.
  Future<GuestSessionInfo> getMe({
    required String guestToken,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<GuestSessionInfo>(
      mePath,
      headers: _guestHeaders(guestToken),
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: GuestSessionInfo.fromJson,
    );
    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Fetches guest SOS/assistance usage quota via `GET /api/guests/usage`.
  Future<GuestUsage> getUsage({
    required String guestToken,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<GuestUsage>(
      usagePath,
      headers: _guestHeaders(guestToken),
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: GuestUsage.fromJson,
    );
    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Saves guest emergency/discovery location via `POST /api/guests/location`.
  Future<Map<String, dynamic>> saveLocation({
    required String guestToken,
    required String requestReference,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    DateTime? capturedAt,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      locationPath,
      headers: _guestHeaders(guestToken),
      requiresAuth: false,
      cancelToken: cancelToken,
      data: <String, dynamic>{
        'requestReference': requestReference,
        'latitude': ?latitude,
        'longitude': ?longitude,
        'accuracyMeters': ?accuracyMeters,
        if (capturedAt != null)
          'capturedAt': capturedAt.toUtc().toIso8601String(),
      },
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data ?? const <String, dynamic>{};
  }

  /// Converts a guest session into the authenticated user account via `POST /api/guests/convert`.
  Future<Map<String, dynamic>> convertToAuthenticatedUser({
    required String guestToken,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      convertPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      data: <String, dynamic>{'guestToken': guestToken.trim()},
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data ?? const <String, dynamic>{};
  }
}

/// In-memory coordinator for the active ARAN guest session.
///
/// Keeps guest mode non-blocking for offline SOS/RescueLink while synchronizing
/// with `POST /api/guests/session`, `GET /api/guests/usage`, and
/// `POST /api/guests/convert` whenever the backend is reachable.
class GuestSessionCoordinator extends ChangeNotifier {
  final GuestRepository _repository;
  final SecureStorageService _secureStorage;

  GuestSessionInfo? _session;
  bool _creating = false;

  GuestSessionCoordinator({
    required this._repository,
    required this._secureStorage,
  });

  GuestSessionInfo? get session => _session;
  String? get guestToken => _session?.sessionToken;

  /// Ensures a live backend guest session exists without blocking navigation.
  Future<GuestSessionInfo?> ensureSession() async {
    if (_session?.sessionToken != null) {
      return _session;
    }
    if (_creating) return _session;
    _creating = true;
    try {
      if (_secureStorage.isPersistentStorageSupported) {
        final storedToken = await _secureStorage.readGuestToken();
        if (storedToken != null) {
          try {
            final restored = await _repository.getMe(guestToken: storedToken);
            _session = restored;
            notifyListeners();
            return restored;
          } catch (_) {
            await _secureStorage.clearGuestSession();
          }
        }
      }
      final created = await _repository.createSession(agreementAccepted: true);
      if (created.sessionToken != null &&
          await _secureStorage.saveGuestSession(
                guestToken: created.sessionToken!,
              ) ==
              false) {
        await _secureStorage.clearGuestSession();
      }
      _session = created;
      notifyListeners();
      return created;
    } catch (_) {
      return null;
    } finally {
      _creating = false;
    }
  }

  Future<GuestUsage?> refreshUsage() async {
    final token = guestToken;
    if (token == null || token.isEmpty) return null;
    try {
      final usage = await _repository.getUsage(guestToken: token);
      if (_session != null) {
        _session = GuestSessionInfo(
          guestId: _session!.guestId,
          sessionToken: _session!.sessionToken,
          tokenType: _session!.tokenType,
          expiresAtUtc: _session!.expiresAtUtc,
          usage: usage,
        );
        notifyListeners();
      }
      return usage;
    } catch (_) {
      return null;
    }
  }

  Future<void> convertIfPresent() async {
    final token = guestToken;
    if (token == null || token.isEmpty) return;
    try {
      await _repository.convertToAuthenticatedUser(guestToken: token);
      await _secureStorage.clearGuestSession();
      _session = null;
      notifyListeners();
    } catch (_) {
      // Non-fatal: keep authenticated login unaffected.
    }
  }

  void clear() {
    if (_session != null) {
      _session = null;
      notifyListeners();
    }
    unawaited(_secureStorage.clearGuestSession());
  }
}
