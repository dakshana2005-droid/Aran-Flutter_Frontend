import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../models/registration_models.dart';
import '../repositories/auth_repository.dart';
import 'registration_state.dart';

/// Riverpod provider for customer registration workflow orchestration.
final registrationControllerProvider =
    Provider.autoDispose<RegistrationController>((ref) {
      final repository = ref.watch(authRepositoryProvider);
      final controller = RegistrationController(repository: repository);
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Orchestrates ordinary customer (`normal_user`) registration against
/// `POST /api/auth/register`.
///
/// Enforces single-flight submission, maps backend validation/conflict/rate-limit
/// errors into [RegistrationState], and produces a sanitized
/// [RegistrationContext] without retaining passwords.
class RegistrationController extends ChangeNotifier {
  final AuthRepository repository;

  RegistrationState _state = const RegistrationState.idle();
  CancelToken? _activeCancelToken;
  int _epoch = 0;
  bool _disposed = false;

  RegistrationController({required this.repository});

  RegistrationState get state => _state;

  /// Submits ordinary customer registration (`role: normal_user`).
  ///
  /// Returns the sanitized [RegistrationContext] on HTTP 201, or `null` if
  /// already submitting, cancelled, or failed.
  Future<RegistrationContext?> submitCustomerRegistration({
    required String email,
    required String password,
    required String displayName,
    required String mobileNumber,
    required bool acceptTerms,
    required bool acceptPrivacy,
    String? providerSpecialization,
    int? providerExperienceYears,
    String? providerServiceArea,
    String? providerDescription,
  }) async {
    if (_state.isSubmitting) {
      return null;
    }

    if (!acceptTerms || !acceptPrivacy) {
      _setState(
        const RegistrationState(
          status: RegistrationStatus.validationFailure,
          errorMessage: 'Please agree to the Terms & Privacy Policy to continue.',
        ),
      );
      return null;
    }

    final callEpoch = ++_epoch;
    _activeCancelToken?.cancel('Superseded by new registration request.');
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    _setState(
      const RegistrationState(
        status: RegistrationStatus.submitting,
        fieldErrors: {},
      ),
    );

    final request = RegisterRequest(
      email: email,
      password: password,
      displayName: displayName,
      role: 'normal_user',
      mobileNumber: mobileNumber,
      acceptTerms: acceptTerms,
      acceptPrivacy: acceptPrivacy,
      providerSpecialization: providerSpecialization,
      providerExperienceYears: providerExperienceYears,
      providerServiceArea: providerServiceArea,
      providerDescription: providerDescription,
    );

    try {
      final response = await repository.register(
        request: request,
        cancelToken: cancelToken,
      );
      if (_disposed || _epoch != callEpoch) {
        return null;
      }

      final context = RegistrationContext(
        userId: response.userId,
        email: email.trim(),
        displayName: displayName.trim(),
        mobileNumber: mobileNumber.trim(),
        role: response.role,
        accountStatus: response.accountStatus,
      );

      _setState(
        RegistrationState(
          status: response.verificationRequired
              ? RegistrationStatus.verificationRequired
              : RegistrationStatus.accepted,
          context: context,
        ),
      );
      return context;
    } on AppException catch (error) {
      if (_disposed || _epoch != callEpoch || error is RequestCancelledException) {
        return null;
      }
      _setState(_mapErrorToState(error));
      return null;
    } catch (_) {
      if (_disposed || _epoch != callEpoch) {
        return null;
      }
      _setState(
        const RegistrationState(
          status: RegistrationStatus.temporaryFailure,
          errorMessage: 'Registration could not be completed. Please try again.',
        ),
      );
      return null;
    } finally {
      if (identical(_activeCancelToken, cancelToken)) {
        _activeCancelToken = null;
      }
    }
  }

  void clearError() {
    if (_state.errorMessage == null && _state.fieldErrors.isEmpty) return;
    _setState(_state.copyWith(clearErrorMessage: true, fieldErrors: const {}));
  }

  void reset() {
    _epoch++;
    _activeCancelToken?.cancel('Registration reset.');
    _activeCancelToken = null;
    _setState(const RegistrationState.idle());
  }

  RegistrationState _mapErrorToState(AppException error) {
    if (error is ValidationException) {
      return RegistrationState(
        status: RegistrationStatus.validationFailure,
        errorMessage: error.message,
        fieldErrors: error.fieldErrors,
      );
    }
    if (error is ConflictException) {
      return RegistrationState(
        status: RegistrationStatus.validationFailure,
        errorMessage: error.message,
      );
    }
    return RegistrationState(
      status: RegistrationStatus.temporaryFailure,
      errorMessage: error.message,
    );
  }

  void _setState(RegistrationState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _activeCancelToken?.cancel('RegistrationController disposed.');
    _activeCancelToken = null;
    super.dispose();
  }
}
