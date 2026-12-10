import 'dart:async';

import 'package:flutter/material.dart';

import '../../sos/models/rescue_request_model.dart';
import '../../sos/repositories/rescue_request_repository.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import 'volunteer_registration_chrome.dart';

/// Backend submission callback for Screen 14 SOS dispatch.
///
/// Must transmit through the authorized SOS service when online and return an
/// updated [RescueRequestModel] with [serverRequestId], [acknowledgedAt], and
/// `transmissionStatus: 'Received'` ONLY upon real server acknowledgement.
typedef VolunteerSosSubmitCallback = Future<RescueRequestModel?> Function(
  RescueRequestModel draftRequest,
  bool isOnline,
);

/// Optional async persistence hook invoked when saving an offline/unsent SOS locally.
/// Must return `true` only if local persistence succeeded.
typedef VolunteerSosPersistOfflineCallback = Future<bool> Function(
  RescueRequestModel offlineRequest,
);

/// Opens the Screen 14 5-second SOS Countdown modal bottom sheet and returns
/// the resulting [RescueRequestModel] if submitted/queued, or `null` if Undo
/// cancelled the request before submission began.
Future<RescueRequestModel?> showVolunteerSosCountdownSheet({
  required BuildContext context,
  required VolunteerRegistrationL10n l10n,
  required VolunteerSosType emergencyType,
  required String locationSummary,
  required RescueRequestModel draftRequest,
  required bool hasInternetConnection,
  VolunteerSosSubmitCallback? onSubmitRequest,
  VolunteerSosPersistOfflineCallback? onPersistOfflineSos,
  int initialCountdownSeconds = 5,
}) {
  return showModalBottomSheet<RescueRequestModel>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    barrierColor: Colors.black.withValues(alpha: 0.54),
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => VolunteerSosCountdownSheet(
      l10n: l10n,
      emergencyType: emergencyType,
      locationSummary: locationSummary,
      draftRequest: draftRequest,
      hasInternetConnection: hasInternetConnection,
      onSubmitRequest: onSubmitRequest,
      onPersistOfflineSos: onPersistOfflineSos,
      initialCountdownSeconds: initialCountdownSeconds,
    ),
  );
}

/// Screen 14: 5-second SOS Countdown bottom sheet with Undo & Send now.
///
/// Both countdown completion and tapping "Send now" call [_executeSubmission],
/// guarded by [_hasStartedSubmission] so duplicate requests are never sent.
class VolunteerSosCountdownSheet extends StatefulWidget {
  final VolunteerRegistrationL10n l10n;
  final VolunteerSosType emergencyType;
  final String locationSummary;
  final RescueRequestModel draftRequest;
  final bool hasInternetConnection;
  final VolunteerSosSubmitCallback? onSubmitRequest;
  final VolunteerSosPersistOfflineCallback? onPersistOfflineSos;
  final int initialCountdownSeconds;

  const VolunteerSosCountdownSheet({
    super.key,
    required this.l10n,
    required this.emergencyType,
    required this.locationSummary,
    required this.draftRequest,
    required this.hasInternetConnection,
    this.onSubmitRequest,
    this.onPersistOfflineSos,
    this.initialCountdownSeconds = 5,
  });

  @override
  State<VolunteerSosCountdownSheet> createState() =>
      _VolunteerSosCountdownSheetState();
}

class _VolunteerSosCountdownSheetState
    extends State<VolunteerSosCountdownSheet> {
  Timer? _countdownTimer;
  late int _totalSeconds;
  late int _remainingSeconds;
  bool _hasStartedSubmission = false;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.initialCountdownSeconds < 1
        ? 1
        : widget.initialCountdownSeconds;
    _remainingSeconds = _totalSeconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _hasStartedSubmission) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
        });
        unawaited(_executeSubmission());
      } else {
        setState(() {
          _remainingSeconds -= 1;
        });
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _handleUndo() {
    // Never indicate cancellation after transmission has already begun.
    if (_hasStartedSubmission) return;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    Navigator.of(context).pop<RescueRequestModel?>(null);
  }

  Future<void> _executeSubmission() async {
    if (_hasStartedSubmission) return;
    _countdownTimer?.cancel();
    _countdownTimer = null;

    setState(() {
      _hasStartedSubmission = true;
    });

    final offlineFallback = widget.draftRequest.copyWith(
      transmissionStatus: 'Not sent',
    );

    if (!widget.hasInternetConnection) {
      var persisted = true;
      if (widget.onPersistOfflineSos != null) {
        try {
          persisted = await widget.onPersistOfflineSos!(offlineFallback);
        } catch (_) {
          persisted = false;
        }
      }
      if (persisted) {
        RescueRequestRepository.instance.addRequest(offlineFallback);
      }
      if (mounted) {
        Navigator.of(context).pop<RescueRequestModel>(offlineFallback);
      }
      return;
    }

    final sendingDraft = widget.draftRequest.copyWith(
      transmissionStatus: 'Sending',
    );
    RescueRequestModel result = offlineFallback;

    if (widget.onSubmitRequest != null) {
      try {
        final response = await widget.onSubmitRequest!(
          sendingDraft,
          widget.hasInternetConnection,
        );
        if (response != null) {
          result = response;
        }
      } catch (_) {
        result = offlineFallback;
      }
    }

    var persistedOrReceived = result.isReceived;
    if (!persistedOrReceived && widget.onPersistOfflineSos != null) {
      try {
        persistedOrReceived = await widget.onPersistOfflineSos!(result);
      } catch (_) {
        persistedOrReceived = false;
      }
    } else if (!persistedOrReceived) {
      persistedOrReceived = true;
    }

    if (result.isReceived || persistedOrReceived) {
      RescueRequestRepository.instance.addRequest(result);
    }

    if (mounted) {
      Navigator.of(context).pop<RescueRequestModel>(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final progress = (_remainingSeconds / _totalSeconds).clamp(0.0, 1.0);

    return PopScope(
      canPop: !_hasStartedSubmission,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_hasStartedSubmission) {
          _handleUndo();
        }
      },
      child: SafeArea(
        top: false,
        child: Padding(
          key: const Key('volunteer_sos_countdown_sheet'),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 96,
                        height: 96,
                        child: CircularProgressIndicator(
                          key: const Key('volunteer_sos_countdown_ring'),
                          value: _hasStartedSubmission ? null : progress,
                          strokeWidth: 5.5,
                          color: VolunteerRegPalette.requiredRed,
                          backgroundColor: const Color(0xFFFEE2E2),
                        ),
                      ),
                      Text(
                        _hasStartedSubmission ? '…' : '$_remainingSeconds',
                        key: const Key('volunteer_sos_countdown_number'),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _hasStartedSubmission
                    ? l10n.sendingSosNowTitle
                    : l10n.sendingSosInTitle,
                key: const Key('volunteer_sos_countdown_title'),
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${l10n.sosTypeLabel(widget.emergencyType)} · ${widget.locationSummary}',
                key: const Key('volunteer_sos_countdown_summary'),
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: VolunteerRegPalette.mutedSlate,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.tapUndoIfMistakeHint,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13,
                    color: VolunteerRegPalette.mutedSlate,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  key: const Key('volunteer_sos_undo_button'),
                  onPressed: _hasStartedSubmission ? null : _handleUndo,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: VolunteerRegPalette.navy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    l10n.undoButton,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  key: const Key('volunteer_sos_send_now_button'),
                  onPressed: _hasStartedSubmission ? null : _executeSubmission,
                  style: TextButton.styleFrom(
                    foregroundColor: VolunteerRegPalette.requiredRed,
                  ),
                  child: Text(
                    l10n.sendNowButton,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
