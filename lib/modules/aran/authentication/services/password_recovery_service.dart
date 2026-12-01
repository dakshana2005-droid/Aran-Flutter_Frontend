import 'package:flutter/foundation.dart';

/// In-memory session state for the ARAN password recovery flow.
///
/// Sensitive values such as [recoveryToken] are kept strictly in memory,
/// never serialized to URLs, logs, or unprotected persistent storage.
class PasswordRecoverySession {
  String email;
  String? recoveryToken;
  final bool isDebugPreview;
  bool isCompleted;

  PasswordRecoverySession({
    required this.email,
    this.recoveryToken,
    bool isDebugPreview = false,
    this.isCompleted = false,
  }) : isDebugPreview = kDebugMode && isDebugPreview;

  /// Creates an in-memory debug-only preview session.
  ///
  /// Throws a [StateError] if called outside debug builds.
  factory PasswordRecoverySession.debugPreview({required String email}) {
    if (!kDebugMode) {
      throw StateError('Debug preview is disabled outside debug builds.');
    }
    return PasswordRecoverySession(
      email: email.trim(),
      isDebugPreview: true,
    );
  }

  /// Whether this session holds a non-empty server-issued recovery token.
  bool get hasServerAuthorization =>
      (recoveryToken != null && recoveryToken!.trim().isNotEmpty) &&
      !isCompleted;

  /// Whether this session is permitted to access the reset password step.
  bool get canAccessResetStep =>
      email.trim().isNotEmpty &&
      !isCompleted &&
      (hasServerAuthorization || (kDebugMode && isDebugPreview));

  /// Whether this session is permitted to access the success screen.
  bool get canAccessSuccessStep =>
      isCompleted || (kDebugMode && isDebugPreview);

  /// Clears sensitive in-memory recovery state.
  void clear() {
    recoveryToken = null;
    isCompleted = true;
  }

  /// Masks an email address for display (e.g. `jo***@example.com`).
  static String maskEmail(String rawEmail) {
    final trimmed = rawEmail.trim();
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0 || atIndex == trimmed.length - 1) {
      return trimmed;
    }
    final local = trimmed.substring(0, atIndex);
    final domain = trimmed.substring(atIndex);
    if (local.length <= 2) {
      return '${local[0]}***$domain';
    }
    return '${local.substring(0, 2)}***$domain';
  }

  @override
  String toString() =>
      'PasswordRecoverySession(email: ${maskEmail(email)}, '
      'hasToken: ${recoveryToken != null}, '
      'isDebugPreview: $isDebugPreview, '
      'isCompleted: $isCompleted)';
}

enum PasswordRecoveryRequestStatus {
  accepted,
  unavailable,
  error,
}

class PasswordRecoveryRequestResult {
  final PasswordRecoveryRequestStatus status;
  final String message;

  const PasswordRecoveryRequestResult({
    required this.status,
    required this.message,
  });

  bool get isAccepted => status == PasswordRecoveryRequestStatus.accepted;
  bool get isUnavailable => status == PasswordRecoveryRequestStatus.unavailable;
}

enum PasswordRecoveryVerifyStatus {
  verified,
  invalidCode,
  expiredCode,
  tooManyAttempts,
  unavailable,
  error,
}

class PasswordRecoveryVerifyResult {
  final PasswordRecoveryVerifyStatus status;
  final String? recoveryToken;
  final String message;

  const PasswordRecoveryVerifyResult({
    required this.status,
    this.recoveryToken,
    required this.message,
  });

  bool get isVerified =>
      status == PasswordRecoveryVerifyStatus.verified &&
      recoveryToken != null &&
      recoveryToken!.trim().isNotEmpty;

  bool get isUnavailable => status == PasswordRecoveryVerifyStatus.unavailable;
}

enum PasswordRecoveryResendStatus {
  sent,
  rateLimited,
  unavailable,
  error,
}

class PasswordRecoveryResendResult {
  final PasswordRecoveryResendStatus status;
  final int? cooldownSeconds;
  final String message;

  const PasswordRecoveryResendResult({
    required this.status,
    this.cooldownSeconds,
    required this.message,
  });

  bool get isSent => status == PasswordRecoveryResendStatus.sent;
  bool get isUnavailable => status == PasswordRecoveryResendStatus.unavailable;
}

enum PasswordRecoveryResetStatus {
  success,
  unauthorized,
  invalidPassword,
  unavailable,
  error,
}

class PasswordRecoveryResetResult {
  final PasswordRecoveryResetStatus status;
  final String message;

  const PasswordRecoveryResetResult({
    required this.status,
    required this.message,
  });

  bool get isSuccess => status == PasswordRecoveryResetStatus.success;
  bool get isUnavailable => status == PasswordRecoveryResetStatus.unavailable;
}

/// Service contract for server-controlled ARAN password recovery.
///
/// Production implementations must enforce:
/// - Server-controlled OTP generation and expiration
/// - Server-side attempt limits and resend rate limits
/// - Single-use recovery authorization token issued after OTP verification
/// - Session invalidation following password reset
abstract class PasswordRecoveryService {
  bool get isBackendIntegrated;

  Future<PasswordRecoveryRequestResult> requestOtp(String email);

  Future<PasswordRecoveryVerifyResult> verifyOtp({
    required String email,
    required String otp,
  });

  Future<PasswordRecoveryResendResult> resendOtp(String email);

  Future<PasswordRecoveryResetResult> resetPassword({
    required String email,
    required String recoveryToken,
    required String newPassword,
  });
}

/// Default fail-closed implementation used while backend password recovery
/// endpoints are pending integration.
class PendingPasswordRecoveryService implements PasswordRecoveryService {
  const PendingPasswordRecoveryService();

  @override
  bool get isBackendIntegrated => false;

  @override
  Future<PasswordRecoveryRequestResult> requestOtp(String email) async {
    return const PasswordRecoveryRequestResult(
      status: PasswordRecoveryRequestStatus.unavailable,
      message:
          'Password recovery service is pending backend integration. No verification email was sent.',
    );
  }

  @override
  Future<PasswordRecoveryVerifyResult> verifyOtp({
    required String email,
    required String otp,
  }) async {
    return const PasswordRecoveryVerifyResult(
      status: PasswordRecoveryVerifyStatus.unavailable,
      message:
          'Email OTP verification is pending backend integration. Code could not be verified.',
    );
  }

  @override
  Future<PasswordRecoveryResendResult> resendOtp(String email) async {
    return const PasswordRecoveryResendResult(
      status: PasswordRecoveryResendStatus.unavailable,
      message:
          'OTP resend service is pending backend integration. No verification email was sent.',
    );
  }

  @override
  Future<PasswordRecoveryResetResult> resetPassword({
    required String email,
    required String recoveryToken,
    required String newPassword,
  }) async {
    return const PasswordRecoveryResetResult(
      status: PasswordRecoveryResetStatus.unavailable,
      message:
          'Password update service is pending backend integration. Your password was not changed.',
    );
  }
}
