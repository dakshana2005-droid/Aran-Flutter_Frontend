import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_delivery_completed_screen.dart'
    show
        VolunteerDeliveryConnectivityPill,
        VolunteerDeliveryProgressBar;
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell;
import 'volunteer_hub_handover_completed_screen.dart';
import 'volunteer_sos_sent_screen.dart' show VolunteerPhoneDialCallback;
import 'volunteer_task_details_screen.dart'
    show VolunteerTaskProblemReportCallback, showVolunteerTaskProblemDialog;

/// Authorized server/service callback validating the hub coordinator's 6-digit
/// code and mandatory handover photo for [VolunteerHubHandoverVerificationRequest].
typedef VolunteerVerifyHubHandoverCallback
    = Future<VolunteerHubHandoverVerificationResult> Function(
  VolunteerHubHandoverVerificationRequest request,
);

/// Optional supported recovery callback invoked from "Coordinator not at the hub?".
typedef VolunteerRequestCoordinatorRecoveryCallback
    = Future<VolunteerHubHandoverRecoveryResult> Function(
  VolunteerApplicationRecord volunteer,
  VolunteerTaskItem task,
);

/// Optional camera capture callback for mandatory hub handover photo evidence.
typedef VolunteerPickHubHandoverPhotoCallback
    = Future<VolunteerPickedImage?> Function();

/// Unified Screens 30, 31 & 33: Hub Handover (Initial, Code + Photo Added,
/// and Incorrect Coordinator Code / Locked Out states).
class VolunteerHubHandoverScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final int? initialRemainingAttempts;
  final VolunteerVerifyHubHandoverCallback? onVerifyHubHandover;
  final VolunteerRequestCoordinatorRecoveryCallback?
      onRequestCoordinatorRecovery;
  final VolunteerPickHubHandoverPhotoCallback? onPickHandoverPhoto;
  final VolunteerPhoneDialCallback? onCallContact;
  final VolunteerTaskProblemReportCallback? onReportProblem;
  final ValueChanged<VolunteerTaskItem>? onTaskUpdated;
  final void Function(VolunteerTaskItem completedTask, int? updatedCompletedToday)?
      onHandoverCompleted;
  final ValueChanged<VolunteerTaskItem>? onBackToMyTasks;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;
  final DateTime Function()? nowProvider;

  const VolunteerHubHandoverScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.initialRemainingAttempts,
    this.onVerifyHubHandover,
    this.onRequestCoordinatorRecovery,
    this.onPickHandoverPhoto,
    this.onCallContact,
    this.onReportProblem,
    this.onTaskUpdated,
    this.onHandoverCompleted,
    this.onBackToMyTasks,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.nowProvider,
  });

  @override
  State<VolunteerHubHandoverScreen> createState() =>
      _VolunteerHubHandoverScreenState();
}

class _VolunteerHubHandoverScreenState
    extends State<VolunteerHubHandoverScreen> {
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
  late List<VolunteerDeliveryQuantityEntry> _quantityEntries;
  VolunteerPickedImage? _photoEvidence;
  bool _isCapturingPhoto = false;
  bool _hasCodeError = false;
  String? _lastRejectedCode;
  String? _codeErrorMessage;
  String? _statusMessage;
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

  bool get _hasCollectionRecord =>
      _task.pickupStage == VolunteerPickupStage.collected ||
      _task.collectionConfirmation != null;

  bool get _hasArrivedAtHub =>
      _task.deliveryStage.index >= VolunteerDeliveryStage.arrived.index;

  bool get _isAuthorized =>
      widget.applicationRecord.canAccessVolunteerDashboard &&
      _task.isAssigned &&
      _volunteerId.isNotEmpty &&
      _hasCollectionRecord &&
      _hasArrivedAtHub;

  bool get _isAlreadyHandedOver =>
      _task.deliveryStage == VolunteerDeliveryStage.delivered ||
      _task.hubHandoverConfirmation != null ||
      _task.status == VolunteerTaskStatus.completed;

  String get _enteredCode => _codeControllers.map((c) => c.text).join();

  bool get _hasCompleteCode =>
      _enteredCode.length == _codeLength &&
      RegExp(r'^\d{6}$').hasMatch(_enteredCode);

  bool get _hasValidQuantities =>
      _quantityEntries.isNotEmpty &&
      _quantityEntries.every((entry) => entry.deliveredQuantity > 0);

  bool get _hasMandatoryPhoto => _photoEvidence != null;

  bool get _isRejectedCodeUnchanged =>
      _hasCodeError &&
      _lastRejectedCode != null &&
      _enteredCode == _lastRejectedCode;

  bool get _canConfirmHandover =>
      _isAuthorized &&
      !_isAlreadyHandedOver &&
      !_isLockedOut &&
      !_isSubmitting &&
      !_isRejectedCodeUnchanged &&
      _hasCompleteCode &&
      _hasMandatoryPhoto &&
      _hasValidQuantities &&
      widget.hasInternetConnection &&
      widget.onVerifyHubHandover != null;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _quantityEntries = _buildInitialEntries(_task);
    _idempotencyKey = _generateIdempotencyKey();

    final session = VolunteerHubHandoverSessionStore.instance;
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
      final existingConfirmation =
          session.confirmationFor(_task.id, _volunteerId);
      if (existingConfirmation != null && !_isAlreadyHandedOver) {
        _task = _task.copyWith(
          status: VolunteerTaskStatus.completed,
          deliveryStage: VolunteerDeliveryStage.delivered,
          deliveredAt: existingConfirmation.confirmedAt,
          hubHandoverConfirmation: existingConfirmation,
          isCompletedToday: true,
        );
      }
    }

    _codeFocusNodes = List.generate(_codeLength, (index) {
      final node = FocusNode(
        onKeyEvent: (_, event) {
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
      );
      node.addListener(() {
        if (mounted) setState(() {});
      });
      return node;
    });
  }

  @override
  void didUpdateWidget(covariant VolunteerHubHandoverScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task != widget.task) {
      _task = widget.task;
    }
  }

  @override
  void dispose() {
    for (final c in _codeControllers) {
      c.dispose();
    }
    for (final f in _codeFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  List<VolunteerDeliveryQuantityEntry> _buildInitialEntries(
    VolunteerTaskItem task,
  ) {
    final collection = task.collectionConfirmation;
    if (collection != null && collection.items.isNotEmpty) {
      return collection.items
          .map(
            (e) => VolunteerDeliveryQuantityEntry(
              itemId: e.itemId,
              itemName: e.itemName,
              unit: e.unit,
              collectedQuantity: e.collectedQuantity,
              deliveredQuantity: e.collectedQuantity,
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
      'hub-${_task.id}-${_now().microsecondsSinceEpoch}';

  void _clearTransientErrorsAfterInput() {
    setState(() {
      if (!_isLockedOut) {
        _hasCodeError = false;
        _codeErrorMessage = null;
      }
      _statusMessage = null;
    });
  }

  void _handleDigitChanged(int index, String rawValue) {
    final digits = rawValue.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      final prev = _previousBoxTexts[index];
      _previousBoxTexts[index] = '';
      if (prev.isNotEmpty && _codeControllers[index].text.isNotEmpty) {
        _codeControllers[index].clear();
      }
      _clearTransientErrorsAfterInput();
      return;
    }

    if (digits.length > 1) {
      var cursor = 0;
      for (var i = index; i < _codeLength && cursor < digits.length; i++) {
        _codeControllers[i].value = TextEditingValue(
          text: digits[cursor],
          selection: const TextSelection.collapsed(offset: 1),
        );
        _previousBoxTexts[i] = digits[cursor];
        cursor++;
      }
      if (digits.length >= _codeLength && index == 0) {
        _codeFocusNodes[_codeLength - 1].unfocus();
      } else {
        final nextEmpty = _codeControllers.indexWhere((c) => c.text.isEmpty);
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

  String _cleanCoordinatorName(VolunteerRegistrationL10n l10n) {
    final raw = (_task.protectedHubCoordinatorName ?? '').trim();
    if (raw.isEmpty) return '';
    return raw
        .replaceFirst(RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false), '')
        .trim();
  }

  String _resolvedHubName(VolunteerRegistrationL10n l10n) {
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

  String _resolvedHubAddress() {
    final addr = (_task.deliveryDestinationAddress ?? '').trim();
    if (addr.isNotEmpty) return addr;
    return (_task.protectedDropoffAddress ?? '').trim();
  }

  String get _formattedItemsSummary =>
      _quantityEntries.map((e) => e.formattedDelivered).join(', ');

  String _taskHeaderSubtitle(VolunteerRegistrationL10n l10n) {
    final ref = (_task.referenceCode ?? '').trim();
    final code = ref.isNotEmpty ? ref : _task.id;
    return '$code · ${l10n.hubTransferTaskLabel}';
  }

  Future<void> _handleCallCoordinator(String phoneNumber) async {
    final l10n = _l10n;
    final cleaned = phoneNumber.trim();
    if (cleaned.isEmpty) return;

    var opened = false;
    try {
      if (widget.onCallContact != null) {
        opened = await widget.onCallContact!(cleaned);
      } else {
        final dialable = cleaned.replaceAll(RegExp(r'[^0-9+*#]'), '');
        final uri = Uri(scheme: 'tel', path: dialable);
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      opened = false;
    }

    if (!mounted || opened) return;
    _showSnackBar(l10n.dialerUnsupportedNotice(cleaned), isError: true);
  }

  Future<void> _handleCapturePhoto() async {
    if (_isCapturingPhoto || _isAlreadyHandedOver || _isSubmitting) return;
    final l10n = _l10n;

    setState(() {
      _isCapturingPhoto = true;
    });

    VolunteerPickedImage? picked;
    var permissionDenied = false;
    try {
      if (widget.onPickHandoverPhoto != null) {
        picked = await widget.onPickHandoverPhoto!();
      } else {
        final xFile = await ImagePicker().pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          preferredCameraDevice: CameraDevice.rear,
        );
        if (xFile != null) {
          final bytes = await xFile.readAsBytes();
          if (bytes.isNotEmpty) {
            picked = VolunteerPickedImage(
              bytes: bytes,
              fileName: xFile.name,
              mimeType: xFile.mimeType ?? 'image/jpeg',
            );
          }
        }
      }
    } on PlatformException catch (e) {
      if (e.code.toLowerCase().contains('permission') ||
          e.code.toLowerCase().contains('denied') ||
          e.code.toLowerCase().contains('camera_access')) {
        permissionDenied = true;
      }
      picked = null;
    } catch (_) {
      picked = null;
    }

    if (!mounted) return;
    setState(() {
      _isCapturingPhoto = false;
      if (picked != null) {
        _photoEvidence = picked;
      }
    });

    if (permissionDenied) {
      _showSnackBar(l10n.handoverCameraPermissionDeniedError, isError: true);
    }
  }

  void _handleRemovePhoto() {
    if (_isSubmitting || _isAlreadyHandedOver) return;
    setState(() {
      _photoEvidence = null;
    });
  }

  Future<void> _openCoordinatorRecoveryDialog() async {
    final l10n = _l10n;
    VolunteerHubHandoverRecoveryResult? recoveryResult;
    var isRequesting = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          key: const Key('volunteer_hub_handover_recovery_dialog'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            l10n.coordinatorRecoveryDialogTitle,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 17.5,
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
                l10n.coordinatorRecoveryDialogBody,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13.5,
                    color: VolunteerRegPalette.mutedSlate,
                    height: 1.4,
                  ),
                ),
              ),
              if (recoveryResult != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: recoveryResult!.supported
                        ? const Color(0xFFE6F4F1)
                        : const Color(0xFFFFF4EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    recoveryResult!.message,
                    key: const Key('volunteer_hub_handover_recovery_message'),
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.closeTooltip),
            ),
            if (widget.onReportProblem != null)
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _handleReportProblem();
                },
                child: Text(l10n.reportProblemSimpleLink),
              ),
            if (widget.onRequestCoordinatorRecovery != null)
              ElevatedButton(
                key: const Key(
                  'volunteer_hub_handover_request_recovery_button',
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
                        VolunteerHubHandoverRecoveryResult res;
                        try {
                          res = await widget.onRequestCoordinatorRecovery!(
                            widget.applicationRecord,
                            _task,
                          );
                        } catch (_) {
                          res = VolunteerHubHandoverRecoveryResult(
                            supported: false,
                            message: l10n.deliveryNetworkError,
                          );
                        }
                        if (!dialogContext.mounted) return;
                        VolunteerHubHandoverSessionStore.instance.applyRecovery(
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
                            _remainingAttempts = res.remainingAttempts;
                          });
                        }
                        setDialogState(() {
                          isRequesting = false;
                          recoveryResult = res;
                        });
                      },
                child: Text(l10n.requestCoordinatorRecoveryButton),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleConfirmHandover() async {
    if (!_canConfirmHandover) return;
    final l10n = _l10n;
    final photo = _photoEvidence;
    if (photo == null) {
      _showSnackBar(l10n.handoverPhotoRequiredError, isError: true);
      return;
    }

    final verifyCallback = widget.onVerifyHubHandover;
    if (verifyCallback == null) {
      setState(() {
        _statusMessage = l10n.handoverServiceUnavailableError;
      });
      _showSnackBar(_statusMessage!, isError: true);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _statusMessage = null;
    });

    final entered = _enteredCode;
    VolunteerHubHandoverVerificationResult result;
    try {
      result = await verifyCallback(
        VolunteerHubHandoverVerificationRequest(
          volunteer: widget.applicationRecord,
          task: _task,
          enteredCode: entered,
          items: List.unmodifiable(_quantityEntries),
          idempotencyKey: _idempotencyKey,
          photoEvidence: photo,
        ),
      );
    } catch (_) {
      result = VolunteerHubHandoverVerificationResult(
        status: VolunteerHubHandoverVerificationStatus.networkError,
        errorMessage: l10n.deliveryNetworkError,
      );
    }

    if (!mounted) return;
    VolunteerHubHandoverSessionStore.instance.recordOutcome(
      taskId: _task.id,
      volunteerId: _volunteerId,
      result: result,
    );

    setState(() {
      _isSubmitting = false;
      if (result.remainingAttempts != null) {
        _remainingAttempts = result.remainingAttempts;
      }
    });

    switch (result.status) {
      case VolunteerHubHandoverVerificationStatus.incorrectCode:
        setState(() {
          _hasCodeError = true;
          _lastRejectedCode = entered;
          _isLockedOut =
              _remainingAttempts != null && _remainingAttempts! <= 0;
          _codeErrorMessage = _remainingAttempts != null
              ? l10n.incorrectCodeTriesLeft(_remainingAttempts!)
              : (result.errorMessage ?? l10n.incorrectCodeGeneric);
        });
        return;
      case VolunteerHubHandoverVerificationStatus.expiredCode:
        setState(() {
          _hasCodeError = true;
          _lastRejectedCode = entered;
          _codeErrorMessage =
              result.errorMessage ?? l10n.handoverExpiredCodeError;
        });
        return;
      case VolunteerHubHandoverVerificationStatus.attemptsExhausted:
        setState(() {
          _hasCodeError = true;
          _isLockedOut = true;
          _remainingAttempts = 0;
          _lastRejectedCode = entered;
          _codeErrorMessage =
              result.errorMessage ?? l10n.deliveryAttemptsExhaustedError;
        });
        return;
      case VolunteerHubHandoverVerificationStatus.networkError:
        setState(() {
          _statusMessage = result.errorMessage ?? l10n.deliveryNetworkError;
        });
        _showSnackBar(_statusMessage!, isError: true);
        return;
      case VolunteerHubHandoverVerificationStatus.serviceUnavailable:
        setState(() {
          _statusMessage =
              result.errorMessage ?? l10n.handoverServiceUnavailableError;
        });
        _showSnackBar(_statusMessage!, isError: true);
        return;
      case VolunteerHubHandoverVerificationStatus.unauthorized:
      case VolunteerHubHandoverVerificationStatus.notArrived:
        setState(() {
          _statusMessage =
              result.errorMessage ?? l10n.donorPickupUnauthorizedBody;
        });
        _showSnackBar(_statusMessage!, isError: true);
        return;
      case VolunteerHubHandoverVerificationStatus.missingPhoto:
        _showSnackBar(
          result.errorMessage ?? l10n.handoverPhotoRequiredError,
          isError: true,
        );
        return;
      case VolunteerHubHandoverVerificationStatus.invalidQuantity:
        _showSnackBar(
          result.errorMessage ?? l10n.invalidQuantityError,
          isError: true,
        );
        return;
      case VolunteerHubHandoverVerificationStatus.alreadyHandedOver:
        _showSnackBar(
          result.errorMessage ?? l10n.alreadyHandedOverNotice,
          isError: true,
        );
        return;
      case VolunteerHubHandoverVerificationStatus.verified:
        final confirmation = result.confirmation;
        if (confirmation == null) {
          _showSnackBar(l10n.handoverServiceUnavailableError, isError: true);
          return;
        }
        final updatedTask = result.updatedTask ??
            _task.copyWith(
              status: VolunteerTaskStatus.completed,
              deliveryStage: VolunteerDeliveryStage.delivered,
              deliveredAt: confirmation.confirmedAt,
              hubHandoverConfirmation: confirmation,
              isCompletedToday: true,
            );
        setState(() {
          _task = updatedTask;
        });
        widget.onTaskUpdated?.call(updatedTask);
        widget.onHandoverCompleted?.call(
          updatedTask,
          result.updatedCompletedToday,
        );

        await Navigator.of(context).pushReplacement<void, VolunteerTaskItem>(
          MaterialPageRoute<void>(
            settings: const RouteSettings(
              name: '/volunteer-hub-handover-completed',
            ),
            builder: (_) => VolunteerHubHandoverCompletedScreen(
              applicationRecord: widget.applicationRecord,
              task: updatedTask,
              confirmation: confirmation,
              initialLanguage: widget.initialLanguage,
              unreadNotificationCount: widget.unreadNotificationCount,
              hasInternetConnection: widget.hasInternetConnection,
              onBackToMyTasks: widget.onBackToMyTasks,
              onNotificationsPressed: widget.onNotificationsPressed,
              onTabSelected: widget.onTabSelected,
              onSosTriggered: widget.onSosTriggered,
            ),
          ),
          result: updatedTask,
        );
        return;
    }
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

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(_task);
    }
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

  String? _disabledHelperText(VolunteerRegistrationL10n l10n) {
    if (!widget.hasInternetConnection) {
      return l10n.deliveryOfflineBlockedNotice;
    }
    if (widget.onVerifyHubHandover == null) {
      return l10n.handoverServiceUnavailableError;
    }
    if (!_hasCompleteCode && !_hasMandatoryPhoto) {
      return l10n.stillNeededCodeAndPhoto;
    }
    if (!_hasCompleteCode) {
      return l10n.stillNeededCode;
    }
    if (!_hasMandatoryPhoto) {
      return l10n.stillNeededPhoto;
    }
    return null;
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
                  const Key('volunteer_hub_handover_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_hub_handover_notification_button'),
                unreadCount: widget.unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: widget.onNotificationsPressed ?? () {},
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
      key: const Key('volunteer_hub_handover_unauthorized_view'),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthorizedContent(VolunteerRegistrationL10n l10n) {
    final coordinatorName = _cleanCoordinatorName(l10n);
    final rawPhone = (_task.protectedHubCoordinatorPhone ?? '').trim();
    final helperText = _disabledHelperText(l10n);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    l10n.hubHandoverTitle,
                    key: const Key('volunteer_hub_handover_title'),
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
            const SizedBox(height: 4),
            Text(
              _taskHeaderSubtitle(l10n),
              key: const Key('volunteer_hub_handover_task_subtitle'),
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13.5,
                  color: VolunteerRegPalette.mutedSlate,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 14),
            VolunteerDeliveryProgressBar(
              l10n: l10n,
              activeStage: _isAlreadyHandedOver
                  ? VolunteerDeliveryStage.delivered
                  : VolunteerDeliveryStage.arrived,
              allCompleted: _isAlreadyHandedOver,
            ),
            const SizedBox(height: 16),
            _buildHandoverInfoCard(l10n, coordinatorName: coordinatorName),
            const SizedBox(height: 14),
            _buildCoordinatorContactCard(
              l10n,
              coordinatorName: coordinatorName,
              rawPhone: rawPhone,
            ),
            const SizedBox(height: 14),
            _buildCodeVerificationCard(l10n, coordinatorName: coordinatorName),
            const SizedBox(height: 14),
            _buildMandatoryPhotoCard(l10n),
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('volunteer_hub_handover_status_banner'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4EC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFD8A8)),
                ),
                child: Text(
                  _statusMessage!,
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF9A3412),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('volunteer_hub_handover_submit_button'),
              onPressed: _canConfirmHandover ? _handleConfirmHandover : null,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: VolunteerRegPalette.accentTeal,
                foregroundColor: Colors.white,
                disabledBackgroundColor: VolunteerRegPalette.disabledButtonBg,
                disabledForegroundColor: VolunteerRegPalette.disabledButtonFg,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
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
                      l10n.confirmHandoverButton,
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
            if (!_canConfirmHandover && helperText != null) ...[
              const SizedBox(height: 8),
              Text(
                helperText,
                key: const Key('volunteer_hub_handover_helper_text'),
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: VolunteerRegPalette.mutedSlate,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                key: const Key('volunteer_hub_handover_report_problem_link'),
                onPressed: _isReportingProblem ? null : _handleReportProblem,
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
          ],
        ),
      ),
    );
  }

  Widget _buildHandoverInfoCard(
    VolunteerRegistrationL10n l10n, {
    required String coordinatorName,
  }) {
    final hubName = _resolvedHubName(l10n);
    final hubAddress = _resolvedHubAddress();
    return Container(
      key: const Key('volunteer_hub_handover_info_card'),
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.handoverToEyebrow,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: VolunteerRegPalette.stepMuted,
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  l10n.hubTransferTaskLabel,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF3730A3),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hubName,
            key: const Key('volunteer_hub_handover_hub_name'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          if (hubAddress.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              hubAddress,
              key: const Key('volunteer_hub_handover_hub_address'),
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: VolunteerRegPalette.mutedSlate,
                ),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          _buildInfoRow(
            l10n,
            label: l10n.coordinatorFieldLabel,
            value: coordinatorName.isNotEmpty
                ? coordinatorName
                : l10n.contactUnavailableLabel,
            valueColor: VolunteerRegPalette.navy,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          _buildInfoRow(
            l10n,
            label: l10n.itemsFieldLabel,
            value: _formattedItemsSummary,
            valueColor: VolunteerRegPalette.navy,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          _buildInfoRow(
            l10n,
            label: l10n.statusFieldLabel,
            value: l10n.arrivedAtHubStatus,
            valueColor: const Color(0xFF157347),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    VolunteerRegistrationL10n l10n, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCoordinatorContactCard(
    VolunteerRegistrationL10n l10n, {
    required String coordinatorName,
    required String rawPhone,
  }) {
    return Container(
      key: const Key('volunteer_hub_handover_contact_card'),
      padding: const EdgeInsets.all(14),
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
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFE5F6F4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: VolunteerRegPalette.accentTeal,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.hubCoordinatorSectionEyebrow,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: VolunteerRegPalette.stepMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  coordinatorName.isNotEmpty
                      ? coordinatorName
                      : l10n.contactUnavailableLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  rawPhone.isNotEmpty
                      ? rawPhone
                      : l10n.contactPhoneUnavailableLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: VolunteerRegPalette.mutedSlate,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            key: const Key('volunteer_hub_handover_call_button'),
            onPressed:
                rawPhone.isEmpty ? null : () => _handleCallCoordinator(rawPhone),
            style: OutlinedButton.styleFrom(
              foregroundColor: VolunteerRegPalette.accentTeal,
              side: const BorderSide(
                color: VolunteerRegPalette.accentTeal,
                width: 1.2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            icon: const Icon(Icons.phone_outlined, size: 17),
            label: Text(
              l10n.callButtonLabel,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeVerificationCard(
    VolunteerRegistrationL10n l10n, {
    required String coordinatorName,
  }) {
    final instruction = coordinatorName.isNotEmpty
        ? l10n.coordinatorCodeInstruction(coordinatorName)
        : l10n.coordinatorCodeInstructionGeneric;
    return Container(
      key: const Key('volunteer_hub_handover_code_card'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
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
            l10n.enterCoordinatorCodeHeading,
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
            instruction,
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
                  key: Key('volunteer_hub_handover_error_icon'),
                  size: 17,
                  color: VolunteerRegPalette.requiredRed,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _codeErrorMessage!,
                    key: const Key('volunteer_hub_handover_attempts_hint'),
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
          ],
          const SizedBox(height: 12),
          Center(
            child: InkWell(
              key: const Key('volunteer_hub_handover_cant_find_code_link'),
              borderRadius: BorderRadius.circular(8),
              onTap: _openCoordinatorRecoveryDialog,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  l10n.coordinatorNotAtHubLink,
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
    final Color borderColor;
    final double borderWidth;
    final Color boxBg;

    if (_hasCodeError) {
      borderColor = VolunteerRegPalette.requiredRed;
      borderWidth = 1.6;
      boxBg = _errorBg;
    } else if (isFocused) {
      borderColor = VolunteerRegPalette.accentTeal;
      borderWidth = 2.0;
      boxBg = Colors.white;
    } else {
      borderColor = VolunteerRegPalette.stepInactiveBorder;
      borderWidth = 1.3;
      boxBg = Colors.white;
    }

    return SizedBox(
      width: width,
      height: height,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: boxBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: borderWidth),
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
            key: Key('volunteer_hub_handover_code_box_$index'),
            controller: _codeControllers[index],
            focusNode: _codeFocusNodes[index],
            enabled: !_isAlreadyHandedOver && !_isLockedOut && !_isSubmitting,
            keyboardType: TextInputType.number,
            textInputAction: index < _codeLength - 1
                ? TextInputAction.next
                : TextInputAction.done,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            cursorColor: VolunteerRegPalette.accentTeal,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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

  Widget _buildMandatoryPhotoCard(VolunteerRegistrationL10n l10n) {
    final photo = _photoEvidence;
    if (photo == null) {
      return InkWell(
        key: const Key('volunteer_hub_handover_photo_card'),
        borderRadius: BorderRadius.circular(18),
        onTap: _isCapturingPhoto ? null : _handleCapturePhoto,
        child: Container(
          padding: const EdgeInsets.all(14),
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
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F6F4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: _isCapturingPhoto
                    ? const Padding(
                        padding: EdgeInsets.all(13),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: VolunteerRegPalette.accentTeal,
                        ),
                      )
                    : const Icon(
                        Icons.camera_alt_outlined,
                        color: VolunteerRegPalette.accentTeal,
                        size: 24,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${l10n.takeHandoverPhotoLabel} ',
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: VolunteerRegPalette.navy,
                                    ),
                                  ),
                                ),
                                const TextSpan(
                                  text: '*',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: VolunteerRegPalette.requiredRed,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEEEEE),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.requiredLabel,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: VolunteerRegPalette.requiredRed,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.handoverPhotoRequiredHelper,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          color: VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      key: const Key('volunteer_hub_handover_photo_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBBF7D0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090A2248),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                key: const Key('volunteer_hub_handover_photo_thumbnail'),
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  photo.bytes,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.handoverPhotoAddedTitle,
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
                      l10n.handoverPhotoAddedSubtitle,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          color: VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.check_circle_rounded,
                key: Key('volunteer_hub_handover_photo_check_icon'),
                color: Color(0xFF15803D),
                size: 24,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                key: const Key('volunteer_hub_handover_replace_photo_button'),
                onPressed: _isCapturingPhoto || _isSubmitting
                    ? null
                    : _handleCapturePhoto,
                child: Text(l10n.retakePhotoButton),
              ),
              TextButton(
                key: const Key('volunteer_hub_handover_remove_photo_button'),
                onPressed: _isSubmitting ? null : _handleRemovePhoto,
                style: TextButton.styleFrom(
                  foregroundColor: VolunteerRegPalette.requiredRed,
                ),
                child: Text(l10n.removePhotoButton),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
