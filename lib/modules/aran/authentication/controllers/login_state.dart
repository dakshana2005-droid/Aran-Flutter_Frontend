/// Lifecycle states for the ARAN email/password login workflow.
enum LoginStatus {
  idle,
  submitting,
  authenticated,
  validationFailure,
  authenticationFailure,
  temporaryFailure,
}

/// Immutable UI state for [LoginController].
///
/// Never stores raw passwords, access tokens, or refresh tokens.
class LoginState {
  final LoginStatus status;
  final String? errorMessage;

  const LoginState({
    this.status = LoginStatus.idle,
    this.errorMessage,
  });

  const LoginState.idle() : this(status: LoginStatus.idle);

  bool get isSubmitting => status == LoginStatus.submitting;
  bool get isAuthenticated => status == LoginStatus.authenticated;

  LoginState copyWith({
    LoginStatus? status,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return LoginState(
      status: status ?? this.status,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }
}
