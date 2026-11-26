/// Profile roles available during ARAN user registration.
enum RegistrationRole {
  customer,
  serviceProvider;

  String get id {
    switch (this) {
      case RegistrationRole.customer:
        return 'customer';
      case RegistrationRole.serviceProvider:
        return 'service_provider';
    }
  }

  String get displayName {
    switch (this) {
      case RegistrationRole.customer:
        return 'Customer';
      case RegistrationRole.serviceProvider:
        return 'Service Provider';
    }
  }

  static RegistrationRole? fromId(String? id) {
    if (id == null) return null;
    final normalized = id.toLowerCase().replaceAll(RegExp(r'[\s\-_]'), '');
    if (normalized == 'customer') return RegistrationRole.customer;
    if (normalized == 'serviceprovider' || normalized == 'provider') {
      return RegistrationRole.serviceProvider;
    }
    return null;
  }
}

/// In-memory registration draft holding user-entered details across
/// the registration steps (Details -> Verify -> Role).
///
/// Plain in-memory model that is never serialized to persistent storage
/// or exposed in URL query parameters.
class RegistrationDraft {
  final String fullName;
  final String phoneNumber;
  final String? email;
  final String password;
  final bool agreedToTerms;
  final String? selectedRole;

  const RegistrationDraft({
    required this.fullName,
    required this.phoneNumber,
    this.email,
    required this.password,
    required this.agreedToTerms,
    this.selectedRole,
  });

  /// Strongly typed profile role parsed from [selectedRole].
  RegistrationRole? get role => RegistrationRole.fromId(selectedRole);

  RegistrationDraft copyWith({
    String? fullName,
    String? phoneNumber,
    String? email,
    String? password,
    bool? agreedToTerms,
    String? selectedRole,
    RegistrationRole? role,
  }) {
    return RegistrationDraft(
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      password: password ?? this.password,
      agreedToTerms: agreedToTerms ?? this.agreedToTerms,
      selectedRole:
          role != null ? role.id : (selectedRole ?? this.selectedRole),
    );
  }

  /// Returns a sanitized copy of this draft with sensitive credentials cleared.
  RegistrationDraft sanitized() {
    return RegistrationDraft(
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      password: '',
      agreedToTerms: agreedToTerms,
      selectedRole: selectedRole,
    );
  }

  @override
  String toString() {
    return 'RegistrationDraft(fullName: $fullName, phoneNumber: $phoneNumber, email: $email, agreedToTerms: $agreedToTerms, selectedRole: $selectedRole, password: [PROTECTED])';
  }
}
