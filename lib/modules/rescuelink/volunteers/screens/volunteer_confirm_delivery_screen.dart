import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_face_camera_screen.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_delivery_completed_screen.dart';
import 'volunteer_donor_pickup_screen.dart' show VolunteerHeaderNotificationBell;
import 'volunteer_task_details_screen.dart'
    show VolunteerTaskProblemReportCallback, showVolunteerTaskProblemDialog;

/// Authorized server/service callback validating the recipient's 6-digit code
/// and confirming delivered quantities for [VolunteerDeliveryVerificationRequest].
typedef VolunteerVerifyDeliveryCodeCallback
    = Future<VolunteerDeliveryVerificationResult> Function(
  VolunteerDeliveryVerificationRequest request,
);

/// Optional supported recovery callback invoked from "Recipient not available?".
typedef VolunteerRequestRecipientRecoveryCallback
    = Future<VolunteerRecipientRecoveryResult> Function(
  VolunteerApplicationRecord volunteer,
  VolunteerTaskItem task,
);

/// Optional photo capture/attachment hook for delivered item evidence.
typedef VolunteerPickDeliveryPhotoCallback = Future<VolunteerPickedImage?> Function();

/// Callback notifying callers when delivery completes along with optional
/// server-confirmed completed-today count.
typedef VolunteerDeliveryCompletedCallback = void Function(
  VolunteerTaskItem completedTask,
  int? updatedCompletedToday,
);

/// Screen 24C: Confirm Delivery (6-digit recipient verification code,
/// delivered quantity confirmation/editing, optional item photo evidence,
/// and delivery completion).
class VolunteerConfirmDeliveryScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final int? initialRemainingAttempts;
  final VolunteerVerifyDeliveryCodeCallback? onVerifyDeliveryCode;
  final VolunteerRequestRecipientRecoveryCallback? onRequestRecipientRecovery;
  final VolunteerPickDeliveryPhotoCallback? onPickDeliveryPhoto;
  final VolunteerTaskProblemReportCallback? onReportProblem;
  final ValueChanged<VolunteerTaskItem>? onTaskUpdated;
  final VolunteerDeliveryCompletedCallback? onDeliveryCompleted;
  final ValueChanged<VolunteerTaskItem>? onBackToHome;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;
  final DateTime Function()? nowProvider;

  const VolunteerConfirmDeliveryScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.initialRemainingAttempts,
    this.onVerifyDeliveryCode,
    this.onRequestRecipientRecovery,
    this.onPickDeliveryPhoto,
    this.onReportProblem,
    this.onTaskUpdated,
    this.onDeliveryCompleted,
    this.onBackToHome,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.nowProvider,
  });

  @override
  State<VolunteerConfirmDeliveryScreen> createState() =>
      _VolunteerConfirmDeliveryScreenState();
}

class _VolunteerConfirmDeliveryScreenState
    extends State<VolunteerConfirmDeliveryScreen> {
  static const int _codeLength = kVolunteerPickupVerificationCodeLength;
  static const Color _errorBg = Color(0xFFFEEEEE);
  static const Color _errorInk = Color(0xFF991B1B);

  final List<TextEditingController> _codeControllers = List.generate(
    _codeLength,
    (_) => TextEditingController(),
  );
  final List<String> _previousBoxTexts = List.filled(_codeLength, '');
  late final List<FocusNode> _codeFocusNodes;

  late VolunteerTaskItem _task;
  late List<VolunteerDeliveryQuantityEntry> _quantityEntries;
  bool _isQuantityConfirmed = false;
  VolunteerPickedImage? _photoEvidence;
  bool _isCapturingPhoto = false;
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

  bool get _hasCollectedRecord =>
      _task.pickupStage == VolunteerPickupStage.collected &&
      _task.collectionConfirmation != null;

  bool get _hasArrivedAtDestination =>
      _task.deliveryStage.index >= VolunteerDeliveryStage.arrived.index;

  bool get _isAuthorized =>
      widget.applicationRecord.canAccessVolunteerDashboard &&
      _task.isAssigned &&
      _volunteerId.isNotEmpty &&
      _hasCollectedRecord &&
      _hasArrivedAtDestination;

  bool get _isAlreadyDelivered => _task.isDeliveryCompleted;

  bool get _isSimulatedPreview =>
      widget.applicationRecord.isSimulatedPreview ||
      _task.isSimulatedPreviewData;

  String get _enteredCode => _codeControllers.map((c) => c.text).join();

  bool get _hasCompleteCode =>
      _enteredCode.length == _codeLength &&
      RegExp(r'^\d{6}$').hasMatch(_enteredCode);

  bool get _hasValidQuantities =>
      _quantityEntries.isNotEmpty &&
      _quantityEntries.every((entry) => entry.deliveredQuantity > 0);

  bool get _isRejectedCodeUnchanged =>
      _hasCodeError &&
      _lastRejectedCode != null &&
      _enteredCode == _lastRejectedCode;

  bool get _canConfirmDelivery =>
      _isAuthorized &&
      !_isAlreadyDelivered &&
      !_isLockedOut &&
      !_isSubmitting &&
      !_isRejectedCodeUnchanged &&
      _hasCompleteCode &&
      _hasValidQuantities &&
      _isQuantityConfirmed;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _quantityEntries = _buildInitialDeliveryEntries(_task);
    _idempotencyKey = _generateIdempotencyKey();

    final session = VolunteerDeliveryVerificationSessionStore.instance;
    if (_volunteerId.isNotEmpty) {
      _remainingAttempts =
          session.remainingAttemptsFor(_task.id, _volunteerId) ??
              widget.initialRemainingAttempts;
      _isLockedOut = session.isLockedFor(_task.id, _volunteerId) ||
          (_remainingAttempts != null && _remainingAttempts! <= 0);
      if (_isLockedOut) {
        _hasCodeError = true;
        _codeErrorMessage = _l10n.deliveryAttemptsExhaustedError;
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

  List<VolunteerDeliveryQuantityEntry> _buildInitialDeliveryEntries(
    VolunteerTaskItem task,
  ) {
    final existingDelivery = task.deliveryConfirmation;
    if (existingDelivery != null && existingDelivery.items.isNotEmpty) {
      return existingDelivery.items;
    }
    final collected = task.collectionConfirmation?.items ?? const [];
    if (collected.isNotEmpty) {
      return collected
          .map(
            (entry) => VolunteerDeliveryQuantityEntry(
              itemId: entry.itemId,
              itemName: entry.itemName,
              unit: entry.unit,
              collectedQuantity: entry.collectedQuantity,
              deliveredQuantity: entry.collectedQuantity,
            ),
          )
          .toList(growable: false);
    }
    return task.resolvedDonationItems
        .map(
          (item) => VolunteerDeliveryQuantityEntry(
            itemId: item.id,
            itemName: item.name,
            unit: item.unit,
            collectedQuantity: item.expectedQuantity,
            deliveredQuantity: item.expectedQuantity,
          ),
        )
        .toList(growable: false);
  }

  String _generateIdempotencyKey() =>
      'delivery_${_task.id}_${_volunteerId}_${_now().millisecondsSinceEpoch}';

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
        final nextChar = digits.startsWith(prev) ? digits[1] : digits[0];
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

  String get _formattedDeliveredSummary =>
      _quantityEntries.map((entry) => entry.formattedDelivered).join(', ');

  String get _formattedCollectedSummary =>
      _quantityEntries.map((entry) => entry.formattedCollected).join(', ');

  bool get _hasAnyDiscrepancy =>
      _quantityEntries.any((entry) => entry.hasDiscrepancy);

  String _cleanRecipientName(VolunteerRegistrationL10n l10n) {
    final raw = (_task.protectedRecipientName ?? '').trim();
    if (raw.isEmpty) return '';
    return raw
        .replaceFirst(RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false), '')
        .trim();
  }

  String _resolvedDestinationName(VolunteerRegistrationL10n l10n) {
    final explicit = (_task.deliveryDestinationName ?? '').trim();
    if (explicit.isNotEmpty) {
      return explicit
          .replaceFirst(
            RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false),
            '',
          )
          .trim();
    }
    final dropoff = (_task.protectedDropoffAddress ?? '').trim();
    if (dropoff.isNotEmpty) return dropoff;
    return l10n.deliveryDestinationUnavailableLabel;
  }

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(_task);
    }
  }

  Future<void> _openEditQuantityDialog() async {
    if (_isAlreadyDelivered || _isSubmitting) return;
    final l10n = _l10n;
    final sourceItems = _task.resolvedDonationItems;

    final updated = await showDialog<List<VolunteerDeliveryQuantityEntry>>(
      context: context,
      builder: (_) => _EditDeliveryQuantityDialog(
        l10n: l10n,
        entries: _quantityEntries,
        sourceItems: sourceItems,
      ),
    );

    if (!mounted || updated == null) return;
    final didChange = List.generate(
      updated.length,
      (i) => updated[i].deliveredQuantity != _quantityEntries[i].deliveredQuantity,
    ).any((changed) => changed);

    setState(() {
      _quantityEntries = updated;
      if (didChange) {
        _isQuantityConfirmed = false;
        _idempotencyKey = _generateIdempotencyKey();
      }
    });
  }

  Future<void> _handleCaptureOrReplacePhoto() async {
    if (_isCapturingPhoto || _isAlreadyDelivered || _isSubmitting) return;
    final l10n = _l10n;

    setState(() {
      _isCapturingPhoto = true;
    });

    VolunteerPickedImage? captured;
    try {
      if (widget.onPickDeliveryPhoto != null) {
        captured = await widget.onPickDeliveryPhoto!();
      } else {
        captured = await Navigator.of(context).push<VolunteerPickedImage>(
          MaterialPageRoute<VolunteerPickedImage>(
            settings: const RouteSettings(name: '/volunteer-delivery-photo'),
            builder: (_) => VolunteerFaceCameraScreen.document(
              l10n: l10n,
              title: l10n.deliveryPhotoCameraTitle,
              fileNamePrefix: 'delivery_items_${_task.id}',
            ),
          ),
        );
      }
    } catch (_) {
      captured = null;
    }

    if (!mounted) return;
    setState(() {
      _isCapturingPhoto = false;
    });

    if (captured == null) return;
    final validationError = validateVolunteerPickedImage(captured);
    if (validationError != VolunteerDocumentValidationError.none) {
      final msg = switch (validationError) {
        VolunteerDocumentValidationError.unsupportedFormat =>
          l10n.unsupportedImageFormatError,
        VolunteerDocumentValidationError.fileTooLarge =>
          l10n.imageTooLargeError,
        VolunteerDocumentValidationError.emptyOrMissing =>
          l10n.cameraCaptureFailedError,
        VolunteerDocumentValidationError.none => '',
      };
      _showSnackBar(msg, isError: true);
      return;
    }

    setState(() {
      _photoEvidence = captured;
      _idempotencyKey = _generateIdempotencyKey();
    });
  }

  void _handleRemovePhoto() {
    if (_isAlreadyDelivered || _isSubmitting) return;
    setState(() {
      _photoEvidence = null;
      _idempotencyKey = _generateIdempotencyKey();
    });
  }

  Future<void> _openRecipientRecoveryDialog() async {
    final l10n = _l10n;
    VolunteerRecipientRecoveryResult? recoveryResult;
    var isRequesting = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              key: const Key('volunteer_confirm_delivery_recovery_dialog'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                l10n.recipientRecoveryDialogTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              content: Text(
                recoveryResult?.message ?? l10n.recipientRecoveryDefaultBody,
                key: const Key('volunteer_confirm_delivery_recovery_message'),
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13.5,
                    color: VolunteerRegPalette.mutedSlate,
                    height: 1.45,
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.closeTooltip),
                ),
                if (widget.onRequestRecipientRecovery != null)
                  ElevatedButton(
                    key: const Key(
                      'volunteer_confirm_delivery_request_recovery_button',
                    ),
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
                            VolunteerRecipientRecoveryResult? res;
                            try {
                              res = await widget.onRequestRecipientRecovery!(
                                widget.applicationRecord,
                                _task,
                              );
                            } catch (_) {
                              res = VolunteerRecipientRecoveryResult(
                                supported: false,
                                message: l10n.deliveryNetworkError,
                              );
                            }
                            if (!dialogContext.mounted) return;
                            VolunteerDeliveryVerificationSessionStore.instance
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
                    child: Text(l10n.requestRecipientRecoveryButton),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _handleConfirmDelivery() async {
    if (!_canConfirmDelivery) return;
    final l10n = _l10n;

    if (!widget.hasInternetConnection) {
      setState(() {
        _syncStatusMessage = l10n.deliveryOfflineBlockedNotice;
      });
      _showSnackBar(_syncStatusMessage!, isError: true);
      return;
    }

    final verifyCallback = widget.onVerifyDeliveryCode;
    if (verifyCallback == null) {
      setState(() {
        _syncStatusMessage = l10n.deliveryServiceUnavailableError;
      });
      _showSnackBar(_syncStatusMessage!, isError: true);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _syncStatusMessage = null;
    });

    final entered = _enteredCode;
    VolunteerDeliveryVerificationResult result;
    try {
      result = await verifyCallback(
        VolunteerDeliveryVerificationRequest(
          volunteer: widget.applicationRecord,
          task: _task,
          enteredCode: entered,
          items: List.unmodifiable(_quantityEntries),
          idempotencyKey: _idempotencyKey,
          photoEvidence: _photoEvidence,
        ),
      );
    } catch (_) {
      result = VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.networkError,
        errorMessage: l10n.deliveryNetworkError,
      );
    }

    if (!mounted) return;

    if (result.consumesAttempt && _volunteerId.isNotEmpty) {
      VolunteerDeliveryVerificationSessionStore.instance.recordOutcome(
        taskId: _task.id,
        volunteerId: _volunteerId,
        result: result,
      );
    }

    if (result.isVerified) {
      final now = _now();
      final recipientName = _cleanRecipientName(l10n);
      final confirmation = result.confirmation ??
          VolunteerDeliveryConfirmation(
            taskId: _task.id,
            volunteerId: _volunteerId,
            destinationName: _resolvedDestinationName(l10n),
            recipientName: recipientName.isNotEmpty
                ? recipientName
                : _resolvedDestinationName(l10n),
            items: List.unmodifiable(_quantityEntries),
            confirmedAt: now,
            idempotencyKey: _idempotencyKey,
            isSynced: true,
            isSimulated: _isSimulatedPreview,
            hasPhotoEvidence: _photoEvidence != null,
            photoFileName: _photoEvidence?.fileName,
          );
      VolunteerDeliveryVerificationSessionStore.instance.recordOutcome(
        taskId: _task.id,
        volunteerId: _volunteerId,
        result: VolunteerDeliveryVerificationResult(
          status: VolunteerDeliveryVerificationStatus.verified,
          confirmation: confirmation,
        ),
      );

      final baseTask = result.updatedTask ?? _task;
      final updatedTask = baseTask.copyWith(
        deliveryStage: VolunteerDeliveryStage.delivered,
        status: VolunteerTaskStatus.completed,
        deliveredAt: baseTask.deliveredAt ?? confirmation.confirmedAt,
        deliveryConfirmation: confirmation,
        isCompletedToday: true,
        isAssigned: true,
      );

      setState(() {
        _isSubmitting = false;
        _task = updatedTask;
        _hasCodeError = false;
        _codeErrorMessage = null;
        _lastRejectedCode = null;
      });
      widget.onTaskUpdated?.call(updatedTask);
      widget.onDeliveryCompleted?.call(updatedTask, result.updatedCompletedToday);

      await Navigator.of(context)
          .pushReplacement<VolunteerTaskItem, VolunteerTaskItem>(
        MaterialPageRoute<VolunteerTaskItem>(
          settings: const RouteSettings(name: '/volunteer-delivery-completed'),
          builder: (_) => VolunteerDeliveryCompletedScreen(
            applicationRecord: widget.applicationRecord,
            task: updatedTask,
            confirmation: confirmation,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            hasInternetConnection: widget.hasInternetConnection,
            onBackToHome: widget.onBackToHome,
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
        case VolunteerDeliveryVerificationStatus.incorrectCode:
          _hasCodeError = true;
          _lastRejectedCode = entered;
          _remainingAttempts = result.remainingAttempts;
          _isLockedOut =
              result.remainingAttempts != null && result.remainingAttempts! <= 0;
          _codeErrorMessage = _isLockedOut
              ? l10n.deliveryAttemptsExhaustedError
              : (result.errorMessage ??
                  (result.remainingAttempts != null
                      ? l10n.incorrectCodeTriesLeft(result.remainingAttempts!)
                      : l10n.incorrectCodeGeneric));
          break;
        case VolunteerDeliveryVerificationStatus.attemptsExhausted:
          _hasCodeError = true;
          _lastRejectedCode = entered;
          _remainingAttempts = 0;
          _isLockedOut = true;
          _codeErrorMessage =
              result.errorMessage ?? l10n.deliveryAttemptsExhaustedError;
          break;
        case VolunteerDeliveryVerificationStatus.networkError:
          _syncStatusMessage = result.errorMessage ?? l10n.deliveryNetworkError;
          _showSnackBar(_syncStatusMessage!, isError: true);
          break;
        case VolunteerDeliveryVerificationStatus.serviceUnavailable:
          _syncStatusMessage =
              result.errorMessage ?? l10n.deliveryServiceUnavailableError;
          _showSnackBar(_syncStatusMessage!, isError: true);
          break;
        case VolunteerDeliveryVerificationStatus.unauthorized:
          _syncStatusMessage =
              result.errorMessage ?? l10n.deliveryUnauthorizedBody;
          _showSnackBar(_syncStatusMessage!, isError: true);
          break;
        case VolunteerDeliveryVerificationStatus.notArrived:
          _syncStatusMessage =
              result.errorMessage ?? l10n.unlocksWithin100mDestinationHelper;
          _showSnackBar(_syncStatusMessage!, isError: true);
          break;
        case VolunteerDeliveryVerificationStatus.invalidQuantity:
          _syncStatusMessage = result.errorMessage ?? l10n.invalidQuantityError;
          _showSnackBar(_syncStatusMessage!, isError: true);
          break;
        case VolunteerDeliveryVerificationStatus.alreadyDelivered:
          _syncStatusMessage =
              result.errorMessage ?? l10n.alreadyDeliveredNotice;
          _showSnackBar(_syncStatusMessage!, isError: true);
          break;
        case VolunteerDeliveryVerificationStatus.verified:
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
                  const Key('volunteer_confirm_delivery_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey: const Key(
                  'volunteer_confirm_delivery_notification_button',
                ),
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
      key: const Key('volunteer_confirm_delivery_unauthorized_view'),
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
                l10n.deliveryUnauthorizedTitle,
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
                l10n.deliveryUnauthorizedBody,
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
    final recipientName = _cleanRecipientName(l10n);
    final codeSubtitle = recipientName.isNotEmpty
        ? l10n.enterRecipientCodeSubtitleWithName(recipientName)
        : l10n.enterRecipientCodeSubtitleGeneric;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  l10n.confirmDeliveryTitle,
                  key: const Key('volunteer_confirm_delivery_title'),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              VolunteerDeliveryConnectivityPill(
                l10n: l10n,
                isOnline: widget.hasInternetConnection,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            formatDeliveryTaskSubtitle(_task, l10n),
            key: const Key('volunteer_confirm_delivery_task_subtitle'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 12),
          VolunteerDeliveryProgressBar(
            l10n: l10n,
            activeStage: VolunteerDeliveryStage.arrived,
          ),
          const SizedBox(height: 12),
          Container(
            key: const Key('volunteer_confirm_delivery_code_card'),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.enterRecipient6DigitCodeHeading,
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
                  codeSubtitle,
                  key: const Key('volunteer_confirm_delivery_code_subtitle'),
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
                        key: Key('volunteer_confirm_delivery_error_icon'),
                        size: 17,
                        color: VolunteerRegPalette.requiredRed,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _codeErrorMessage!,
                          key: const Key(
                            'volunteer_confirm_delivery_error_text',
                          ),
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
                    key: const Key('volunteer_confirm_delivery_attempts_hint'),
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
                    key: const Key(
                      'volunteer_confirm_delivery_recipient_unavailable_link',
                    ),
                    borderRadius: BorderRadius.circular(8),
                    onTap: _openRecipientRecoveryDialog,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        l10n.recipientNotAvailableLink,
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
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      key: const Key(
                        'volunteer_confirm_delivery_simulated_badge',
                      ),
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
            key: const Key('volunteer_confirm_delivery_quantity_card'),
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
                  label: l10n.iDeliveredQuantityStatement(
                    _formattedDeliveredSummary,
                  ),
                  child: InkWell(
                    key: const Key(
                      'volunteer_confirm_delivery_quantity_checkbox',
                    ),
                    borderRadius: BorderRadius.circular(8),
                    onTap: _isAlreadyDelivered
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
                        l10n.iDeliveredQuantityStatement(
                          _formattedDeliveredSummary,
                        ),
                        key: const Key(
                          'volunteer_confirm_delivery_quantity_summary',
                        ),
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
                              '• ${_quantityEntries[i].itemName}: ${_quantityEntries[i].formattedDelivered}',
                              key: Key(
                                'volunteer_confirm_delivery_quantity_item_$i',
                              ),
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
                          l10n.deliveryDiscrepancyRecordedNote(
                            _formattedCollectedSummary,
                          ),
                          key: const Key(
                            'volunteer_confirm_delivery_discrepancy_note',
                          ),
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
                              'volunteer_confirm_delivery_edit_quantity_link',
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
          const SizedBox(height: 10),
          _buildPhotoEvidenceCard(l10n),
          if (!widget.hasInternetConnection || _syncStatusMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              key: const Key('volunteer_confirm_delivery_status_banner'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCD6A1)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.wifi_off_rounded,
                      size: 17,
                      color: VolunteerRegPalette.stillNeededWarningInk,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _syncStatusMessage ?? l10n.deliveryOfflineBlockedNotice,
                      key: const Key('volunteer_confirm_delivery_status_text'),
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: VolunteerRegPalette.stillNeededWarningInk,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          ElevatedButton(
            key: const Key('volunteer_confirm_delivery_submit_button'),
            onPressed: _canConfirmDelivery ? _handleConfirmDelivery : null,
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
                    l10n.confirmDeliveryButton,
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
              key: const Key('volunteer_confirm_delivery_report_problem_link'),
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

  Widget _buildPhotoEvidenceCard(VolunteerRegistrationL10n l10n) {
    final photo = _photoEvidence;
    return Container(
      key: const Key('volunteer_confirm_delivery_photo_card'),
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
      child: photo == null
          ? InkWell(
              key: const Key('volunteer_confirm_delivery_add_photo_button'),
              borderRadius: BorderRadius.circular(18),
              onTap: _isCapturingPhoto ? null : _handleCaptureOrReplacePhoto,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F6F4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.photo_camera_outlined,
                        color: VolunteerRegPalette.accentTeal,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.addPhotoOfItemsTitle,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: VolunteerRegPalette.navy,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.optionalPhotoSubtitle,
                            key: const Key(
                              'volunteer_confirm_delivery_photo_subtitle',
                            ),
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 12.5,
                                color: VolunteerRegPalette.mutedSlate,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.photoAttachedTitle,
                    key: const Key('volunteer_confirm_delivery_photo_heading'),
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          key: const Key(
                            'volunteer_confirm_delivery_photo_preview',
                          ),
                          width: 56,
                          height: 56,
                          color: const Color(0xFFE5F6F4),
                          child: Image.memory(
                            photo.bytes,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.photo_camera_outlined,
                              color: VolunteerRegPalette.accentTeal,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF157347),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    l10n.deliveryPhotoAddedStatus,
                                    key: const Key(
                                      'volunteer_confirm_delivery_photo_status',
                                    ),
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF157347),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              l10n.photoOfDeliveredItemsSubtitle,
                              key: const Key(
                                'volunteer_confirm_delivery_photo_subtitle',
                              ),
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 12.5,
                                  color: VolunteerRegPalette.mutedSlate,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            key: const Key(
                              'volunteer_confirm_delivery_replace_photo',
                            ),
                            borderRadius: BorderRadius.circular(12),
                            onTap: _isCapturingPhoto
                                ? null
                                : _handleCaptureOrReplacePhoto,
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: VolunteerRegPalette.accentTeal,
                                  width: 1.4,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.photo_camera_outlined,
                                    color: VolunteerRegPalette.accentTeal,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      l10n.replacePhotoButton,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: l10n.applyStyle(
                                        const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: VolunteerRegPalette.accentTeal,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Material(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            key: const Key(
                              'volunteer_confirm_delivery_remove_photo',
                            ),
                            borderRadius: BorderRadius.circular(12),
                            onTap: _handleRemovePhoto,
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFFECACA),
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.delete_outline,
                                    color: VolunteerRegPalette.requiredRed,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      l10n.removePhotoButton,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: l10n.applyStyle(
                                        const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: VolunteerRegPalette.requiredRed,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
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
      onTap: (!_isAlreadyDelivered && !_isLockedOut && !_isSubmitting)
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
            key: Key('volunteer_confirm_delivery_code_box_$index'),
            controller: _codeControllers[index],
            focusNode: _codeFocusNodes[index],
            enabled: !_isAlreadyDelivered && !_isLockedOut && !_isSubmitting,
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

class _EditDeliveryQuantityDialog extends StatefulWidget {
  final VolunteerRegistrationL10n l10n;
  final List<VolunteerDeliveryQuantityEntry> entries;
  final List<VolunteerDonationItem> sourceItems;

  const _EditDeliveryQuantityDialog({
    required this.l10n,
    required this.entries,
    required this.sourceItems,
  });

  @override
  State<_EditDeliveryQuantityDialog> createState() =>
      _EditDeliveryQuantityDialogState();
}

class _EditDeliveryQuantityDialogState
    extends State<_EditDeliveryQuantityDialog> {
  late final List<TextEditingController> _controllers;
  String? _dialogError;

  @override
  void initState() {
    super.initState();
    _controllers = [
      for (final entry in widget.entries)
        TextEditingController(text: '${entry.deliveredQuantity}'),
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
      key: const Key('volunteer_confirm_delivery_edit_quantity_dialog'),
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
                l10n.originalCollectedQuantityLabel(
                  widget.entries[i].formattedCollected,
                ),
                key: Key('volunteer_confirm_delivery_edit_collected_$i'),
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
                key: Key('volunteer_confirm_delivery_edit_quantity_input_$i'),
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
                key: const Key('volunteer_confirm_delivery_edit_quantity_error'),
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
          key: const Key('volunteer_confirm_delivery_edit_quantity_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.availabilityCancelAction),
        ),
        ElevatedButton(
          key: const Key('volunteer_confirm_delivery_edit_quantity_save'),
          style: ElevatedButton.styleFrom(
            backgroundColor: VolunteerRegPalette.accentTeal,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () {
            final nextEntries = <VolunteerDeliveryQuantityEntry>[];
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
                  ? (widget.sourceItems[i].maxAllowedQuantity ??
                      widget.entries[i].collectedQuantity)
                  : widget.entries[i].collectedQuantity;
              if (parsed > maxAllowed) {
                setState(() {
                  _dialogError = l10n.quantityExceedsLimitError(maxAllowed);
                });
                return;
              }
              nextEntries.add(
                VolunteerDeliveryQuantityEntry(
                  itemId: widget.entries[i].itemId,
                  itemName: widget.entries[i].itemName,
                  unit: widget.entries[i].unit,
                  collectedQuantity: widget.entries[i].collectedQuantity,
                  deliveredQuantity: parsed,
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
