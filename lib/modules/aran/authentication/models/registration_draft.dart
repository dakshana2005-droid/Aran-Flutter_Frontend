/// In-memory registration draft holding user-entered details across
/// the registration steps (Details -> Role -> Verify).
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

  RegistrationDraft copyWith({
    String? fullName,
    String? phoneNumber,
    String? email,
    String? password,
    bool? agreedToTerms,
    String? selectedRole,
  }) {
    return RegistrationDraft(
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      password: password ?? this.password,
      agreedToTerms: agreedToTerms ?? this.agreedToTerms,
      selectedRole: selectedRole ?? this.selectedRole,
    );
  }

  @override
  String toString() {
    return 'RegistrationDraft(fullName: $fullName, phoneNumber: $phoneNumber, email: $email, agreedToTerms: $agreedToTerms, selectedRole: $selectedRole, password: [PROTECTED])';
  }
}
