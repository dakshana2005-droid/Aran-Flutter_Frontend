/// Lifecycle states for email OTP verification and resend.
enum RegistrationOtpStatus {
  idle,
  verifying,
  resending,
  verified,
  failed,
}

/// Immutable UI state for [RegistrationOtpController].
class RegistrationOtpState {
  final RegistrationOtpStatus status;
  final int secondsRemaining;
  final String? errorMessage;
  final String? infoMessage;

  const RegistrationOtpState({
    this.status = RegistrationOtpStatus.idle,
    this.secondsRemaining = 60,
    this.errorMessage,
    this.infoMessage,
  });

  bool get isVerifying => status == RegistrationOtpStatus.verifying;
  bool get isResending => status == RegistrationOtpStatus.resending;
  bool get isBusy => isVerifying || isResending;
  bool get canResend => secondsRemaining <= 0 && !isBusy;

  RegistrationOtpState copyWith({
    RegistrationOtpStatus? status,
    int? secondsRemaining,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? infoMessage,
    bool clearInfoMessage = false,
  }) {
    return RegistrationOtpState(
      status: status ?? this.status,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfoMessage ? null : (infoMessage ?? this.infoMessage),
    );
  }
}
