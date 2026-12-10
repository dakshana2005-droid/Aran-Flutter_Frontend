import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_active_delivery_screen.dart';
import 'volunteer_collection_confirmed_screen.dart';
import 'volunteer_confirm_delivery_screen.dart';
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell, VolunteerPickupProgressBar;
import 'volunteer_hub_handover_screen.dart'
    show
        VolunteerRequestCoordinatorRecoveryCallback,
        VolunteerVerifyHubHandoverCallback;
import 'volunteer_task_details_screen.dart'
    show VolunteerTaskProblemReportCallback, showVolunteerTaskProblemDialog;

/// Authorized server/service callback validating the donor's 6-digit code
/// and confirming collected donation quantities for [VolunteerPickupVerificationRequest].
typedef VolunteerVerifyPickupCodeCallback
    = Future<VolunteerPickupVerificationResult> Function(
  VolunteerPickupVerificationRequest request,
);

/// Optional supported recovery callback invoked from "Donor can't find the code?".
typedef VolunteerRequestDonorCodeRecoveryCallback
    = Future<VolunteerDonorCodeRecoveryResult> Function(
  VolunteerApplicationRecord volunteer,
  VolunteerTaskItem task,
);

/// Unified Screens 21 & 22: Verify Pickup (6-digit donor code entry,
/// incorrect-code error state, attempt tracking, quantity confirmation/editing,
/// and offline status reporting).
class VolunteerVerifyPickupScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final bool hasDurableOfflineSync;
  final int? initialRemainingAttempts;
  final VolunteerPickupQrToken? activeQrToken;
  final bool isQrVerified;
  final String? prefilledVerifiedCode;
  final VolunteerVerifyPickupCodeCallback? onVerifyPickupCode;
  final VolunteerRequestDonorCodeRecoveryCallback? onRequestDonorCodeRecovery;
  final VolunteerStartDeliveryCallback? onStartDelivery;
  final ValueListenable<VolunteerPickupLocationSample?>?
      simulatedDeliveryLocationListenable;
  final VolunteerDetectDeliveryLocationCallback? onDetectDeliveryLocation;
  final VolunteerStartDeliveryNavigationCallback? onStartDeliveryNavigation;
  final VolunteerMarkDeliveryArrivedCallback? onMarkDeliveryArrived;
  final VolunteerVerifyDeliveryCodeCallback? onVerifyDeliveryCode;
  final VolunteerRequestRecipientRecoveryCallback? onRequestRecipientRecovery;
  final VolunteerPickDeliveryPhotoCallback? onPickDeliveryPhoto;
  final VolunteerVerifyHubHandoverCallback? onVerifyHubHandover;
  final VolunteerRequestCoordinatorRecoveryCallback?
      onRequestCoordinatorRecovery;
  final VolunteerDeliveryCompletedCallback? onDeliveryCompleted;
  final ValueChanged<VolunteerTaskItem>? onBackToHome;
  final VolunteerTaskProblemReportCallback? onReportProblem;
  final ValueChanged<VolunteerTaskItem>? onTaskUpdated;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;
  final DateTime Function()? nowProvider;

  const VolunteerVerifyPickupScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.hasDurableOfflineSync = false,
    this.initialRemainingAttempts,
    this.activeQrToken,
    this.isQrVerified = false,
    this.prefilledVerifiedCode,
    this.onVerifyPickupCode,
    this.onRequestDonorCodeRecovery,
    this.onStartDelivery,
    this.simulatedDeliveryLocationListenable,
    this.onDetectDeliveryLocation,
    this.onStartDeliveryNavigation,
    this.onMarkDeliveryArrived,
    this.onVerifyDeliveryCode,
    this.onRequestRecipientRecovery,
    this.onPickDeliveryPhoto,
    this.onVerifyHubHandover,
    this.onRequestCoordinatorRecovery,
    this.onDeliveryCompleted,
    this.onBackToHome,
    this.onReportProblem,
    this.onTaskUpdated,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.nowProvider,
  });

  @override
  State<VolunteerVerifyPickupScreen> createState() =>
      _VolunteerVerifyPickupScreenState();
}

class _VolunteerVerifyPickupScreenState
    extends State<VolunteerVerifyPickupScreen> {
  static const Color _errorBg = Color(0xFFFEEEEE);
  static const Color _errorInk = Color(0xFF991B1B);
  static const int _codeLength = kVolunteerPickupVerificationCodeLength;

  final List<TextEditingController> _codeControllers = List.generate(
    _codeLength,
    (_) => TextEditingController(),
  );
  final List<String> _previousBoxTexts = List.filled(_codeLength, '');
  late final List<FocusNode> _codeFocusNodes;

  late VolunteerTaskItem _task;
  late List<VolunteerCollectionQuantityEntry> _quantityEntries;
  bool _isQuantityConfirmed = false;
  bool _hasCodeError = false;
  String? _lastRejectedCode;
  String? _codeErrorMessage;
  String? _syncStatusMessage;
  int? _remainingAttempts;
  bool _isLockedOut = false;
  bool _isSubmitting = false;
  bool _isReportingProblem = false;
  late String _idempotencyKey;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  String get _volunteerId =>
      widget.applicationRecord.volunteerId?.trim() ?? '';

  bool get _isAuthorized =>
      widget.applicationRecord.canAccessVolunteerDashboard &&
      _task.isAssigned &&
      _volunteerId.isNotEmpty;

  bool get _isAlreadyCollected =>
      _task.pickupStage == VolunteerPickupStage.collected ||
      _task.collectionConfirmation != null;

  bool get _isSimulatedPreview =>
      widget.applicationRecord.isSimulatedPreview ||
      _task.isSimulatedPreviewData;

  String get _enteredCode => _codeControllers.map((c) => c.text).join();

  bool get _hasCompleteCode =>
      _enteredCode.length == _codeLength &&
      RegExp(r'^\d{6}$').hasMatch(_enteredCode);

  bool get _hasValidQuantities =>
      _quantityEntries.isNotEmpty &&
      _quantityEntries.every((entry) => entry.collectedQuantity > 0);

  bool get _isRejectedCodeUnchanged =>
      _hasCodeError &&
      _lastRejectedCode != null &&
      _enteredCode == _lastRejectedCode;

  bool get _canConfirmCollection =>
      _isAuthorized &&
      !_isAlreadyCollected &&
      !_isLockedOut &&
      !_isSubmitting &&
      !_isRejectedCodeUnchanged &&
      (widget.isQrVerified || _hasCompleteCode) &&
      _hasValidQuantities &&
      _isQuantityConfirmed;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _quantityEntries = _buildInitialQuantityEntries(_task);
    _idempotencyKey = _generateIdempotencyKey();

    final session = VolunteerPickupVerificationSessionStore.instance;
    if (_volunteerId.isNotEmpty) {
      _remainingAttempts =
          session.remainingAttemptsFor(_task.id, _volunteerId) ??
              widget.initialRemainingAttempts;
      _isLockedOut = session.isLockedFor(_task.id, _volunteerId) ||
          (_remainingAttempts != null && _remainingAttempts! <= 0);
      if (_isLockedOut) {
        _hasCodeError = true;
        _codeErrorMessage = _l10n.verificationAttemptsExhaustedError;
      }
    } else {
      _remainingAttempts = widget.initialRemainingAttempts;
    }

    _codeFocusNodes = List.generate(
      _codeLength,
      (index) => FocusNode(
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace &&
              _codeControllers[index].text.isEmpty &&
              index > 0) {
            _codeControllers[index - 1].clear();
            _previousBoxTexts[index - 1] = '';
            _codeFocusNodes[index - 1].requestFocus();
            _clearTransientErrorsAfterInput();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
      ),
    );
    for (final node in _codeFocusNodes) {
      node.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    for (final node in _codeFocusNodes) {
      node.removeListener(_onFocusChanged);
      node.dispose();
    }
    for (final controller in _codeControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  List<VolunteerCollectionQuantityEntry> _buildInitialQuantityEntries(
    VolunteerTaskItem task,
  ) {
    final confirmed = task.collectionConfirmation;
    if (confirmed != null && confirmed.items.isNotEmpty) {
      return confirmed.items;
    }
    return task.resolvedDonationItems
        .map(
          (item) => VolunteerCollectionQuantityEntry(
            itemId: item.id,
            itemName: item.name,
            unit: item.unit,
            expectedQuantity: item.expectedQuantity,
            collectedQuantity: item.expectedQuantity,
          ),
        )
        .toList(growable: false);
  }

  String _generateIdempotencyKey() =>
      'pickup_${_task.id}_${_volunteerId}_${_now().millisecondsSinceEpoch}';

  void _clearTransientErrorsAfterInput() {
    if (!mounted) return;
    setState(() {
      _syncStatusMessage = null;
      if (!_isLockedOut) {
        _hasCodeError = false;
        _codeErrorMessage = null;
      }
      _idempotencyKey = _generateIdempotencyKey();
    });
  }

  void _handleDigitChanged(int index, String rawValue) {
    final digits = rawValue.replaceAll(RegExp(r'\D'), '');
    final prev = _previousBoxTexts[index];

    if (digits.isEmpty) {
      if (_codeControllers[index].text.isNotEmpty) {
        _codeControllers[index].clear();
      }
      _previousBoxTexts[index] = '';
      _clearTransientErrorsAfterInput();
      return;
    }

    if (digits.length >= _codeLength) {
      for (var i = 0; i < _codeLength; i++) {
        final ch = digits[i];
        _codeControllers[i].value = TextEditingValue(
          text: ch,
          selection: const TextSelection.collapsed(offset: 1),
        );
        _previousBoxTexts[i] = ch;
      }
      _codeFocusNodes[_codeLength - 1].unfocus();
    } else if (digits.length > 1) {
      if (prev.length == 1 && digits.length == 2) {
        // User typed a new single digit while box already held [prev].
        final nextChar =
            digits.startsWith(prev) ? digits[1] : digits[0];
        _codeControllers[index].value = TextEditingValue(
          text: nextChar,
          selection: const TextSelection.collapsed(offset: 1),
        );
        _previousBoxTexts[index] = nextChar;
        if (index < _codeLength - 1) {
          _codeFocusNodes[index + 1].requestFocus();
        } else {
          _codeFocusNodes[index].unfocus();
        }
      } else {
        // Multi-digit partial paste starting at [index].
        for (var offset = 0;
            offset < digits.length && index + offset < _codeLength;
            offset++) {
          final target = index + offset;
          final ch = digits[offset];
          _codeControllers[target].value = TextEditingValue(
            text: ch,
            selection: const TextSelection.collapsed(offset: 1),
          );
          _previousBoxTexts[target] = ch;
        }
        final nextEmpty =
            _codeControllers.indexWhere((controller) => controller.text.isEmpty);
        if (nextEmpty != -1) {
          _codeFocusNodes[nextEmpty].requestFocus();
        } else {
          _codeFocusNodes[_codeLength - 1].unfocus();
        }
      }
    } else {
      _codeControllers[index].value = TextEditingValue(
        text: digits,
        selection: const TextSelection.collapsed(offset: 1),
      );
      _previousBoxTexts[index] = digits;
      if (index < _codeLength - 1) {
        _codeFocusNodes[index + 1].requestFocus();
      } else {
        _codeFocusNodes[index].unfocus();
      }
    }

    _clearTransientErrorsAfterInput();
  }

  String _taskHeaderSubtitle() {
    final ref = (_task.referenceCode ?? '').trim();
    if (ref.isNotEmpty) {
      return '$ref · ${_task.title}';
    }
    return '${_task.id} · ${_task.title}';
  }

  String get _formattedCollectedSummary =>
      _quantityEntries.map((entry) => entry.formattedCollected).join(', ');

  String get _formattedExpectedSummary =>
      _quantityEntries.map((entry) => entry.formattedExpected).join(', ');

  bool get _hasAnyDiscrepancy =>
      _quantityEntries.any((entry) => entry.hasDiscrepancy);

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(_task);
    }
  }

  Future<void> _openEditQuantityDialog() async {
    if (_isAlreadyCollected || _isSubmitting) return;
    final l10n = _l10n;
    final sourceItems = _task.resolvedDonationItems;

    final updated = await showDialog<List<VolunteerCollectionQuantityEntry>>(
      context: context,
      builder: (_) => _EditCollectionQuantityDialog(
        l10n: l10n,
        entries: _quantityEntries,
        sourceItems: sourceItems,
      ),
    );

    if (!mounted || updated == null) return;
    final didChange = List.generate(
      updated.length,
      (i) => updated[i].collectedQuantity != _quantityEntries[i].collectedQuantity,
    ).any((changed) => changed);

    setState(() {
      _quantityEntries = updated;
      // Always reset confirmation checkbox after saving edited quantities.
      _isQuantityConfirmed = false;
      if (didChange) {
        _idempotencyKey = _generateIdempotencyKey();
      }
    });
  }

  Future<void> _openDonorCantFindCodeDialog() async {
    final l10n = _l10n;
    VolunteerDonorCodeRecoveryResult? recoveryResult;
    var isRequesting = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              key: const Key('volunteer_verify_recovery_dialog'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                l10n.donorRecoveryDialogTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    recoveryResult?.message ?? l10n.donorRecoveryDialogDefaultBody,
                    key: const Key('volunteer_verify_recovery_message'),
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 13.5,
                        color: VolunteerRegPalette.mutedSlate,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.closeTooltip),
                ),
                if (widget.onRequestDonorCodeRecovery != null)
                  ElevatedButton(
                    key: const Key('volunteer_verify_request_recovery_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VolunteerRegPalette.accentTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: isRequesting
                        ? null
                        : () async {
                            setDialogState(() {
                              isRequesting = true;
                            });
                            VolunteerDonorCodeRecoveryResult? res;
                            try {
                              res = await widget.onRequestDonorCodeRecovery!(
                                widget.applicationRecord,
                                _task,
                              );
                            } catch (_) {
                              res = VolunteerDonorCodeRecoveryResult(
                                supported: false,
                                message: l10n.verificationNetworkError,
                              );
                            }
                            if (!dialogContext.mounted) return;
                            VolunteerPickupVerificationSessionStore.instance
                                .applyRecovery(
                              taskId: _task.id,
                              volunteerId: _volunteerId,
                              recovery: res,
                            );
                            if (mounted && res.didResetAttempts) {
                              setState(() {
                                _isLockedOut = false;
                                _hasCodeError = false;
                                _codeErrorMessage = null;
                                _lastRejectedCode = null;
                                _remainingAttempts = res?.remainingAttempts;
                              });
                            }
                            setDialogState(() {
                              isRequesting = false;
                              recoveryResult = res;
                            });
                          },
                    child: Text(l10n.requestRecoveryAssistanceButton),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _handleConfirmCollection() async {
    if (!_canConfirmCollection) return;
    final l10n = _l10n;

    if (!widget.hasInternetConnection) {
      // Offline verification cannot be completed; attempts are never consumed.
      setState(() {
        _syncStatusMessage = widget.hasDurableOfflineSync
            ? l10n.verificationDurableOfflineSyncNote
            : l10n.verificationOfflineBlockedNotice;
      });
      return;
    }

    final verifyCallback = widget.onVerifyPickupCode;
    if (verifyCallback == null) {
      setState(() {
        _syncStatusMessage = l10n.verificationServiceUnavailableError;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _syncStatusMessage = null;
    });

    final entered = widget.isQrVerified
        ? (widget.prefilledVerifiedCode ?? _enteredCode)
        : _enteredCode;
    VolunteerPickupVerificationResult result;
    try {
      result = await verifyCallback(
        VolunteerPickupVerificationRequest(
          volunteer: widget.applicationRecord,
          task: _task,
          enteredCode: entered,
          items: List.unmodifiable(_quantityEntries),
          idempotencyKey: _idempotencyKey,
          activeQrToken: widget.activeQrToken,
          isQrVerified: widget.isQrVerified,
        ),
      );
    } catch (_) {
      result = VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.networkError,
        errorMessage: l10n.verificationNetworkError,
      );
    }

    if (!mounted) return;

    if (result.consumesAttempt && _volunteerId.isNotEmpty) {
      VolunteerPickupVerificationSessionStore.instance.recordOutcome(
        taskId: _task.id,
        volunteerId: _volunteerId,
        result: result,
      );
    }

    if (result.isVerified) {
      final now = _now();
      final confirmation = result.confirmation ??
          VolunteerPickupCollectionConfirmation(
            taskId: _task.id,
            volunteerId: _volunteerId,
            donorName: (_task.protectedDonorName ?? '').trim().isNotEmpty
                ? _task.protectedDonorName!.trim()
                : l10n.donorSectionEyebrow,
            items: List.unmodifiable(_quantityEntries),
            confirmedAt: now,
            idempotencyKey: _idempotencyKey,
            isSimulated: _isSimulatedPreview,
          );
      VolunteerPickupVerificationSessionStore.instance.recordOutcome(
        taskId: _task.id,
        volunteerId: _volunteerId,
        result: VolunteerPickupVerificationResult(
          status: VolunteerPickupVerificationStatus.verified,
          confirmation: confirmation,
        ),
      );
      final baseTask = result.updatedTask ?? _task;
      final updatedTask = baseTask.copyWith(
        pickupStage: VolunteerPickupStage.collected,
        verifiedAt: baseTask.verifiedAt ?? confirmation.confirmedAt,
        collectedAt: baseTask.collectedAt ?? confirmation.confirmedAt,
        collectionConfirmation: confirmation,
        isAssigned: true,
        status: VolunteerTaskStatus.assigned,
      );

      setState(() {
        _isSubmitting = false;
        _task = updatedTask;
        _hasCodeError = false;
        _codeErrorMessage = null;
        _lastRejectedCode = null;
      });
      widget.onTaskUpdated?.call(updatedTask);

      await Navigator.of(context)
          .pushReplacement<VolunteerTaskItem, VolunteerTaskItem>(
        MaterialPageRoute<VolunteerTaskItem>(
          settings: const RouteSettings(name: '/volunteer-collection-confirmed'),
          builder: (_) => VolunteerCollectionConfirmedScreen(
            applicationRecord: widget.applicationRecord,
            task: updatedTask,
            confirmation: confirmation,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            onStartDelivery: widget.onStartDelivery,
            hasInternetConnection: widget.hasInternetConnection,
            simulatedDeliveryLocationListenable:
                widget.simulatedDeliveryLocationListenable,
            onDetectDeliveryLocation: widget.onDetectDeliveryLocation,
            onStartDeliveryNavigation: widget.onStartDeliveryNavigation,
            onMarkDeliveryArrived: widget.onMarkDeliveryArrived,
            onVerifyDeliveryCode: widget.onVerifyDeliveryCode,
            onRequestRecipientRecovery: widget.onRequestRecipientRecovery,
            onPickDeliveryPhoto: widget.onPickDeliveryPhoto,
            onVerifyHubHandover: widget.onVerifyHubHandover,
            onRequestCoordinatorRecovery: widget.onRequestCoordinatorRecovery,
            onDeliveryCompleted: widget.onDeliveryCompleted,
            onBackToHome: widget.onBackToHome,
            nowProvider: widget.nowProvider,
            onReportProblem: widget.onReportProblem,
            onTaskUpdated: widget.onTaskUpdated,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
            onSosTriggered: widget.onSosTriggered,
          ),
        ),
        result: updatedTask,
      );
      return;
    }

    setState(() {
      _isSubmitting = false;
      switch (result.status) {
        case VolunteerPickupVerificationStatus.incorrectCode:
          _hasCodeError = true;
          _lastRejectedCode = entered;
          _remainingAttempts = result.remainingAttempts;
          _isLockedOut =
              result.remainingAttempts != null && result.remainingAttempts! <= 0;
          _codeErrorMessage = _isLockedOut
              ? l10n.verificationAttemptsExhaustedError
              : (result.errorMessage ??
                  (result.remainingAttempts != null
                      ? l10n.incorrectCodeTriesLeft(result.remainingAttempts!)
                      : l10n.incorrectCodeGeneric));
          break;
        case VolunteerPickupVerificationStatus.attemptsExhausted:
          _hasCodeError = true;
          _lastRejectedCode = entered;
          _remainingAttempts = 0;
          _isLockedOut = true;
          _codeErrorMessage =
              result.errorMessage ?? l10n.verificationAttemptsExhaustedError;
          break;
        case VolunteerPickupVerificationStatus.networkError:
          _syncStatusMessage =
              result.errorMessage ?? l10n.verificationNetworkError;
          break;
        case VolunteerPickupVerificationStatus.serviceUnavailable:
          _syncStatusMessage =
              result.errorMessage ?? l10n.verificationServiceUnavailableError;
          break;
        case VolunteerPickupVerificationStatus.unauthorized:
          _syncStatusMessage =
              result.errorMessage ?? l10n.donorPickupUnauthorizedBody;
          break;
        case VolunteerPickupVerificationStatus.invalidQuantity:
          _syncStatusMessage = result.errorMessage ?? l10n.invalidQuantityError;
          break;
        case VolunteerPickupVerificationStatus.alreadyCollected:
          _syncStatusMessage =
              result.errorMessage ?? l10n.alreadyCollectedNotice;
          if (result.updatedTask != null) {
            _task = result.updatedTask!;
          } else if (result.confirmation != null) {
            _task = _task.copyWith(
              pickupStage: VolunteerPickupStage.collected,
              collectionConfirmation: result.confirmation,
            );
          }
          break;
        case VolunteerPickupVerificationStatus.verified:
          break;
      }
    });
  }

  Future<void> _handleReportProblem() async {
    if (_isReportingProblem) return;
    final l10n = _l10n;

    final reason = await showVolunteerTaskProblemDialog(
      context: context,
      l10n: l10n,
    );
    if (reason == null || !mounted) return;

    if (widget.onReportProblem == null) {
      _showSnackBar(l10n.reportProblemUnavailableError, isError: true);
      return;
    }

    setState(() {
      _isReportingProblem = true;
    });

    var ok = false;
    try {
      ok = await widget.onReportProblem!(_task, reason);
    } catch (_) {
      ok = false;
    }

    if (!mounted) return;
    setState(() {
      _isReportingProblem = false;
    });
    _showSnackBar(
      ok ? l10n.reportProblemSuccessMessage : l10n.reportProblemUnavailableError,
      isError: !ok,
    );
  }

  void _handleNotificationsTap() {
    if (widget.onNotificationsPressed != null) {
      widget.onNotificationsPressed!();
      return;
    }
    final l10n = _l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(l10n.notificationsHeading),
        content: Text(l10n.noNotificationsMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.closeTooltip),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? VolunteerRegPalette.requiredRed : null,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: widget.initialLanguage,
              onLanguageChanged: (_) {},
              onLeadingPressed: _handleBack,
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey:
                  const Key('volunteer_verify_pickup_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_verify_pickup_notification_button'),
                unreadCount: widget.unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: _handleNotificationsTap,
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: Container(
                  color: VolunteerRegPalette.sheetBg,
                  child: !_isAuthorized
                      ? _buildUnauthorizedView(l10n)
                      : _buildAuthorizedContent(l10n),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: VolunteerBottomNavBar(
        activeTab: VolunteerNavTab.myTasks,
        isSosActive: false,
        l10n: l10n,
        onTabSelected: (tab) {
          if (widget.onTabSelected != null) {
            widget.onTabSelected!(tab);
            return;
          }
          if (tab == VolunteerNavTab.home) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        onSosTriggered: widget.onSosTriggered ?? () {},
        onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
      ),
    );
  }

  Widget _buildUnauthorizedView(VolunteerRegistrationL10n l10n) {
    return Center(
      key: const Key('volunteer_verify_pickup_unauthorized_view'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: VolunteerRegPalette.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 40,
                color: VolunteerRegPalette.accentTeal,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.donorPickupUnauthorizedTitle,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.donorPickupUnauthorizedBody,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13.5,
                    color: VolunteerRegPalette.mutedSlate,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _handleBack,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VolunteerRegPalette.accentTeal,
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.backTooltip),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthorizedContent(VolunteerRegistrationL10n l10n) {
    final offlineStatusText = _syncStatusMessage ??
        (!widget.hasInternetConnection
            ? (widget.hasDurableOfflineSync
                ? l10n.verificationDurableOfflineSyncNote
                : l10n.verificationOfflineBlockedNotice)
            : l10n.verificationOnlinePendingNote);
    final isOfflineWarning =
        !widget.hasInternetConnection || _syncStatusMessage != null;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.verifyPickupTitle,
            key: const Key('volunteer_verify_pickup_title'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
                letterSpacing: -0.4,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _taskHeaderSubtitle(),
            key: const Key('volunteer_verify_pickup_task_subtitle'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 12),
          VolunteerPickupProgressBar(
            l10n: l10n,
            activeStage: _isAlreadyCollected
                ? VolunteerPickupStage.collected
                : VolunteerPickupStage.verified,
            allCompleted: _isAlreadyCollected,
          ),
          const SizedBox(height: 12),
          Container(
            key: const Key('volunteer_verify_code_card'),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: VolunteerRegPalette.cardBorder),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x090A2248),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: widget.isQrVerified
                ? Row(
                    key: const Key('volunteer_verify_qr_verified_banner'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F4F1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          color: VolunteerRegPalette.accentTeal,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.donorQrVerifiedBannerTitle,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: VolunteerRegPalette.navy,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.donorQrVerifiedBannerSubtitle,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 13,
                                  color: VolunteerRegPalette.mutedSlate,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.enterDonorCodeHeading,
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.enterDonorCodeSubtitle,
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13,
                      color: VolunteerRegPalette.mutedSlate,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final gap = constraints.maxWidth < 280 ? 6.0 : 8.0;
                    final boxWidth =
                        ((constraints.maxWidth - (gap * (_codeLength - 1))) /
                                _codeLength)
                            .clamp(34.0, 52.0);
                    final boxHeight = (boxWidth * 1.18).clamp(46.0, 60.0);
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _codeLength; i++) ...[
                          if (i > 0) SizedBox(width: gap),
                          _buildDigitBox(
                            index: i,
                            width: boxWidth,
                            height: boxHeight,
                          ),
                        ],
                      ],
                    );
                  },
                ),
                if (_hasCodeError && _codeErrorMessage != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        key: Key('volunteer_verify_code_error_icon'),
                        size: 17,
                        color: VolunteerRegPalette.requiredRed,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _codeErrorMessage!,
                          key: const Key('volunteer_verify_code_error_text'),
                          textAlign: TextAlign.center,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: VolunteerRegPalette.requiredRed,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (!_isLockedOut && _remainingAttempts != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    l10n.incorrectCodeTriesLeft(_remainingAttempts!),
                    key: const Key('volunteer_verify_attempts_hint_text'),
                    textAlign: TextAlign.center,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: VolunteerRegPalette.mutedSlate,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Center(
                  child: InkWell(
                    key: const Key('volunteer_verify_cant_find_code_link'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: _openDonorCantFindCodeDialog,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        l10n.donorCantFindCodeLink,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: VolunteerRegPalette.navy,
                            decoration: TextDecoration.underline,
                            decorationColor: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_isSimulatedPreview) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      key: const Key('volunteer_verify_simulated_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: VolunteerRegPalette.headerTeal,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        l10n.simulatedVerificationBadge,
                        textAlign: TextAlign.center,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            key: const Key('volunteer_verify_quantity_card'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: VolunteerRegPalette.cardBorder),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x090A2248),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  button: true,
                  checked: _isQuantityConfirmed,
                  label: l10n.collectedQuantityStatement(
                    _formattedCollectedSummary,
                  ),
                  child: InkWell(
                    key: const Key('volunteer_verify_quantity_checkbox'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: _isAlreadyCollected
                        ? null
                        : () {
                            setState(() {
                              _isQuantityConfirmed = !_isQuantityConfirmed;
                            });
                          },
                    child: Container(
                      width: 28,
                      height: 28,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: _isQuantityConfirmed
                            ? VolunteerRegPalette.accentTeal
                            : Colors.white,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: _isQuantityConfirmed
                              ? VolunteerRegPalette.accentTeal
                              : VolunteerRegPalette.stepInactiveBorder,
                          width: 1.6,
                        ),
                      ),
                      child: _isQuantityConfirmed
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.collectedQuantityStatement(
                          _formattedCollectedSummary,
                        ),
                        key: const Key('volunteer_verify_quantity_summary'),
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                      if (_quantityEntries.length > 1) ...[
                        const SizedBox(height: 6),
                        for (var i = 0; i < _quantityEntries.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              '• ${_quantityEntries[i].itemName}: ${_quantityEntries[i].formattedCollected}',
                              key: Key('volunteer_verify_quantity_item_$i'),
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 12.5,
                                  color: VolunteerRegPalette.mutedSlate,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                      ],
                      if (_hasAnyDiscrepancy) ...[
                        const SizedBox(height: 4),
                        Text(
                          l10n.discrepancyRecordedNote(
                            _formattedExpectedSummary,
                          ),
                          key: const Key('volunteer_verify_discrepancy_note'),
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 12,
                              color: VolunteerRegPalette.stillNeededWarningInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 5,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            l10n.differentAmountPrompt,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 13,
                                color: VolunteerRegPalette.mutedSlate,
                              ),
                            ),
                          ),
                          InkWell(
                            key: const Key(
                              'volunteer_verify_edit_quantity_link',
                            ),
                            borderRadius: BorderRadius.circular(6),
                            onTap: _openEditQuantityDialog,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 1,
                              ),
                              child: Text(
                                l10n.editQuantityLink,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: VolunteerRegPalette.accentTeal,
                                    decoration: TextDecoration.underline,
                                    decorationColor:
                                        VolunteerRegPalette.accentTeal,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            key: const Key('volunteer_verify_offline_info_row'),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.wifi_off_rounded,
                    size: 18,
                    color: isOfflineWarning
                        ? VolunteerRegPalette.stillNeededWarningInk
                        : VolunteerRegPalette.mutedSlate,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    offlineStatusText,
                    key: const Key('volunteer_verify_offline_info_text'),
                    style: l10n.applyStyle(
                      TextStyle(
                        fontSize: 12.5,
                        color: isOfflineWarning
                            ? VolunteerRegPalette.stillNeededWarningInk
                            : VolunteerRegPalette.mutedSlate,
                        fontWeight: isOfflineWarning
                            ? FontWeight.w600
                            : FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('volunteer_verify_confirm_collection_button'),
            onPressed: _canConfirmCollection ? _handleConfirmCollection : null,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: VolunteerRegPalette.accentTeal,
              foregroundColor: Colors.white,
              disabledBackgroundColor: VolunteerRegPalette.disabledButtonBg,
              disabledForegroundColor: VolunteerRegPalette.disabledButtonFg,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    l10n.confirmCollectionButton,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Center(
            child: InkWell(
              key: const Key('volunteer_verify_report_problem_link'),
              borderRadius: BorderRadius.circular(8),
              onTap: _isReportingProblem ? null : _handleReportProblem,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Text(
                  l10n.reportProblemSimpleLink,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: VolunteerRegPalette.mutedSlate,
                      decoration: TextDecoration.underline,
                      decorationColor: VolunteerRegPalette.mutedSlate,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDigitBox({
    required int index,
    required double width,
    required double height,
  }) {
    final isFocused = _codeFocusNodes[index].hasFocus;
    final fillColor = _hasCodeError ? _errorBg : Colors.white;
    final borderColor = _hasCodeError
        ? VolunteerRegPalette.requiredRed
        : (isFocused
            ? VolunteerRegPalette.brandTeal
            : VolunteerRegPalette.stepInactiveBorder);
    final borderWidth = (_hasCodeError || isFocused) ? 1.6 : 1.2;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: (!_isAlreadyCollected && !_isLockedOut && !_isSubmitting)
          ? () => _codeFocusNodes[index].requestFocus()
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor,
            width: borderWidth,
          ),
          boxShadow: isFocused && !_hasCodeError
              ? const [
                  BoxShadow(
                    color: Color(0x3300ACA5),
                    blurRadius: 0,
                    spreadRadius: 2.0,
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Center(
          child: TextField(
            key: Key('volunteer_verify_code_box_$index'),
            controller: _codeControllers[index],
            focusNode: _codeFocusNodes[index],
            enabled: !_isAlreadyCollected && !_isLockedOut && !_isSubmitting,
            keyboardType: TextInputType.number,
            textInputAction: index < _codeLength - 1
                ? TextInputAction.next
                : TextInputAction.done,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            cursorColor: VolunteerRegPalette.accentTeal,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            style: TextStyle(
              fontSize: width < 40 ? 20 : 23,
              fontWeight: FontWeight.w800,
              color: _hasCodeError ? _errorInk : VolunteerRegPalette.navy,
              height: 1.1,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              filled: false,
              fillColor: Colors.transparent,
              counterText: '',
              contentPadding: EdgeInsets.zero,
              isCollapsed: true,
            ),
            onChanged: (value) => _handleDigitChanged(index, value),
          ),
        ),
      ),
    );
  }
}

class _EditCollectionQuantityDialog extends StatefulWidget {
  final VolunteerRegistrationL10n l10n;
  final List<VolunteerCollectionQuantityEntry> entries;
  final List<VolunteerDonationItem> sourceItems;

  const _EditCollectionQuantityDialog({
    required this.l10n,
    required this.entries,
    required this.sourceItems,
  });

  @override
  State<_EditCollectionQuantityDialog> createState() =>
      _EditCollectionQuantityDialogState();
}

class _EditCollectionQuantityDialogState
    extends State<_EditCollectionQuantityDialog> {
  late final List<TextEditingController> _controllers;
  String? _dialogError;

  @override
  void initState() {
    super.initState();
    _controllers = [
      for (final entry in widget.entries)
        TextEditingController(text: '${entry.collectedQuantity}'),
    ];
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      key: const Key('volunteer_verify_edit_quantity_dialog'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Text(
        l10n.editQuantityDialogTitle,
        style: l10n.applyStyle(
          const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: VolunteerRegPalette.navy,
          ),
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < widget.entries.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              Text(
                widget.entries[i].itemName,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.originalExpectedQuantityLabel(
                  widget.entries[i].formattedExpected,
                ),
                key: Key('volunteer_verify_edit_expected_$i'),
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 12.5,
                    color: VolunteerRegPalette.mutedSlate,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: Key('volunteer_verify_edit_quantity_input_$i'),
                controller: _controllers[i],
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  labelText: l10n.actualCollectedQuantityLabel,
                  suffixText: widget.entries[i].unit.trim().isNotEmpty
                      ? widget.entries[i].unit.trim()
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: VolunteerRegPalette.accentTeal,
                      width: 1.5,
                    ),
                  ),
                  isDense: true,
                ),
              ),
            ],
            if (_dialogError != null) ...[
              const SizedBox(height: 10),
              Text(
                _dialogError!,
                key: const Key('volunteer_verify_edit_quantity_error'),
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: VolunteerRegPalette.requiredRed,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('volunteer_verify_edit_quantity_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.availabilityCancelAction),
        ),
        ElevatedButton(
          key: const Key('volunteer_verify_edit_quantity_save'),
          style: ElevatedButton.styleFrom(
            backgroundColor: VolunteerRegPalette.accentTeal,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () {
            final nextEntries = <VolunteerCollectionQuantityEntry>[];
            for (var i = 0; i < widget.entries.length; i++) {
              final raw = _controllers[i].text.trim();
              final parsed = int.tryParse(raw);
              if (parsed == null || parsed <= 0) {
                setState(() {
                  _dialogError = l10n.invalidQuantityError;
                });
                return;
              }
              final maxAllowed = i < widget.sourceItems.length
                  ? widget.sourceItems[i].maxAllowedQuantity
                  : null;
              if (maxAllowed != null && parsed > maxAllowed) {
                setState(() {
                  _dialogError = l10n.quantityExceedsLimitError(maxAllowed);
                });
                return;
              }
              nextEntries.add(
                VolunteerCollectionQuantityEntry(
                  itemId: widget.entries[i].itemId,
                  itemName: widget.entries[i].itemName,
                  unit: widget.entries[i].unit,
                  expectedQuantity: widget.entries[i].expectedQuantity,
                  collectedQuantity: parsed,
                ),
              );
            }
            Navigator.of(context).pop(nextEntries);
          },
          child: Text(l10n.saveQuantityButton),
        ),
      ],
    );
  }
}
