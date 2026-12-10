import '../models/registration_models.dart';

/// Lifecycle states for the customer registration workflow.
enum RegistrationStatus {
  idle,
  submitting,
  verificationRequired,
  accepted,
  validationFailure,
  temporaryFailure,
}

/// Immutable UI state for [RegistrationController].
class RegistrationState {
  final RegistrationStatus status;
  final RegistrationContext? context;
  final String? errorMessage;
  final Map<String, List<String>> fieldErrors;

  const RegistrationState({
    this.status = RegistrationStatus.idle,
    this.context,
    this.errorMessage,
    this.fieldErrors = const {},
  });

  const RegistrationState.idle() : this(status: RegistrationStatus.idle);

  bool get isSubmitting => status == RegistrationStatus.submitting;

  RegistrationState copyWith({
    RegistrationStatus? status,
    RegistrationContext? context,
    bool clearContext = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    Map<String, List<String>>? fieldErrors,
  }) {
    return RegistrationState(
      status: status ?? this.status,
      context: clearContext ? null : (context ?? this.context),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      fieldErrors: fieldErrors ?? this.fieldErrors,
    );
  }
}
