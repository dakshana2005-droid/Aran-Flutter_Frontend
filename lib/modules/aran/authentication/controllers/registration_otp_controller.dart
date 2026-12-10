import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/validators.dart';
import '../models/registration_models.dart';
import '../repositories/auth_repository.dart';
import 'registration_otp_state.dart';

/// Signature for creating periodic 1-second countdown timers (injectable for tests).
typedef PeriodicTimerFactory =
    Timer Function(Duration period, void Function(Timer timer) callback);

/// Riverpod provider for registration email OTP verification and resend.
final registrationOtpControllerProvider = Provider.autoDispose
    .family<RegistrationOtpController, int>((ref, cooldownSeconds) {
      final repository = ref.watch(authRepositoryProvider);
      final controller = RegistrationOtpController(
        repository: repository,
        cooldownSeconds: cooldownSeconds,
      );
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Orchestrates 6-digit email OTP verification (`POST /api/auth/register/verify-otp`)
/// and resend (`POST /api/auth/register/resend-otp`) with a 60-second cooldown.
class RegistrationOtpController extends ChangeNotifier {
  static const int defaultCooldownSeconds = 60;

  final AuthRepository repository;
  final int _cooldownSeconds;
  final PeriodicTimerFactory _timerFactory;

  RegistrationOtpState _state;
  Timer? _countdownTimer;
  CancelToken? _activeCancelToken;
  int _epoch = 0;
  bool _disposed = false;

  RegistrationOtpController({
    required this.repository,
    int cooldownSeconds = defaultCooldownSeconds,
    PeriodicTimerFactory? timerFactory,
    bool startInitialCooldown = true,
  }) : _cooldownSeconds = cooldownSeconds,
       _timerFactory = timerFactory ?? Timer.periodic,
       _state = RegistrationOtpState(secondsRemaining: cooldownSeconds) {
    if (startInitialCooldown && cooldownSeconds > 0) {
      startCooldown(cooldownSeconds);
    }
  }

  RegistrationOtpState get state => _state;

  /// Starts or restarts the resend cooldown timer.
  void startCooldown([int? seconds]) {
    _countdownTimer?.cancel();
    final target = (seconds ?? _cooldownSeconds).clamp(0, 3600);
    _setState(_state.copyWith(secondsRemaining: target));
    if (target <= 0) {
      return;
    }
    _countdownTimer = _timerFactory(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      if (_state.secondsRemaining > 1) {
        _setState(
          _state.copyWith(secondsRemaining: _state.secondsRemaining - 1),
        );
      } else {
        timer.cancel();
        _setState(_state.copyWith(secondsRemaining: 0));
      }
    });
  }

  void clearError() {
    if (_state.errorMessage == null) return;
    _setState(_state.copyWith(clearErrorMessage: true));
  }

  /// Verifies the 6-digit email OTP against the backend.
  ///
  /// Returns `true` only when the backend returns HTTP 200 OK.
  Future<bool> verifyOtp({
    required String email,
    required String otp,
  }) async {
    if (_state.isBusy) return false;

    final otpError = AppValidators.otp(otp);
    if (otpError != null) {
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.failed,
          errorMessage: otpError,
          clearInfoMessage: true,
        ),
      );
      return false;
    }

    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty) {
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.failed,
          errorMessage: 'Registration email context is missing.',
          clearInfoMessage: true,
        ),
      );
      return false;
    }

    final callEpoch = ++_epoch;
    _activeCancelToken?.cancel('Superseded by new OTP verification.');
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    _setState(
      _state.copyWith(
        status: RegistrationOtpStatus.verifying,
        clearErrorMessage: true,
        clearInfoMessage: true,
      ),
    );

    try {
      final response = await repository.verifyRegistrationOtp(
        request: RegistrationOtpVerifyRequest(email: trimmedEmail, otp: otp),
        cancelToken: cancelToken,
      );
      if (_disposed || _epoch != callEpoch) return false;

      _countdownTimer?.cancel();
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.verified,
          infoMessage: response.message,
          clearErrorMessage: true,
        ),
      );
      return true;
    } on AppException catch (error) {
      if (_disposed ||
          _epoch != callEpoch ||
          error is RequestCancelledException) {
        return false;
      }
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.failed,
          errorMessage: error.message,
          clearInfoMessage: true,
        ),
      );
      return false;
    } catch (_) {
      if (_disposed || _epoch != callEpoch) return false;
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.failed,
          errorMessage: 'Verification could not be completed. Please try again.',
          clearInfoMessage: true,
        ),
      );
      return false;
    } finally {
      if (identical(_activeCancelToken, cancelToken)) {
        _activeCancelToken = null;
      }
    }
  }

  /// Requests a registration email OTP resend when the cooldown has elapsed.
  ///
  /// Returns `true` when the backend accepts the request (HTTP 202 Accepted).
  Future<bool> resendOtp({required String email}) async {
    if (!_state.canResend) return false;

    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty) {
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.failed,
          errorMessage: 'Registration email context is missing.',
        ),
      );
      return false;
    }

    final callEpoch = ++_epoch;
    _activeCancelToken?.cancel('Superseded by new OTP resend.');
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    _setState(
      _state.copyWith(
        status: RegistrationOtpStatus.resending,
        clearErrorMessage: true,
        clearInfoMessage: true,
      ),
    );

    try {
      final response = await repository.resendRegistrationOtp(
        request: RegistrationOtpResendRequest(email: trimmedEmail),
        cancelToken: cancelToken,
      );
      if (_disposed || _epoch != callEpoch) return false;

      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.idle,
          infoMessage: response.message,
          clearErrorMessage: true,
        ),
      );
      startCooldown(_cooldownSeconds);
      return true;
    } on RateLimitException catch (error) {
      if (_disposed || _epoch != callEpoch) return false;
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.failed,
          errorMessage: error.message,
          clearInfoMessage: true,
        ),
      );
      startCooldown(_cooldownSeconds);
      return false;
    } on AppException catch (error) {
      if (_disposed ||
          _epoch != callEpoch ||
          error is RequestCancelledException) {
        return false;
      }
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.failed,
          errorMessage: error.message,
          clearInfoMessage: true,
        ),
      );
      return false;
    } catch (_) {
      if (_disposed || _epoch != callEpoch) return false;
      _setState(
        _state.copyWith(
          status: RegistrationOtpStatus.failed,
          errorMessage: 'Could not request a new code. Please try again.',
          clearInfoMessage: true,
        ),
      );
      return false;
    } finally {
      if (identical(_activeCancelToken, cancelToken)) {
        _activeCancelToken = null;
      }
    }
  }

  void _setState(RegistrationOtpState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _activeCancelToken?.cancel('RegistrationOtpController disposed.');
    _activeCancelToken = null;
    super.dispose();
  }
}
