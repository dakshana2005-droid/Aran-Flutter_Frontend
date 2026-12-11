import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../modules/aran/authentication/models/auth_models.dart';
import '../../modules/aran/authentication/repositories/auth_repository.dart';
import '../errors/app_exception.dart';
import '../storage/secure_storage_service.dart';

/// Clock function returning the current UTC [DateTime].
typedef UtcClock = DateTime Function();

/// Observable authentication session manager for ARAN.
///
/// Responsibilities:
/// - Maintain transient in-memory `accessToken` and `AuthSessionState`.
/// - Persist rotating `refreshToken` and minimal metadata via
///   [SecureStorageService] on native platforms (failing closed on Web).
/// - Coordinate single-flight refresh with proactive expiry skew and epoch-based
///   race protection against concurrent login/logout/refresh calls.
/// - Never store passwords, OTPs, or reset tokens, and never fabricate user
///   profiles or roles.
class AuthSessionService extends ChangeNotifier {
  static const Duration proactiveRefreshSkew = Duration(seconds: 30);

  final SecureStorageService _secureStorage;
  final UtcClock _nowUtc;
  AuthRepository? _repository;

  AuthSessionState _state;
  String? _accessToken;
  String? _refreshToken;
  String? _logoutAccessToken;
  int _epoch = 0;
  Future<String?>? _inFlightRefresh;
  bool _disposed = false;

  AuthSessionService({
    required this._secureStorage,
    this._repository,
    UtcClock? nowUtc,
    AuthSessionState initialState = const AuthSessionState.initializing(),
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       _state = initialState;

  /// Attaches the [AuthRepository] after [ApiClient] construction to avoid
  /// circular initialization dependencies.
  void attachRepository(AuthRepository repository) {
    _repository = repository;
  }

  AuthSessionState get state => _state;

  /// Current transient access token, or `null` when unauthenticated.
  String? get currentAccessToken => _accessToken;

  /// Returns a valid in-memory access token, enforcing absolute session expiry
  /// and proactively refreshing if it is within [proactiveRefreshSkew] of expiry.
  Future<String?> getValidAccessToken() async {
    if (_logoutAccessToken != null) {
      return _logoutAccessToken;
    }
    final token = _accessToken;
    if (token == null || !_state.isAuthenticated) {
      return null;
    }
    final absExpiry = _state.absoluteExpiresAtUtc;
    if (absExpiry != null && !_nowUtc().isBefore(absExpiry)) {
      await handleSessionInvalidated();
      return null;
    }
    final expiresAt = _state.accessTokenExpiresAtUtc;
    if (expiresAt != null &&
        !_nowUtc().isBefore(expiresAt.subtract(proactiveRefreshSkew))) {
      return refreshSession();
    }
    return token;
  }

  /// Authenticates with email and password, establishes the session, persists
  /// the refresh token on supported platforms, and fetches the user profile.
  Future<AuthSessionState> login({
    required String email,
    required String password,
  }) => _signIn((repo) => repo.login(email: email, password: password));

  /// Authenticates with a Google or Facebook token (verified by the server)
  /// and establishes the same session as [login].
  Future<AuthSessionState> loginExternal({
    required String provider,
    required String token,
  }) => _signIn((repo) => repo.loginExternal(provider: provider, token: token));

  Future<AuthSessionState> _signIn(
    Future<LoginResponse> Function(AuthRepository repo) authenticate,
  ) async {
    final repo = _requireRepository();
    final callEpoch = ++_epoch;
    _inFlightRefresh = null;
    _logoutAccessToken = null;

    _setState(
      _state.copyWith(
        status: AuthStatus.authenticating,
        clearErrorMessage: true,
        clearRemoteLogoutConfirmed: true,
      ),
    );

    try {
      final response = await authenticate(repo);
      if (_epoch != callEpoch) {
        return _state;
      }

      final refreshToken = response.refreshToken;
      if (refreshToken == null || refreshToken.trim().isEmpty) {
        await _clearLocalCredentialsAndReset(
          errorMessage: 'Incomplete authentication response received.',
        );
        return _state;
      }

      if (_secureStorage.isPersistentStorageSupported) {
        bool persisted;
        try {
          persisted = await _secureStorage.saveSessionCredentials(
            refreshToken: refreshToken,
            metadata: StoredSessionMetadata(
              userId: response.userId,
              absoluteExpiresAtUtc: response.absoluteExpiresAtUtc,
            ),
          );
        } catch (_) {
          persisted = false;
        }
        if (_epoch != callEpoch) {
          return _state;
        }
        if (!persisted) {
          await _clearLocalCredentialsAndReset(
            errorMessage: 'Unable to store session credentials securely.',
          );
          return _state;
        }
      }

      _accessToken = response.accessToken;
      _refreshToken = refreshToken;
      _setState(
        AuthSessionState(
          status: AuthStatus.authenticated,
          userId: response.userId,
          roles: response.roles,
          accessTokenExpiresAtUtc: response.expiresAtUtc,
          absoluteExpiresAtUtc: response.absoluteExpiresAtUtc,
        ),
      );

      await _fetchAndAttachProfile(callEpoch: callEpoch);
      return _state;
    } on AppException catch (error) {
      if (_epoch == callEpoch) {
        _accessToken = null;
        _refreshToken = null;
        _setState(AuthSessionState.unauthenticated(errorMessage: error.message));
      }
      rethrow;
    }
  }

  /// Restores an existing native mobile session at application startup via
  /// `POST /api/auth/refresh`. Never restores authenticated access from local
  /// storage alone, and fails closed on Web.
  Future<AuthSessionState> restoreSession() async {
    final callEpoch = ++_epoch;
    _inFlightRefresh = null;
    _logoutAccessToken = null;

    if (!_secureStorage.isPersistentStorageSupported) {
      _accessToken = null;
      _refreshToken = null;
      _setState(const AuthSessionState.unauthenticated());
      return _state;
    }

    _setState(const AuthSessionState(status: AuthStatus.restoringSession));

    try {
      final storedToken = await _secureStorage.readRefreshToken();
      final metadata = await _secureStorage.readSessionMetadata();
      if (_epoch != callEpoch) {
        return _state;
      }

      if (storedToken == null || storedToken.isEmpty) {
        await _secureStorage.clearSession();
        _setState(const AuthSessionState.unauthenticated());
        return _state;
      }

      if (metadata?.absoluteExpiresAtUtc != null &&
          !_nowUtc().isBefore(metadata!.absoluteExpiresAtUtc!)) {
        await _secureStorage.clearSession();
        _setState(const AuthSessionState.unauthenticated());
        return _state;
      }

      _refreshToken = storedToken;
      final refreshedAccess = await _performRefresh(
        refreshToken: storedToken,
        callEpoch: callEpoch,
        isStartupRestoration: true,
      );

      if (_epoch != callEpoch) {
        return _state;
      }

      if (refreshedAccess != null && _state.isAuthenticated) {
        await _fetchAndAttachProfile(callEpoch: callEpoch);
      }
      return _state;
    } catch (_) {
      if (_epoch == callEpoch) {
        _accessToken = null;
        _refreshToken = null;
        _setState(const AuthSessionState.unauthenticated());
      }
      return _state;
    }
  }

  /// Performs a single-flight refresh of the active mobile session.
  ///
  /// Returns the new access token on success, or `null` when refresh fails or
  /// the session is invalid/expired.
  Future<String?> refreshSession() async {
    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }

    final refreshToken = _refreshToken;
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      return null;
    }

    final absExpiry = _state.absoluteExpiresAtUtc;
    if (absExpiry != null && !_nowUtc().isBefore(absExpiry)) {
      await handleSessionInvalidated();
      return null;
    }

    final callEpoch = _epoch;
    final future = _performRefresh(
      refreshToken: refreshToken,
      callEpoch: callEpoch,
      isStartupRestoration: false,
    );
    _inFlightRefresh = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    }
  }

  Future<String?> _performRefresh({
    required String refreshToken,
    required int callEpoch,
    required bool isStartupRestoration,
  }) async {
    final repo = _requireRepository();
    try {
      final response = await repo.refresh(refreshToken: refreshToken);
      if (_epoch != callEpoch) {
        return null;
      }

      final newRefreshToken = response.refreshToken!;
      if (_secureStorage.isPersistentStorageSupported) {
        bool persisted;
        try {
          persisted = await _secureStorage.replaceRefreshToken(
            newRefreshToken: newRefreshToken,
            metadata: StoredSessionMetadata(
              userId: response.userId,
              absoluteExpiresAtUtc: response.absoluteExpiresAtUtc,
            ),
          );
        } catch (_) {
          persisted = false;
        }
        if (_epoch != callEpoch) {
          return null;
        }
        if (!persisted) {
          await _clearLocalCredentialsAndReset(
            errorMessage: 'Unable to update session credentials securely.',
          );
          return null;
        }
      }

      _accessToken = response.accessToken;
      _refreshToken = newRefreshToken;
      _setState(
        _state.copyWith(
          status: AuthStatus.authenticated,
          userId: response.userId,
          roles: response.roles,
          accessTokenExpiresAtUtc: response.expiresAtUtc,
          absoluteExpiresAtUtc: response.absoluteExpiresAtUtc,
          clearErrorMessage: true,
          clearRemoteLogoutConfirmed: true,
        ),
      );
      return response.accessToken;
    } on AppException catch (error) {
      if (_epoch != callEpoch) {
        return null;
      }

      if (error is UnauthorizedException ||
          error is ForbiddenException ||
          error is ValidationException ||
          error is MalformedResponseException) {
        await _clearLocalCredentialsAndReset(errorMessage: error.message);
        return null;
      }

      // Temporary connectivity / 503 failure: do not retry with the same
      // rotating token and never grant protected access during startup restore.
      if (isStartupRestoration) {
        _accessToken = null;
        _setState(
          AuthSessionState(
            status: AuthStatus.sessionTemporarilyUnavailable,
            errorMessage: error.message,
          ),
        );
      }
      return null;
    }
  }

  /// Fetches and attaches the authenticated user's profile without treating
  /// non-401 profile failures as invalid credentials.
  Future<UserProfile?> refreshProfile() async {
    if (!_state.isAuthenticated) {
      return null;
    }
    return _fetchAndAttachProfile(callEpoch: _epoch);
  }

  Future<UserProfile?> _fetchAndAttachProfile({required int callEpoch}) async {
    final repo = _repository;
    if (repo == null) return null;
    try {
      final profile = await repo.getMyProfile();
      if (_epoch != callEpoch || !_state.isAuthenticated) {
        return null;
      }
      _setState(_state.copyWith(profile: profile, clearErrorMessage: true));
      return profile;
    } on AppException catch (error) {
      if (_epoch == callEpoch &&
          error is UnauthorizedException &&
          _state.isAuthenticated) {
        await handleSessionInvalidated();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Logs out of the current session, revoking server state when reachable and
  /// always clearing local credentials and authenticated state.
  Future<bool> logout() async {
    final tokenForServer = _accessToken;
    _epoch++;
    _inFlightRefresh = null;

    _accessToken = null;
    _refreshToken = null;
    await _secureStorage.clearSession();

    _setState(const AuthSessionState.unauthenticated());

    if (tokenForServer == null ||
        tokenForServer.isEmpty ||
        _repository == null) {
      return false;
    }

    var remoteConfirmed = false;
    _logoutAccessToken = tokenForServer;
    try {
      await _repository!.logout();
      remoteConfirmed = true;
    } catch (_) {
      remoteConfirmed = false;
    } finally {
      _logoutAccessToken = null;
    }

    _setState(
      AuthSessionState.unauthenticated(remoteLogoutConfirmed: remoteConfirmed),
    );
    return remoteConfirmed;
  }

  /// Clears local authentication state after confirmed session invalidation.
  Future<void> handleSessionInvalidated() async {
    _epoch++;
    _inFlightRefresh = null;
    _logoutAccessToken = null;
    await _clearLocalCredentialsAndReset(
      errorMessage: 'Your session has expired. Please log in again.',
    );
  }

  /// Enters explicit unauthenticated Guest mode for RescueLink and SOS access.
  void enterGuestMode() {
    _epoch++;
    _inFlightRefresh = null;
    _logoutAccessToken = null;
    _accessToken = null;
    _refreshToken = null;
    _setState(const AuthSessionState.guest());
  }

  /// Exits Guest mode and returns to unauthenticated state.
  void exitGuestMode() {
    if (!_state.isGuest) return;
    _epoch++;
    _setState(const AuthSessionState.unauthenticated());
  }

  Future<void> _clearLocalCredentialsAndReset({String? errorMessage}) async {
    _accessToken = null;
    _refreshToken = null;
    await _secureStorage.clearSession();
    _setState(AuthSessionState.unauthenticated(errorMessage: errorMessage));
  }

  AuthRepository _requireRepository() {
    final repo = _repository;
    if (repo == null) {
      throw StateError('AuthRepository has not been attached to AuthSessionService.');
    }
    return repo;
  }

  void _setState(AuthSessionState next) {
    _state = next;
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _inFlightRefresh = null;
    _accessToken = null;
    _refreshToken = null;
    _logoutAccessToken = null;
    super.dispose();
  }
}
