import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../sos/models/rescue_request_model.dart';
import '../../sos/repositories/rescue_request_repository.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../screens/volunteer_emergency_sos_screen.dart'
    show VolunteerSosGpsDetector;
import '../screens/volunteer_sos_sent_screen.dart'
    show VolunteerPhoneDialCallback;
import 'volunteer_registration_chrome.dart';
import 'volunteer_sos_countdown_sheet.dart'
    show VolunteerSosPersistOfflineCallback, VolunteerSosSubmitCallback;

/// Opens the compact Emergency SOS selection modal popup over the active screen
/// after a completed 3-second hold on the red SOS button.
///
/// Returns a server-acknowledged [RescueRequestModel] if acknowledged online,
/// or `null` when dismissed/cancelled (including after viewing an inline
/// "Not sent" offline/failure state).
Future<RescueRequestModel?> showVolunteerEmergencySosPopup({
  required BuildContext context,
  required VolunteerApplicationRecord applicationRecord,
  required VolunteerRegistrationL10n l10n,
  required bool hasInternetConnection,
  VolunteerSosGpsDetector? onDetectGpsLocation,
  VolunteerSosSubmitCallback? onSubmitSos,
  VolunteerSosPersistOfflineCallback? onPersistOfflineSos,
  VolunteerPhoneDialCallback? onCallHotline,
  DateTime Function()? nowProvider,
}) {
  return showDialog<RescueRequestModel>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.56),
    builder: (_) => VolunteerEmergencySosPopup(
      applicationRecord: applicationRecord,
      l10n: l10n,
      hasInternetConnection: hasInternetConnection,
      onDetectGpsLocation: onDetectGpsLocation,
      onSubmitSos: onSubmitSos,
      onPersistOfflineSos: onPersistOfflineSos,
      onCallHotline: onCallHotline,
      nowProvider: nowProvider,
    ),
  );
}

/// Compact modal Emergency SOS popup triggered by holding SOS for 3 seconds.
///
/// Replaces full-screen navigation to Emergency SOS and Offline SOS screens:
/// - No preselected emergency category.
/// - Shows optional multiline description field only when "Other" is selected.
/// - Disables "Send SOS" until a category is picked and guards duplicate sends.
/// - Reuses available non-fabricated location data without manual input.
/// - Shows "Not sent" and Retry inline when offline or submission fails.
class VolunteerEmergencySosPopup extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerRegistrationL10n l10n;
  final bool hasInternetConnection;
  final VolunteerSosGpsDetector? onDetectGpsLocation;
  final VolunteerSosSubmitCallback? onSubmitSos;
  final VolunteerSosPersistOfflineCallback? onPersistOfflineSos;
  final VolunteerPhoneDialCallback? onCallHotline;
  final DateTime Function()? nowProvider;

  const VolunteerEmergencySosPopup({
    super.key,
    required this.applicationRecord,
    required this.l10n,
    required this.hasInternetConnection,
    this.onDetectGpsLocation,
    this.onSubmitSos,
    this.onPersistOfflineSos,
    this.onCallHotline,
    this.nowProvider,
  });

  @override
  State<VolunteerEmergencySosPopup> createState() =>
      _VolunteerEmergencySosPopupState();
}

class _VolunteerEmergencySosPopupState
    extends State<VolunteerEmergencySosPopup> {
  VolunteerSosType? _selectedType;
  final TextEditingController _otherDescriptionController =
      TextEditingController();
  late VolunteerSosLocationSnapshot _location;
  Timer? _gpsTimeoutTimer;
  bool _isSubmitting = false;
  RescueRequestModel? _notSentRequest;
  bool _savedLocally = false;
  String? _inlineFeedbackMessage;

  VolunteerRegistrationL10n get _l10n => widget.l10n;

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    // Seed only truthful application location without fabricating GPS coords.
    _location = VolunteerSosLocationSnapshot(
      area: widget.applicationRecord.dsDivision.trim(),
      district: widget.applicationRecord.district.trim(),
    );
    unawaited(_detectCurrentLocation());
  }

  @override
  void dispose() {
    _gpsTimeoutTimer?.cancel();
    _gpsTimeoutTimer = null;
    _otherDescriptionController.dispose();
    super.dispose();
  }

  Future<T?> _awaitWithCancelableTimeout<T>(
    Future<T> future,
    Duration duration,
  ) {
    final completer = Completer<T?>();
    _gpsTimeoutTimer?.cancel();
    _gpsTimeoutTimer = Timer(duration, () {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    });
    future.then(
      (value) {
        _gpsTimeoutTimer?.cancel();
        if (!completer.isCompleted) {
          completer.complete(value);
        }
      },
      onError: (_) {
        _gpsTimeoutTimer?.cancel();
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    );
    return completer.future;
  }

  Future<void> _detectCurrentLocation() async {
    VolunteerSosLocationSnapshot? detected;
    try {
      if (widget.onDetectGpsLocation != null) {
        detected = await widget.onDetectGpsLocation!();
      } else {
        detected = await _tryDeviceGpsLookup();
      }
    } catch (_) {
      detected = null;
    }
    if (!mounted || detected == null) return;
    if (detected.hasValidLocation ||
        (detected.latitude != null && detected.longitude != null)) {
      setState(() {
        _location = detected!;
      });
    }
  }

  Future<VolunteerSosLocationSnapshot?> _tryDeviceGpsLookup() async {
    try {
      final serviceEnabled = await _awaitWithCancelableTimeout(
        Geolocator.isLocationServiceEnabled(),
        const Duration(seconds: 2),
      );
      if (serviceEnabled != true || !mounted) return null;

      final permission = await _awaitWithCancelableTimeout(
        Geolocator.checkPermission(),
        const Duration(seconds: 2),
      );
      if (permission == null ||
          permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          !mounted) {
        return null;
      }

      final pos = await _awaitWithCancelableTimeout(
        Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        ),
        const Duration(seconds: 3),
      );
      if (pos == null || !mounted) return null;

      return VolunteerSosLocationSnapshot(
        area: widget.applicationRecord.dsDivision.trim(),
        district: widget.applicationRecord.district.trim(),
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy,
        updatedAt: _now(),
      );
    } catch (_) {
      return null;
    }
  }

  String _categoryWireValue(VolunteerSosType type) {
    switch (type) {
      case VolunteerSosType.medical:
        return 'Medical';
      case VolunteerSosType.accident:
        return 'Accident';
      case VolunteerSosType.trapped:
        return 'Trapped';
      case VolunteerSosType.other:
        return 'Other';
    }
  }

  Future<bool> _persistOfflineSafely(RescueRequestModel offlineRequest) async {
    var persisted = true;
    if (widget.onPersistOfflineSos != null) {
      try {
        persisted = await widget.onPersistOfflineSos!(offlineRequest);
      } catch (_) {
        persisted = false;
      }
    }
    if (persisted) {
      RescueRequestRepository.instance.addRequest(offlineRequest);
    }
    return persisted;
  }

  Future<void> _handleSendSos() async {
    final selectedType = _selectedType;
    if (_isSubmitting || selectedType == null) return;

    setState(() {
      _isSubmitting = true;
      _inlineFeedbackMessage = null;
    });

    final now = _now();
    // Never submit leftover "Other" description for Medical/Accident/Trapped.
    final description = selectedType == VolunteerSosType.other
        ? _otherDescriptionController.text.trim()
        : '';

    final draft = RescueRequestModel(
      localReferenceId: 'RL-SOS-${now.millisecondsSinceEpoch % 1000000}',
      emergencyCategory: _categoryWireValue(selectedType),
      location: _location.displayTitle,
      latitude: _location.latitude,
      longitude: _location.longitude,
      affectedPersonCount: 1,
      urgency: 'Standard',
      description: description,
      contactNumber: widget.applicationRecord.maskedPhoneNumber ?? '',
      createdAt: now,
      transmissionStatus:
          widget.hasInternetConnection ? 'Sending' : 'Not sent',
    );

    if (!widget.hasInternetConnection) {
      final offlineRequest = draft.copyWith(transmissionStatus: 'Not sent');
      final persisted = await _persistOfflineSafely(offlineRequest);
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _notSentRequest = offlineRequest;
        _savedLocally = persisted;
      });
      return;
    }

    RescueRequestModel? response;
    if (widget.onSubmitSos != null) {
      try {
        response = await widget.onSubmitSos!(draft, true);
      } catch (_) {
        response = null;
      }
    }

    if (!mounted) return;

    if (response != null && response.isReceived) {
      RescueRequestRepository.instance.addRequest(response);
      Navigator.of(context).pop<RescueRequestModel>(response);
      return;
    }

    final fallbackNotSent = draft.copyWith(transmissionStatus: 'Not sent');
    final persisted = await _persistOfflineSafely(fallbackNotSent);
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _notSentRequest = fallbackNotSent;
      _savedLocally = persisted;
    });
  }

  Future<void> _handleRetryNotSent() async {
    final existing = _notSentRequest;
    if (_isSubmitting || existing == null) return;
    final l10n = _l10n;

    if (!widget.hasInternetConnection || widget.onSubmitSos == null) {
      setState(() {
        _inlineFeedbackMessage = l10n.retryStillOfflineError;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _inlineFeedbackMessage = null;
    });

    RescueRequestModel? response;
    try {
      response = await widget.onSubmitSos!(
        existing.copyWith(transmissionStatus: 'Sending'),
        true,
      );
    } catch (_) {
      response = null;
    }

    if (!mounted) return;

    if (response != null && response.isReceived) {
      final alreadyTracked = RescueRequestRepository.instance.requests.any(
        (r) => r.localReferenceId == response!.localReferenceId,
      );
      if (alreadyTracked) {
        RescueRequestRepository.instance.updateRequest(response);
      } else {
        RescueRequestRepository.instance.addRequest(response);
      }
      Navigator.of(context).pop<RescueRequestModel>(response);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _inlineFeedbackMessage = l10n.retryStillOfflineError;
    });
  }

  Future<void> _handleCallHotline(String number) async {
    final l10n = _l10n;
    var opened = false;
    try {
      if (widget.onCallHotline != null) {
        opened = await widget.onCallHotline!(number);
      } else {
        final uri = Uri(scheme: 'tel', path: number);
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      opened = false;
    }
    if (!mounted || opened) return;
    setState(() {
      _inlineFeedbackMessage = l10n.dialerUnsupportedNotice(number);
    });
  }

  void _handleDismiss() {
    if (_isSubmitting) return;
    Navigator.of(context).pop<RescueRequestModel?>(null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final notSent = _notSentRequest;

    return PopScope(
      canPop: !_isSubmitting,
      child: Dialog(
        key: const Key('volunteer_emergency_sos_popup'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: notSent == null
                ? _buildSelectionContent(l10n)
                : _buildNotSentContent(l10n, notSent),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(VolunteerRegistrationL10n l10n, {required String subtitle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.sos_rounded,
            color: VolunteerRegPalette.requiredRed,
            size: 21,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.emergencySosTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13,
                    color: VolunteerRegPalette.mutedSlate,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          key: const Key('volunteer_sos_popup_close_button'),
          onPressed: _isSubmitting ? null : _handleDismiss,
          tooltip: l10n.closeTooltip,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          icon: const Icon(
            Icons.close_rounded,
            size: 22,
            color: VolunteerRegPalette.mutedSlate,
          ),
        ),
      ],
    );
  }

  Widget _buildSimulatedPreviewBanner(VolunteerRegistrationL10n l10n) {
    return Container(
      key: const Key('volunteer_sos_popup_simulated_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4EC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFFD8A8)),
      ),
      child: Text(
        l10n.simulatedPreviewSosLabel,
        style: l10n.applyStyle(
          const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFFC05621),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionContent(VolunteerRegistrationL10n l10n) {
    final canSend = _selectedType != null && !_isSubmitting;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(l10n, subtitle: l10n.selectEmergencyTypeSubtitle),
        if (widget.applicationRecord.isSimulatedPreview) ...[
          const SizedBox(height: 12),
          _buildSimulatedPreviewBanner(l10n),
        ],
        const SizedBox(height: 16),
        _buildEmergencyTypeGrid(l10n),
        if (_selectedType == VolunteerSosType.other) ...[
          const SizedBox(height: 14),
          _buildOtherDescriptionField(l10n),
        ],
        const SizedBox(height: 18),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            key: const Key('volunteer_sos_send_button'),
            onPressed: canSend ? _handleSendSos : null,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: VolunteerRegPalette.requiredRed,
              disabledBackgroundColor: VolunteerRegPalette.disabledButtonBg,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isSubmitting
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          l10n.sendingSosNowTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Text(
                    l10n.sendSosButton,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            key: const Key('volunteer_sos_cancel_button'),
            onPressed: _isSubmitting ? null : _handleDismiss,
            style: TextButton.styleFrom(
              foregroundColor: VolunteerRegPalette.navy,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            ),
            child: Text(
              l10n.availabilityCancelAction,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmergencyTypeGrid(VolunteerRegistrationL10n l10n) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildTypeCard(
                  l10n,
                  type: VolunteerSosType.medical,
                  icon: Icons.medical_services_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildTypeCard(
                  l10n,
                  type: VolunteerSosType.accident,
                  icon: Icons.directions_car_outlined,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildTypeCard(
                  l10n,
                  type: VolunteerSosType.trapped,
                  icon: Icons.person_outline_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildTypeCard(
                  l10n,
                  type: VolunteerSosType.other,
                  icon: Icons.more_horiz_rounded,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTypeCard(
    VolunteerRegistrationL10n l10n, {
    required VolunteerSosType type,
    required IconData icon,
  }) {
    final selected = _selectedType == type;
    return Material(
      color: selected ? const Color(0xFFF0FDFA) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('volunteer_sos_type_${type.name}'),
        borderRadius: BorderRadius.circular(14),
        onTap: _isSubmitting
            ? null
            : () {
                setState(() {
                  _selectedType = type;
                });
              },
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? VolunteerRegPalette.accentTeal
                  : VolunteerRegPalette.cardBorder,
              width: selected ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 21,
                color: selected
                    ? VolunteerRegPalette.accentTeal
                    : VolunteerRegPalette.navy,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.sosTypeLabel(type),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: VolunteerRegPalette.navy,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Container(
                  key: Key('volunteer_sos_type_check_${type.name}'),
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: VolunteerRegPalette.accentTeal,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtherDescriptionField(VolunteerRegistrationL10n l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.specifyEmergencyOptionalLabel,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: VolunteerRegPalette.navy,
            ),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('volunteer_sos_other_description_field'),
          controller: _otherDescriptionController,
          enabled: !_isSubmitting,
          minLines: 2,
          maxLines: 3,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 13.5,
              color: VolunteerRegPalette.navy,
            ),
          ),
          decoration: InputDecoration(
            hintText: l10n.specifyEmergencyPlaceholder,
            hintStyle: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.placeholder,
              ),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: VolunteerRegPalette.stepInactiveBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: VolunteerRegPalette.stepInactiveBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: VolunteerRegPalette.accentTeal,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotSentContent(
    VolunteerRegistrationL10n l10n,
    RescueRequestModel request,
  ) {
    final sosType = volunteerSosTypeFromWire(request.emergencyCategory);
    final hotline = resolveVerifiedSosHotline(sosType);
    final waitingCount = RescueRequestRepository.instance.requests
        .where((r) => r.isNotSent)
        .length;

    final String statusDetails;
    if (!_savedLocally) {
      statusDetails = l10n.offlineSosSaveFailedBody;
    } else if (!widget.hasInternetConnection) {
      statusDetails = l10n.sosOfflineQueuedMessage;
    } else {
      statusDetails = l10n.sosNoBackendConfiguredMessage;
    }

    return Column(
      key: const Key('volunteer_sos_popup_not_sent_state'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(l10n, subtitle: l10n.offlineSosSubtitle),
        if (widget.applicationRecord.isSimulatedPreview) ...[
          const SizedBox(height: 12),
          _buildSimulatedPreviewBanner(l10n),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4EC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFFD8A8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFECE5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      l10n.sosNotSentLabel,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFC05621),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${l10n.sosTypeLabel(sosType)} · ${request.localReferenceId}',
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                statusDetails,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 12.5,
                    color: VolunteerRegPalette.navy,
                    height: 1.4,
                  ),
                ),
              ),
              if (_savedLocally && waitingCount > 0) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.waitingSosCountPill(waitingCount),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFC05621),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_inlineFeedbackMessage != null) ...[
          const SizedBox(height: 10),
          Text(
            _inlineFeedbackMessage!,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: VolunteerRegPalette.requiredRed,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          height: 46,
          child: ElevatedButton(
            key: const Key('volunteer_sos_popup_retry_button'),
            onPressed: _isSubmitting ? null : _handleRetryNotSent,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: VolunteerRegPalette.accentTeal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    l10n.retryNowButton,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('volunteer_sos_popup_call_117_button'),
                onPressed: _isSubmitting
                    ? null
                    : () => _handleCallHotline(hotline),
                style: OutlinedButton.styleFrom(
                  foregroundColor: VolunteerRegPalette.requiredRed,
                  side: const BorderSide(
                    color: VolunteerRegPalette.requiredRed,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  l10n.callShortButtonLabel(hotline),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextButton(
                key: const Key('volunteer_sos_cancel_button'),
                onPressed: _isSubmitting ? null : _handleDismiss,
                style: TextButton.styleFrom(
                  foregroundColor: VolunteerRegPalette.navy,
                ),
                child: Text(
                  l10n.closeTooltip,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
