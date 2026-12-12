import 'package:dio/dio.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../models/auth_models.dart';
import '../models/registration_models.dart';

/// Repository encapsulating ARAN authentication and profile API calls.
///
/// Reuses the shared [ApiClient] and never stores credentials or drives UI
/// navigation directly.
class AuthRepository {
  static const String registerPath = '/auth/register';
  static const String registerVerifyOtpPath = '/auth/register/verify-otp';
  static const String registerResendOtpPath = '/auth/register/resend-otp';
  static const String loginPath = '/auth/login';
  static const String externalLoginPath = '/auth/external';
  static const String refreshPath = '/auth/refresh';
  static const String logoutPath = '/auth/logout';
  static const String profileMePath = '/profiles/me';
  static const String profileMeImagePath = '/profiles/me/image';

  final ApiClient _apiClient;

  const AuthRepository({required this._apiClient});

  /// Registers a new ordinary customer (`normal_user`) via `POST /api/auth/register`.
  Future<RegisterResponse> register({
    required RegisterRequest request,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<RegisterResponse>(
      registerPath,
      data: request.toJson(),
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: RegisterResponse.fromJson,
    );

    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Verifies a 6-digit email registration OTP via `POST /api/auth/register/verify-otp`.
  Future<RegistrationMessageResponse> verifyRegistrationOtp({
    required RegistrationOtpVerifyRequest request,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<RegistrationMessageResponse>(
      registerVerifyOtpPath,
      data: request.toJson(),
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: RegistrationMessageResponse.fromJson,
    );

    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Requests a registration email OTP resend via `POST /api/auth/register/resend-otp`.
  Future<RegistrationMessageResponse> resendRegistrationOtp({
    required RegistrationOtpResendRequest request,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.post<RegistrationMessageResponse>(
      registerResendOtpPath,
      data: request.toJson(),
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: RegistrationMessageResponse.fromJson,
    );

    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Authenticates with email and password via `POST /api/auth/login`.
  Future<LoginResponse> login({
    required String email,
    required String password,
    CancelToken? cancelToken,
  }) async {
    final request = LoginRequest(email: email, password: password);
    final response = await _apiClient.post<LoginResponse>(
      loginPath,
      data: request.toJson(),
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: LoginResponse.fromJson,
    );

    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Signs in with a Google or Facebook token via `POST /api/auth/external`.
  ///
  /// The server verifies the token with the provider and returns the same
  /// session tokens as [login].
  Future<LoginResponse> loginExternal({
    required String provider,
    required String token,
    CancelToken? cancelToken,
  }) async {
    final request = ExternalLoginRequest(provider: provider, token: token);
    final response = await _apiClient.post<LoginResponse>(
      externalLoginPath,
      data: request.toJson(),
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: LoginResponse.fromJson,
    );

    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Rotates a mobile refresh token via `POST /api/auth/refresh`.
  Future<LoginResponse> refresh({
    required String refreshToken,
    CancelToken? cancelToken,
  }) async {
    final request = RefreshTokenRequest(refreshToken: refreshToken);
    final response = await _apiClient.post<LoginResponse>(
      refreshPath,
      data: request.toJson(),
      requiresAuth: false,
      cancelToken: cancelToken,
      decoder: LoginResponse.fromJson,
    );

    final data = response.data;
    if (data == null ||
        data.refreshToken == null ||
        data.refreshToken!.trim().isEmpty) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Revokes the active session on the backend via `POST /api/auth/logout`.
  Future<void> logout({CancelToken? cancelToken}) async {
    await _apiClient.post<void>(
      logoutPath,
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }

  /// Fetches the authenticated user's profile via `GET /api/profiles/me`.
  Future<UserProfile> getMyProfile({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<UserProfile>(
      profileMePath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: UserProfile.fromJson,
    );

    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Updates the authenticated user's display name via `PUT /api/profiles/me`.
  Future<UserProfile> updateMyProfile({
    required String displayName,
    String? mobileNumber,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.put<UserProfile>(
      profileMePath,
      data: {
        'displayName': displayName.trim(),
        if (mobileNumber != null) 'mobileNumber': mobileNumber.trim(),
      },
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: UserProfile.fromJson,
    );

    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }

  /// Updates the authenticated user's profile image URL via
  /// `PATCH /api/profiles/me/image`.
  Future<UserProfile> updateMyProfileImage({
    String? profileImageUrl,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.patch<UserProfile>(
      profileMeImagePath,
      data: {'profileImageUrl': profileImageUrl},
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: UserProfile.fromJson,
    );

    final data = response.data;
    if (data == null) {
      throw const MalformedResponseException();
    }
    return data;
  }
}
