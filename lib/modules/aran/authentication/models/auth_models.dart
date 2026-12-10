import '../../../../core/errors/app_exception.dart';

/// Observable authentication lifecycle states for ARAN.
enum AuthStatus {
  initializing,
  unauthenticated,
  authenticating,
  restoringSession,
  authenticated,
  guest,
  sessionTemporarilyUnavailable,
}

/// Request payload for `POST /api/auth/login`.
/// Request body for `POST /api/auth/external` (Google / Facebook sign-in).
class ExternalLoginRequest {
  /// `google` or `facebook`.
  final String provider;

  /// Google ID token / access token, or a Facebook access token.
  final String token;

  const ExternalLoginRequest({required this.provider, required this.token});

  Map<String, dynamic> toJson() => {'provider': provider, 'token': token};
}

class LoginRequest {
  final String email;
  final String password;

  const LoginRequest({
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
    'email': email.trim(),
    'password': password,
  };

  @override
  String toString() => 'LoginRequest(email: [PROTECTED], password: [PROTECTED])';
}

/// Request payload for `POST /api/auth/refresh`.
class RefreshTokenRequest {
  final String refreshToken;

  const RefreshTokenRequest({required this.refreshToken});

  Map<String, dynamic> toJson() => {
    'refreshToken': refreshToken,
  };

  @override
  String toString() => 'RefreshTokenRequest(refreshToken: [PROTECTED])';
}

/// Authenticated session response returned by `POST /api/auth/login` and
/// `POST /api/auth/refresh`.
class LoginResponse {
  final String userId;
  final String accessToken;
  final String tokenType;
  final DateTime expiresAtUtc;
  final List<String> roles;
  final String? refreshToken;
  final DateTime? absoluteExpiresAtUtc;

  const LoginResponse({
    required this.userId,
    required this.accessToken,
    required this.tokenType,
    required this.expiresAtUtc,
    required this.roles,
    this.refreshToken,
    this.absoluteExpiresAtUtc,
  });

  factory LoginResponse.fromJson(dynamic json) {
    if (json is! Map) {
      throw const MalformedResponseException();
    }
    final map = json.map((k, v) => MapEntry(k.toString(), v));

    final userId = _requireNonEmptyString(map['userId']);
    final accessToken = _requireNonEmptyString(map['accessToken']);
    final tokenType = _requireNonEmptyString(map['tokenType']);
    final expiresAtUtc = _requireUtcDateTime(map['expiresAtUtc']);

    if (tokenType.toLowerCase() != 'bearer') {
      throw const MalformedResponseException();
    }

    final rawRoles = map['roles'];
    if (rawRoles is! List) {
      throw const MalformedResponseException();
    }
    final roles = rawRoles
        .whereType<String>()
        .map((role) => role.trim())
        .where((role) => role.isNotEmpty)
        .toList(growable: false);
    if (roles.length != rawRoles.length || roles.isEmpty) {
      throw const MalformedResponseException();
    }

    final rawRefresh = map['refreshToken'];
    String? refreshToken;
    if (rawRefresh != null) {
      if (rawRefresh is! String || rawRefresh.trim().isEmpty) {
        throw const MalformedResponseException();
      }
      refreshToken = rawRefresh.trim();
    }

    final rawAbsolute = map['absoluteExpiresAtUtc'];
    DateTime? absoluteExpiresAtUtc;
    if (rawAbsolute != null) {
      absoluteExpiresAtUtc = _requireUtcDateTime(rawAbsolute);
    }

    return LoginResponse(
      userId: userId,
      accessToken: accessToken,
      tokenType: tokenType,
      expiresAtUtc: expiresAtUtc,
      roles: List.unmodifiable(roles),
      refreshToken: refreshToken,
      absoluteExpiresAtUtc: absoluteExpiresAtUtc,
    );
  }

  @override
  String toString() =>
      'LoginResponse(userId: $userId, tokenType: $tokenType, expiresAtUtc: $expiresAtUtc, roles: $roles, hasRefreshToken: ${refreshToken != null})';
}

/// Authenticated user profile returned by `GET /api/profiles/me`.
class UserProfile {
  final String displayName;
  final String? profileImageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProfile({
    required this.displayName,
    this.profileImageUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(dynamic json) {
    if (json is! Map) {
      throw const MalformedResponseException();
    }
    final map = json.map((k, v) => MapEntry(k.toString(), v));

    final displayName = _requireNonEmptyString(map['displayName']);
    final rawImageUrl = map['profileImageUrl'];
    if (rawImageUrl != null && rawImageUrl is! String) {
      throw const MalformedResponseException();
    }
    final imageUrl = rawImageUrl is String && rawImageUrl.trim().isNotEmpty
        ? rawImageUrl.trim()
        : null;

    final createdAt = _requireUtcDateTime(map['createdAt']);
    final updatedAt = _requireUtcDateTime(map['updatedAt']);

    return UserProfile(
      displayName: displayName,
      profileImageUrl: imageUrl,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  String toString() =>
      'UserProfile(displayName: $displayName, hasImage: ${profileImageUrl != null})';
}

/// Immutable observable snapshot of the current ARAN authentication session.
///
/// Secrets such as access tokens and refresh tokens are never exposed in
/// [toString] or serialized by this state object.
class AuthSessionState {
  final AuthStatus status;
  final String? userId;
  final List<String> roles;
  final UserProfile? profile;
  final DateTime? accessTokenExpiresAtUtc;
  final DateTime? absoluteExpiresAtUtc;
  final String? errorMessage;
  final bool? remoteLogoutConfirmed;

  const AuthSessionState({
    required this.status,
    this.userId,
    this.roles = const [],
    this.profile,
    this.accessTokenExpiresAtUtc,
    this.absoluteExpiresAtUtc,
    this.errorMessage,
    this.remoteLogoutConfirmed,
  });

  const AuthSessionState.initializing()
    : this(status: AuthStatus.initializing);

  const AuthSessionState.unauthenticated({
    String? errorMessage,
    bool? remoteLogoutConfirmed,
  }) : this(
         status: AuthStatus.unauthenticated,
         errorMessage: errorMessage,
         remoteLogoutConfirmed: remoteLogoutConfirmed,
       );

  const AuthSessionState.guest() : this(status: AuthStatus.guest);

  bool get isInitializing => status == AuthStatus.initializing;
  bool get isRestoring => status == AuthStatus.restoringSession;
  bool get isAuthenticating => status == AuthStatus.authenticating;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated &&
      userId != null &&
      userId!.isNotEmpty &&
      roles.isNotEmpty;
  bool get isGuest => status == AuthStatus.guest;

  AuthSessionState copyWith({
    AuthStatus? status,
    String? userId,
    bool clearUserId = false,
    List<String>? roles,
    UserProfile? profile,
    bool clearProfile = false,
    DateTime? accessTokenExpiresAtUtc,
    bool clearAccessExpiry = false,
    DateTime? absoluteExpiresAtUtc,
    bool clearAbsoluteExpiry = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? remoteLogoutConfirmed,
    bool clearRemoteLogoutConfirmed = false,
  }) {
    return AuthSessionState(
      status: status ?? this.status,
      userId: clearUserId ? null : (userId ?? this.userId),
      roles: roles ?? this.roles,
      profile: clearProfile ? null : (profile ?? this.profile),
      accessTokenExpiresAtUtc: clearAccessExpiry
          ? null
          : (accessTokenExpiresAtUtc ?? this.accessTokenExpiresAtUtc),
      absoluteExpiresAtUtc: clearAbsoluteExpiry
          ? null
          : (absoluteExpiresAtUtc ?? this.absoluteExpiresAtUtc),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      remoteLogoutConfirmed: clearRemoteLogoutConfirmed
          ? null
          : (remoteLogoutConfirmed ?? this.remoteLogoutConfirmed),
    );
  }

  @override
  String toString() =>
      'AuthSessionState(status: ${status.name}, userId: $userId, roles: $roles, hasProfile: ${profile != null})';
}

String _requireNonEmptyString(dynamic value) {
  if (value is! String || value.trim().isEmpty) {
    throw const MalformedResponseException();
  }
  return value.trim();
}

DateTime _requireUtcDateTime(dynamic value) {
  if (value is! String || value.trim().isEmpty) {
    throw const MalformedResponseException();
  }
  final parsed = DateTime.tryParse(value.trim());
  if (parsed == null) {
    throw const MalformedResponseException();
  }
  return parsed.toUtc();
}
