import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/security/auth_session_service.dart';
import '../../../../core/utils/validators.dart';
import 'login_state.dart';

/// Riverpod provider for [LoginController].
final loginControllerProvider = Provider.autoDispose<LoginController>((ref) {
  // Ensure AuthRepository is initialized and attached to AuthSessionService.
  ref.watch(authRepositoryProvider);
  final sessionService = ref.watch(authSessionServiceProvider);
  final controller = LoginController(sessionService: sessionService);
  ref.onDispose(controller.dispose);
  return controller;
});

/// Orchestrates email/password authentication through [AuthSessionService].
///
/// Prevents duplicate submissions, preserves exact passwords without trimming,
/// maps [AppException] failures into [LoginState], and guards against stale
/// asynchronous completions after cancellation or disposal.
class LoginController extends ChangeNotifier {
  final AuthSessionService sessionService;

  LoginState _state = const LoginState.idle();
  int _epoch = 0;
  bool _disposed = false;

  LoginController({required this.sessionService});

  LoginState get state => _state;

  /// Attempts authentication with [email] and exact [password].
  ///
  /// Returns `true` only when a verified authenticated session is established.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (_state.isSubmitting) {
      return false;
    }

    final emailError = AppValidators.email(email);
    if (emailError != null) {
      _setState(
        LoginState(
          status: LoginStatus.validationFailure,
          errorMessage: emailError,
        ),
      );
      return false;
    }

    if (password.isEmpty) {
      _setState(
        const LoginState(
          status: LoginStatus.validationFailure,
          errorMessage: 'Please enter your password',
        ),
      );
      return false;
    }

    final callEpoch = ++_epoch;
    _setState(const LoginState(status: LoginStatus.submitting));

    try {
      final sessionState = await sessionService.login(
        email: email.trim(),
        password: password,
      );
      if (_disposed || _epoch != callEpoch) {
        return false;
      }

      if (sessionState.isAuthenticated) {
        _setState(const LoginState(status: LoginStatus.authenticated));
        return true;
      }

      _setState(
        LoginState(
          status: LoginStatus.authenticationFailure,
          errorMessage:
              sessionState.errorMessage ??
              'Authentication could not be completed. Please try again.',
        ),
      );
      return false;
    } on AppException catch (error) {
      if (_disposed || _epoch != callEpoch) {
        return false;
      }
      _setState(_mapErrorToState(error));
      return false;
    } catch (_) {
      if (_disposed || _epoch != callEpoch) {
        return false;
      }
      _setState(
        const LoginState(
          status: LoginStatus.temporaryFailure,
          errorMessage: 'Login could not be completed. Please try again.',
        ),
      );
      return false;
    }
  }

  void clearError() {
    if (_state.errorMessage == null) return;
    _setState(_state.copyWith(clearErrorMessage: true));
  }

  void reset() {
    _epoch++;
    _setState(const LoginState.idle());
  }

  LoginState _mapErrorToState(AppException error) {
    if (error is ValidationException) {
      return LoginState(
        status: LoginStatus.validationFailure,
        errorMessage: error.message,
      );
    }
    if (error is UnauthorizedException || error is ForbiddenException) {
      return LoginState(
        status: LoginStatus.authenticationFailure,
        errorMessage: error.message,
      );
    }
    return LoginState(
      status: LoginStatus.temporaryFailure,
      errorMessage: error.message,
    );
  }

  void _setState(LoginState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    super.dispose();
  }
}
