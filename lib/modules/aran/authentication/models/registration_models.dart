import '../../../../core/errors/app_exception.dart';

/// Request payload for `POST /api/auth/register` (ordinary customer only).
class RegisterRequest {
  final String email;
  final String password;
  final String displayName;
  final String role;
  final String mobileNumber;
  final bool acceptTerms;
  final bool acceptPrivacy;

  /// Optional provider details; when present the backend creates the pending
  /// provider application with the account.
  final String? providerSpecialization;
  final int? providerExperienceYears;
  final String? providerServiceArea;
  final String? providerDescription;

  const RegisterRequest({
    required this.email,
    required this.password,
    required this.displayName,
    this.role = 'normal_user',
    required this.mobileNumber,
    required this.acceptTerms,
    required this.acceptPrivacy,
    this.providerSpecialization,
    this.providerExperienceYears,
    this.providerServiceArea,
    this.providerDescription,
  });

  Map<String, dynamic> toJson() => {
    'email': email.trim(),
    'password': password,
    'displayName': displayName.trim(),
    'role': role.trim(),
    'mobileNumber': mobileNumber.trim(),
    'acceptTerms': acceptTerms,
    'acceptPrivacy': acceptPrivacy,
    if (providerSpecialization != null)
      'providerSpecialization': providerSpecialization!.trim(),
    if (providerExperienceYears != null)
      'providerExperienceYears': providerExperienceYears,
    if (providerServiceArea != null)
      'providerServiceArea': providerServiceArea!.trim(),
    if (providerDescription != null)
      'providerDescription': providerDescription!.trim(),
  };

  @override
  String toString() =>
      'RegisterRequest(email: [PROTECTED], displayName: $displayName, role: $role, acceptTerms: $acceptTerms, acceptPrivacy: $acceptPrivacy, password: [PROTECTED])';
}

/// Response returned by `POST /api/auth/register` (HTTP 201 Created).
class RegisterResponse {
  final String userId;
  final String role;
  final String accountStatus;
  final bool verificationRequired;

  const RegisterResponse({
    required this.userId,
    required this.role,
    required this.accountStatus,
    required this.verificationRequired,
  });

  factory RegisterResponse.fromJson(dynamic json) {
    if (json is! Map) {
      throw const MalformedResponseException();
    }
    final map = json.map((k, v) => MapEntry(k.toString(), v));

    final userId = _requireNonEmptyString(map['userId']);
    final role = _requireNonEmptyString(map['role']);
    final accountStatus = _requireNonEmptyString(map['accountStatus']);
    final verificationRequired = map['verificationRequired'];
    if (verificationRequired is! bool) {
      throw const MalformedResponseException();
    }

    return RegisterResponse(
      userId: userId,
      role: role,
      accountStatus: accountStatus,
      verificationRequired: verificationRequired,
    );
  }

  @override
  String toString() =>
      'RegisterResponse(userId: $userId, role: $role, accountStatus: $accountStatus, verificationRequired: $verificationRequired)';
}

/// Request payload for `POST /api/auth/register/verify-otp`.
class RegistrationOtpVerifyRequest {
  final String email;
  final String otp;

  const RegistrationOtpVerifyRequest({
    required this.email,
    required this.otp,
  });

  Map<String, dynamic> toJson() => {
    'email': email.trim(),
    'otp': otp.trim(),
  };

  @override
  String toString() =>
      'RegistrationOtpVerifyRequest(email: [PROTECTED], otp: [PROTECTED])';
}

/// Request payload for `POST /api/auth/register/resend-otp`.
class RegistrationOtpResendRequest {
  final String email;

  const RegistrationOtpResendRequest({required this.email});

  Map<String, dynamic> toJson() => {'email': email.trim()};

  @override
  String toString() => 'RegistrationOtpResendRequest(email: [PROTECTED])';
}

/// Generic message response returned by registration OTP endpoints.
class RegistrationMessageResponse {
  final String message;

  const RegistrationMessageResponse({required this.message});

  factory RegistrationMessageResponse.fromJson(dynamic json) {
    if (json is! Map) {
      throw const MalformedResponseException();
    }
    final map = json.map((k, v) => MapEntry(k.toString(), v));
    return RegistrationMessageResponse(
      message: _requireNonEmptyString(map['message']),
    );
  }
}

/// Non-sensitive registration context passed from registration to OTP
/// verification and account success. Never contains passwords, OTPs, or NICs.
class RegistrationContext {
  final String userId;
  final String email;
  final String displayName;
  final String mobileNumber;
  final String role;
  final String accountStatus;

  const RegistrationContext({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.mobileNumber,
    this.role = 'normal_user',
    this.accountStatus = 'pending',
  });

  /// Returns a privacy-masked email string for UI display (e.g. `k***l@example.com`).
  String get maskedEmail {
    final trimmed = email.trim();
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 1) return trimmed;
    final local = trimmed.substring(0, atIndex);
    final domain = trimmed.substring(atIndex);
    if (local.length == 2) {
      return '${local[0]}*$domain';
    }
    return '${local[0]}***${local[local.length - 1]}$domain';
  }

  @override
  String toString() =>
      'RegistrationContext(userId: $userId, email: $maskedEmail, role: $role, accountStatus: $accountStatus)';
}

String _requireNonEmptyString(dynamic value) {
  if (value is! String || value.trim().isEmpty) {
    throw const MalformedResponseException();
  }
  return value.trim();
}
