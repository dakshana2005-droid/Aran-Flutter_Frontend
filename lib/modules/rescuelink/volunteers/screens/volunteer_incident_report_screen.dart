import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_emergency_sos_popup.dart';
import '../widgets/volunteer_face_camera_screen.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_delivery_completed_screen.dart'
    show VolunteerDeliveryConnectivityPill;
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell;
import 'volunteer_incident_report_sent_screen.dart';

typedef VolunteerDetectIncidentLocationCallback
    = Future<VolunteerIncidentLocation?> Function();
typedef VolunteerPickIncidentPhotoCallback
    = Future<VolunteerPickedImage?> Function();
typedef VolunteerSubmitIncidentReportCallback
    = Future<VolunteerIncidentSubmissionResult> Function(
  VolunteerIncidentSubmissionRequest request,
);

/// Screens 35 & 36: State-driven Volunteer Ground Incident Reporting form.
///
/// Supports incident type selection, real GPS / manually adjusted pin location
/// without fabricating coordinates, severity selection, validated 500-char
/// description, optional live-camera photo evidence, durable offline Pending sync
/// queueing (when enabled), and navigation to Screen 37 only after server
/// acknowledgement.
class VolunteerIncidentReportScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final bool hasDurableOfflineSync;
  final VolunteerDetectIncidentLocationCallback? onDetectIncidentLocation;
  final VolunteerPickIncidentPhotoCallback? onPickIncidentPhoto;
  final VolunteerSubmitIncidentReportCallback? onSubmitIncidentReport;
  final VolunteerIncidentLocation? initialLocationOverride;
  final VoidCallback? onBackToHome;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final Future<void> Function()? onSosTriggered;
  final DateTime Function()? nowProvider;

  const VolunteerIncidentReportScreen({
    super.key,
    required this.applicationRecord,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.hasDurableOfflineSync = false,
    this.onDetectIncidentLocation,
    this.onPickIncidentPhoto,
    this.onSubmitIncidentReport,
    this.initialLocationOverride,
    this.onBackToHome,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.nowProvider,
  });

  @override
  State<VolunteerIncidentReportScreen> createState() =>
      _VolunteerIncidentReportScreenState();
}

class _VolunteerIncidentReportScreenState
    extends State<VolunteerIncidentReportScreen> {
  static const int _maxDescriptionLength = 500;

  final TextEditingController _descriptionController = TextEditingController();
  late final String _idempotencyKey;

  VolunteerIncidentType? _selectedType;
  VolunteerIncidentSeverity? _selectedSeverity;
  VolunteerIncidentLocation? _location;
  VolunteerPickedImage? _photoEvidence;

  bool _isDetectingLocation = false;
  bool _locationPermissionDenied = false;
  bool _isCapturingPhoto = false;
  bool _isSubmitting = false;
  bool _isOpeningSos = false;
  String? _submissionErrorMessage;
  VolunteerIncidentReportRecord? _pendingOfflineRecord;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  bool get _isAuthorized => widget.applicationRecord.canAccessVolunteerDashboard;

  bool get _hasValidLocation =>
      _location != null && _location!.hasValidCoordinates;

  bool get _hasValidDescription {
    final raw = _descriptionController.text;
    return raw.trim().isNotEmpty && raw.length <= _maxDescriptionLength;
  }

  bool get _canSubmit {
    if (!_isAuthorized || _isSubmitting || _pendingOfflineRecord != null) {
      return false;
    }
    if (_selectedType == null ||
        !_hasValidLocation ||
        _selectedSeverity == null ||
        !_hasValidDescription) {
      return false;
    }
    if (widget.hasInternetConnection) {
      return widget.onSubmitIncidentReport != null;
    }
    return widget.hasDurableOfflineSync;
  }

  @override
  void initState() {
    super.initState();
    _idempotencyKey =
        'INC-${widget.applicationRecord.volunteerId ?? "VOL"}-${_now().millisecondsSinceEpoch}';
    _descriptionController.addListener(_onDescriptionChanged);
    if (widget.initialLocationOverride != null) {
      _location = widget.initialLocationOverride;
    } else {
      unawaited(_detectLocation());
    }
  }

  @override
  void dispose() {
    _descriptionController.removeListener(_onDescriptionChanged);
    _descriptionController.dispose();
    super.dispose();
  }

  void _onDescriptionChanged() {
    if (mounted) {
      setState(() {
        _submissionErrorMessage = null;
      });
    }
  }

  Future<void> _detectLocation() async {
    if (_isDetectingLocation) return;
    setState(() {
      _isDetectingLocation = true;
      _locationPermissionDenied = false;
    });

    VolunteerIncidentLocation? detected;
    var denied = false;

    try {
      if (widget.onDetectIncidentLocation != null) {
        detected = await widget.onDetectIncidentLocation!();
      } else {
        final serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (serviceEnabled) {
          var permission = await Geolocator.checkPermission();
          if (permission == LocationPermission.denied) {
            permission = await Geolocator.requestPermission();
          }
          if (permission == LocationPermission.denied ||
              permission == LocationPermission.deniedForever) {
            denied = true;
          } else {
            final pos = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 8),
              ),
            );
            final district = widget.applicationRecord.district.trim();
            final ds = widget.applicationRecord.dsDivision.trim();
            final label = [
              if (ds.isNotEmpty) ds,
              if (district.isNotEmpty) district,
            ].join(', ');
            detected = VolunteerIncidentLocation(
              latitude: pos.latitude,
              longitude: pos.longitude,
              displayName: label.isNotEmpty
                  ? label
                  : '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}',
              accuracyMeters: pos.accuracy,
              recordedAt: pos.timestamp,
              isManualPin: false,
            );
          }
        }
      }
    } catch (_) {
      detected = null;
    }

    if (!mounted) return;
    setState(() {
      _isDetectingLocation = false;
      _locationPermissionDenied = denied;
      if (detected != null && detected.hasValidCoordinates) {
        _location = detected;
      }
    });
  }

  Future<void> _openAdjustPinDialog() async {
    final l10n = _l10n;
    final baseLat = _location?.latitude ?? 9.6615;
    final baseLng = _location?.longitude ?? 80.0255;
    var draftLat = baseLat;
    var draftLng = baseLng;
    var relativeOffset = const Offset(0.5, 0.5);

    final confirmed = await showDialog<VolunteerIncidentLocation>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                l10n.adjustPinDialogTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 17,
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
                    l10n.adjustPinInstruction,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 13,
                        color: VolunteerRegPalette.mutedSlate,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      const boxW = 260.0;
                      const boxH = 180.0;
                      return SizedBox(
                        width: boxW,
                        height: boxH,
                        child: GestureDetector(
                          key: const Key('volunteer_incident_adjust_pin_canvas'),
                          onTapDown: (details) {
                            final dx =
                                (details.localPosition.dx / boxW).clamp(0.1, 0.9);
                            final dy =
                                (details.localPosition.dy / boxH).clamp(0.1, 0.9);
                            setDialogState(() {
                              relativeOffset = Offset(dx, dy);
                              draftLat = baseLat + (0.5 - dy) * 0.02;
                              draftLng = baseLng + (dx - 0.5) * 0.02;
                            });
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              height: boxH,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5F2F0),
                                border: Border.all(
                                  color: VolunteerRegPalette.cardBorder,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _IncidentMapPreviewPainter(),
                                    ),
                                  ),
                                  Positioned(
                                    left: (relativeOffset.dx * boxW) - 16,
                                    top: (relativeOffset.dy * boxH) - 16,
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: VolunteerRegPalette.accentTeal
                                            .withValues(alpha: 0.22),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.location_on_rounded,
                                          color: VolunteerRegPalette.accentTeal,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${draftLat.toStringAsFixed(4)}, ${draftLng.toStringAsFixed(4)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: VolunteerRegPalette.mutedSlate,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.withdrawCancelButton),
                ),
                ElevatedButton(
                  key: const Key('volunteer_incident_confirm_pin_button'),
                  onPressed: () {
                    final existingName = _location?.displayName.trim() ?? '';
                    final fallbackDistrict =
                        widget.applicationRecord.district.trim();
                    final fallbackDs =
                        widget.applicationRecord.dsDivision.trim();
                    final fallbackName = [
                      if (fallbackDs.isNotEmpty) fallbackDs,
                      if (fallbackDistrict.isNotEmpty) fallbackDistrict,
                    ].join(', ');
                    Navigator.of(dialogContext).pop(
                      VolunteerIncidentLocation(
                        latitude: draftLat,
                        longitude: draftLng,
                        displayName: existingName.isNotEmpty
                            ? existingName
                            : (fallbackName.isNotEmpty
                                ? fallbackName
                                : '${draftLat.toStringAsFixed(4)}, ${draftLng.toStringAsFixed(4)}'),
                        accuracyMeters: null,
                        recordedAt: _now(),
                        isManualPin: true,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VolunteerRegPalette.accentTeal,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(l10n.confirmPinButton),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != null && mounted) {
      setState(() {
        _location = confirmed;
        _locationPermissionDenied = false;
      });
    }
  }

  Future<void> _handleCaptureOrRetakePhoto() async {
    if (_isCapturingPhoto || _isSubmitting) return;
    final l10n = _l10n;
    setState(() {
      _isCapturingPhoto = true;
    });

    VolunteerPickedImage? captured;
    try {
      if (widget.onPickIncidentPhoto != null) {
        captured = await widget.onPickIncidentPhoto!();
      } else {
        if (!kIsWeb) {
          var status = await Permission.camera.status;
          if (!status.isGranted) {
            status = await Permission.camera.request();
          }
          if (!status.isGranted) {
            if (mounted) {
              _showSnackBar(
                l10n.incidentCameraPermissionDeniedError,
                isError: true,
              );
            }
            return;
          }
        }
        if (!mounted) return;
        captured = await Navigator.of(context).push<VolunteerPickedImage>(
          MaterialPageRoute<VolunteerPickedImage>(
            fullscreenDialog: true,
            settings: const RouteSettings(name: '/volunteer-incident-photo'),
            builder: (_) => VolunteerFaceCameraScreen.document(
              l10n: l10n,
              title: l10n.incidentPhotoCameraTitle,
              fileNamePrefix: 'incident_photo',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar(l10n.qrScannerUnavailableError, isError: true);
      }
      return;
    } finally {
      if (mounted) {
        setState(() {
          _isCapturingPhoto = false;
        });
      }
    }

    if (!mounted || captured == null) return;
    setState(() {
      _photoEvidence = captured;
    });
  }

  void _handleRemovePhoto() {
    if (_isSubmitting) return;
    setState(() {
      _photoEvidence = null;
    });
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) return;
    final l10n = _l10n;
    final selectedType = _selectedType;
    final location = _location;
    final severity = _selectedSeverity;
    final description = _descriptionController.text.trim();

    if (selectedType == null ||
        location == null ||
        !location.hasValidCoordinates ||
        severity == null ||
        description.isEmpty ||
        _descriptionController.text.length > _maxDescriptionLength) {
      return;
    }

    final request = VolunteerIncidentSubmissionRequest(
      volunteer: widget.applicationRecord,
      type: selectedType,
      location: location,
      severity: severity,
      description: description,
      photoEvidence: _photoEvidence,
      idempotencyKey: _idempotencyKey,
      submittedAt: _now(),
    );

    if (!widget.hasInternetConnection) {
      if (!widget.hasDurableOfflineSync) {
        setState(() {
          _submissionErrorMessage = l10n.incidentOfflineMemoryOnlyNote;
        });
        return;
      }
      setState(() {
        _isSubmitting = true;
        _submissionErrorMessage = null;
      });
      final localRecord = VolunteerIncidentReportRecord(
        localId: 'LOCAL-${_now().millisecondsSinceEpoch}',
        referenceCode: 'PENDING-SYNC',
        type: selectedType,
        location: location,
        severity: severity,
        description: description,
        status: VolunteerIncidentReportStatus.pendingSync,
        submittedAt: request.submittedAt,
        idempotencyKey: _idempotencyKey,
        supportsAdminReview: false,
        isSimulated: widget.applicationRecord.isSimulatedPreview,
        photoFileName: _photoEvidence?.fileName,
      );
      await VolunteerOfflineIncidentQueueStore.instance.enqueue(localRecord);
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _pendingOfflineRecord = localRecord;
      });
      return;
    }

    final submitCallback = widget.onSubmitIncidentReport;
    if (submitCallback == null) {
      setState(() {
        _submissionErrorMessage = l10n.incidentServiceUnavailableError;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submissionErrorMessage = null;
    });

    VolunteerIncidentSubmissionResult result;
    try {
      result = await submitCallback(request);
    } catch (_) {
      result = VolunteerIncidentSubmissionResult(
        status: VolunteerIncidentSubmissionStatus.networkError,
        errorMessage: l10n.verificationNetworkError,
      );
    }

    if (!mounted) return;

    if (result.isAcknowledged) {
      await VolunteerOfflineIncidentQueueStore.instance
          .removeByIdempotencyKey(_idempotencyKey);
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/volunteer-incident-report-sent'),
          builder: (_) => VolunteerIncidentReportSentScreen(
            applicationRecord: widget.applicationRecord,
            reportRecord: result.record!,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            hasInternetConnection: widget.hasInternetConnection,
            onBackToHome: widget.onBackToHome,
            onReportAnother: (sentContext) {
              Navigator.of(sentContext).pushReplacement<void, void>(
                MaterialPageRoute<void>(
                  settings:
                      const RouteSettings(name: '/volunteer-incident-report'),
                  builder: (_) => VolunteerIncidentReportScreen(
                    applicationRecord: widget.applicationRecord,
                    initialLanguage: widget.initialLanguage,
                    unreadNotificationCount: widget.unreadNotificationCount,
                    hasInternetConnection: widget.hasInternetConnection,
                    hasDurableOfflineSync: widget.hasDurableOfflineSync,
                    onDetectIncidentLocation: widget.onDetectIncidentLocation,
                    onPickIncidentPhoto: widget.onPickIncidentPhoto,
                    onSubmitIncidentReport: widget.onSubmitIncidentReport,
                    onBackToHome: widget.onBackToHome,
                    onNotificationsPressed: widget.onNotificationsPressed,
                    onTabSelected: widget.onTabSelected,
                    onSosTriggered: widget.onSosTriggered,
                    nowProvider: widget.nowProvider,
                  ),
                ),
              );
            },
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
            onSosTriggered: widget.onSosTriggered,
          ),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = false;
      _submissionErrorMessage = result.errorMessage ??
          switch (result.status) {
            VolunteerIncidentSubmissionStatus.networkError =>
              l10n.verificationNetworkError,
            VolunteerIncidentSubmissionStatus.serviceUnavailable =>
              l10n.incidentServiceUnavailableError,
            VolunteerIncidentSubmissionStatus.unauthorized =>
              l10n.donorPickupUnauthorizedBody,
            _ => l10n.incidentServiceUnavailableError,
          };
    });
  }

  Future<void> _retryPendingSync() async {
    final pending = _pendingOfflineRecord;
    if (pending == null || _isSubmitting) return;
    final l10n = _l10n;
    if (!widget.hasInternetConnection) {
      setState(() {
        _submissionErrorMessage = l10n.verificationNetworkError;
      });
      return;
    }
    final submitCallback = widget.onSubmitIncidentReport;
    if (submitCallback == null) {
      setState(() {
        _submissionErrorMessage = l10n.incidentServiceUnavailableError;
      });
      return;
    }
    setState(() {
      _isSubmitting = true;
      _submissionErrorMessage = null;
    });
    VolunteerIncidentSubmissionResult result;
    try {
      result = await submitCallback(
        VolunteerIncidentSubmissionRequest(
          volunteer: widget.applicationRecord,
          type: pending.type,
          location: pending.location,
          severity: pending.severity,
          description: pending.description,
          photoEvidence: _photoEvidence,
          idempotencyKey: pending.idempotencyKey,
          submittedAt: pending.submittedAt,
        ),
      );
    } catch (_) {
      result = VolunteerIncidentSubmissionResult(
        status: VolunteerIncidentSubmissionStatus.networkError,
        errorMessage: l10n.verificationNetworkError,
      );
    }
    if (!mounted) return;
    if (result.isAcknowledged) {
      await VolunteerOfflineIncidentQueueStore.instance
          .removeByIdempotencyKey(pending.idempotencyKey);
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/volunteer-incident-report-sent'),
          builder: (_) => VolunteerIncidentReportSentScreen(
            applicationRecord: widget.applicationRecord,
            reportRecord: result.record!,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            hasInternetConnection: widget.hasInternetConnection,
            onBackToHome: widget.onBackToHome,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
            onSosTriggered: widget.onSosTriggered,
          ),
        ),
      );
      return;
    }
    setState(() {
      _isSubmitting = false;
      _submissionErrorMessage =
          result.errorMessage ?? l10n.verificationNetworkError;
    });
  }

  Future<void> _handleSos() async {
    if (_isOpeningSos) return;
    _isOpeningSos = true;
    try {
      if (widget.onSosTriggered != null) {
        await widget.onSosTriggered!();
        return;
      }
      await showVolunteerEmergencySosPopup(
        context: context,
        applicationRecord: widget.applicationRecord,
        l10n: _l10n,
        hasInternetConnection: widget.hasInternetConnection,
      );
    } finally {
      _isOpeningSos = false;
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

  String _incidentTypeLabel(
    VolunteerRegistrationL10n l10n,
    VolunteerIncidentType type,
  ) {
    return switch (type) {
      VolunteerIncidentType.flood => l10n.incidentTypeFlood,
      VolunteerIncidentType.landslide => l10n.incidentTypeLandslide,
      VolunteerIncidentType.fire => l10n.incidentTypeFire,
      VolunteerIncidentType.roadBlocked => l10n.incidentTypeRoadBlocked,
      VolunteerIncidentType.other => l10n.incidentTypeOther,
    };
  }

  String _missingFieldsSummary(VolunteerRegistrationL10n l10n) {
    final missing = <String>[];
    if (_selectedType == null) missing.add(l10n.missingFieldType);
    if (!_hasValidLocation) missing.add(l10n.missingFieldLocation);
    if (_selectedSeverity == null) missing.add(l10n.missingFieldSeverity);
    if (!_hasValidDescription) missing.add(l10n.missingFieldDescription);
    return l10n.incidentStillNeededPrefix(missing.join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final missingFieldsText =
        (_selectedType == null ||
                !_hasValidLocation ||
                _selectedSeverity == null ||
                !_hasValidDescription)
            ? _missingFieldsSummary(l10n)
            : null;

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: widget.initialLanguage,
              onLanguageChanged: (_) {},
              onLeadingPressed: () => Navigator.of(context).maybePop(),
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey: const Key('volunteer_incident_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey: const Key('volunteer_incident_notification_button'),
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
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.donorPickupUnauthorizedBody,
                        textAlign: TextAlign.center,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 14,
                            color: VolunteerRegPalette.mutedSlate,
                          ),
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.reportIncidentTitle,
                                    key: const Key(
                                      'volunteer_incident_report_title',
                                    ),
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
                                    l10n.reportIncidentSubtitle,
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 13.5,
                                        color: VolunteerRegPalette.mutedSlate,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            VolunteerDeliveryConnectivityPill(
                              isOnline: widget.hasInternetConnection,
                              l10n: l10n,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildEmergencyWarningCard(l10n),
                        const SizedBox(height: 12),
                        _buildIncidentTypeCard(l10n),
                        const SizedBox(height: 12),
                        _buildLocationCard(l10n),
                        const SizedBox(height: 12),
                        _buildSeverityCard(l10n),
                        const SizedBox(height: 12),
                        _buildDescriptionCard(l10n),
                        const SizedBox(height: 12),
                        _buildPhotoCard(l10n),
                        const SizedBox(height: 12),
                        _buildOfflineNote(l10n),
                        if (_pendingOfflineRecord != null) ...[
                          const SizedBox(height: 12),
                          _buildPendingSyncCard(l10n, _pendingOfflineRecord!),
                        ],
                        if (_submissionErrorMessage != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _submissionErrorMessage!,
                            key: const Key('volunteer_incident_error_text'),
                            textAlign: TextAlign.center,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: VolunteerRegPalette.requiredRed,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          key: const Key('volunteer_incident_submit_button'),
                          onPressed: _canSubmit ? _handleSubmit : null,
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: VolunteerRegPalette.accentTeal,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                VolunteerRegPalette.disabledButtonBg,
                            disabledForegroundColor:
                                VolunteerRegPalette.disabledButtonFg,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_outlined, size: 18),
                          label: Text(
                            l10n.incidentSubmitReportButton,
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
                        if (missingFieldsText != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            missingFieldsText,
                            key: const Key('volunteer_incident_still_needed'),
                            textAlign: TextAlign.center,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 12.5,
                                color: VolunteerRegPalette.mutedSlate,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          VolunteerBottomNavBar(
            l10n: l10n,
            activeTab: VolunteerNavTab.home,
            onTabSelected: (tab) {
              if (tab == VolunteerNavTab.home) {
                Navigator.of(context).maybePop();
                return;
              }
              widget.onTabSelected?.call(tab);
            },
            onSosTriggered: _handleSos,
            onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildEmergencyWarningCard(VolunteerRegistrationL10n l10n) {
    return Container(
      key: const Key('volunteer_incident_sos_warning_card'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline_rounded,
              color: VolunteerRegPalette.requiredRed,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              runSpacing: 2,
              children: [
                Text(
                  l10n.incidentEmergencyBannerPrefix,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF7F1D1D),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                InkWell(
                  key: const Key('volunteer_incident_use_sos_link'),
                  onTap: _handleSos,
                  child: Text(
                    l10n.incidentUseSosLink,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 13,
                        color: VolunteerRegPalette.requiredRed,
                        fontWeight: FontWeight.w800,
                        decoration: TextDecoration.underline,
                        decorationColor: VolunteerRegPalette.requiredRed,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncidentTypeCard(VolunteerRegistrationL10n l10n) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RequiredEyebrow(label: l10n.incidentTypeEyebrow, l10n: l10n),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in VolunteerIncidentType.values)
                ChoiceChip(
                  key: Key('volunteer_incident_type_${type.name}'),
                  selected: _selectedType == type,
                  showCheckmark: false,
                  onSelected: (_) {
                    setState(() {
                      _selectedType = type;
                    });
                  },
                  backgroundColor: Colors.white,
                  selectedColor: VolunteerRegPalette.accentTeal,
                  side: BorderSide(
                    color: _selectedType == type
                        ? VolunteerRegPalette.accentTeal
                        : VolunteerRegPalette.cardBorder,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedType == type) ...[
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        _incidentTypeLabel(l10n, type),
                        style: l10n.applyStyle(
                          TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _selectedType == type
                                ? Colors.white
                                : VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(VolunteerRegistrationL10n l10n) {
    final loc = _location;
    final accuracyText = loc == null
        ? (_locationPermissionDenied
            ? l10n.incidentLocationPermissionDenied
            : l10n.incidentLocationUnavailable)
        : (loc.isManualPin
            ? l10n.incidentManualPinLabel
            : (loc.accuracyMeters != null
                ? l10n.incidentGpsAccuracyLabel(loc.accuracyMeters!.round())
                : null));

    return _SectionCard(
      key: const Key('volunteer_incident_location_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RequiredEyebrow(label: l10n.incidentLocationEyebrow, l10n: l10n),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 82,
              width: double.infinity,
              color: const Color(0xFFE5F2F0),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _IncidentMapPreviewPainter(),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: VolunteerRegPalette.accentTeal
                            .withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: VolunteerRegPalette.accentTeal,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isDetectingLocation
                          ? l10n.locatingGpsLabel
                          : (loc?.displayName ??
                              l10n.incidentLocationUnavailable),
                      key: const Key('volunteer_incident_location_name'),
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                    if (accuracyText != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        accuracyText,
                        key: const Key('volunteer_incident_location_accuracy'),
                        style: l10n.applyStyle(
                          TextStyle(
                            fontSize: 12,
                            color: loc == null
                                ? VolunteerRegPalette.requiredRed
                                : VolunteerRegPalette.mutedSlate,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  InkWell(
                    key: const Key('volunteer_incident_adjust_pin_button'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: _openAdjustPinDialog,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Text(
                        l10n.adjustPinAction,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (loc == null && !_isDetectingLocation)
                    InkWell(
                      key: const Key('volunteer_incident_retry_gps_button'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: _detectLocation,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          l10n.retryLocationButton,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: VolunteerRegPalette.accentTeal,
                              decoration: TextDecoration.underline,
                              decorationColor: VolunteerRegPalette.accentTeal,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityCard(VolunteerRegistrationL10n l10n) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RequiredEyebrow(label: l10n.severityEyebrow, l10n: l10n),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SeverityOptionCard(
                  key: const Key('volunteer_incident_severity_low'),
                  title: l10n.severityLowTitle,
                  subtitle: l10n.severityLowSubtitle,
                  selected:
                      _selectedSeverity == VolunteerIncidentSeverity.low,
                  selectedBg: const Color(0xFFECFDF5),
                  selectedBorder: const Color(0xFF16A34A),
                  selectedText: const Color(0xFF15803D),
                  l10n: l10n,
                  onTap: () => setState(
                    () => _selectedSeverity = VolunteerIncidentSeverity.low,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SeverityOptionCard(
                  key: const Key('volunteer_incident_severity_medium'),
                  title: l10n.severityMediumTitle,
                  subtitle: l10n.severityMediumSubtitle,
                  selected:
                      _selectedSeverity == VolunteerIncidentSeverity.medium,
                  selectedBg: const Color(0xFFFFFBEB),
                  selectedBorder: const Color(0xFFD97706),
                  selectedText: const Color(0xFFB45309),
                  l10n: l10n,
                  onTap: () => setState(
                    () => _selectedSeverity = VolunteerIncidentSeverity.medium,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SeverityOptionCard(
                  key: const Key('volunteer_incident_severity_high'),
                  title: l10n.severityHighTitle,
                  subtitle: l10n.severityHighSubtitle,
                  selected:
                      _selectedSeverity == VolunteerIncidentSeverity.high,
                  selectedBg: const Color(0xFFFEF2F2),
                  selectedBorder: VolunteerRegPalette.requiredRed,
                  selectedText: VolunteerRegPalette.requiredRed,
                  l10n: l10n,
                  onTap: () => setState(
                    () => _selectedSeverity = VolunteerIncidentSeverity.high,
                  ),
                ),
              ),
            ],
          ),
          if (_selectedSeverity == VolunteerIncidentSeverity.high) ...[
            const SizedBox(height: 10),
            Text(
              l10n.severityHighSosReminder,
              key: const Key('volunteer_incident_high_sos_reminder'),
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12,
                  color: VolunteerRegPalette.requiredRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDescriptionCard(VolunteerRegistrationL10n l10n) {
    final charCount = _descriptionController.text.length;
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RequiredEyebrow(label: l10n.descriptionEyebrow, l10n: l10n),
          const SizedBox(height: 10),
          TextField(
            key: const Key('volunteer_incident_description_field'),
            controller: _descriptionController,
            maxLines: 4,
            minLines: 3,
            maxLength: _maxDescriptionLength,
            buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
                null,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 14,
                color: VolunteerRegPalette.navy,
                height: 1.4,
              ),
            ),
            decoration: InputDecoration(
              hintText: l10n.descriptionPlaceholder,
              hintStyle: l10n.applyStyle(
                const TextStyle(
                  fontSize: 14,
                  color: VolunteerRegPalette.mutedSlate,
                ),
              ),
              filled: true,
              fillColor: const Color(0xFFF4F7F9),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '$charCount / $_maxDescriptionLength',
              key: const Key('volunteer_incident_description_counter'),
              style: TextStyle(
                fontSize: 12,
                color: charCount > _maxDescriptionLength
                    ? VolunteerRegPalette.requiredRed
                    : VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoCard(VolunteerRegistrationL10n l10n) {
    final photo = _photoEvidence;
    return Container(
      key: const Key('volunteer_incident_photo_card'),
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
              key: const Key('volunteer_incident_add_photo_button'),
              borderRadius: BorderRadius.circular(18),
              onTap: _isCapturingPhoto ? null : _handleCaptureOrRetakePhoto,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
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
                            l10n.addPhotosOptionalTitle,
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
                            l10n.cantTakeOneSkipSubtitle,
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
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          key: const Key('volunteer_incident_photo_preview'),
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
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF157347),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    l10n.incidentPhotoAttachedTitle,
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
                            const SizedBox(height: 2),
                            Text(
                              photo.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: VolunteerRegPalette.mutedSlate,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            key: const Key(
                              'volunteer_incident_retake_photo_button',
                            ),
                            borderRadius: BorderRadius.circular(12),
                            onTap: _isCapturingPhoto
                                ? null
                                : _handleCaptureOrRetakePhoto,
                            child: Container(
                              height: 44,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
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
                                      l10n.retakeCameraPhotoButton,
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
                              'volunteer_incident_remove_photo_button',
                            ),
                            borderRadius: BorderRadius.circular(12),
                            onTap: _handleRemovePhoto,
                            child: Container(
                              height: 44,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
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
                                          color:
                                              VolunteerRegPalette.requiredRed,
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

  Widget _buildOfflineNote(VolunteerRegistrationL10n l10n) {
    final text = widget.hasDurableOfflineSync
        ? l10n.incidentOfflineDurableNote
        : l10n.incidentOfflineMemoryOnlyNote;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: VolunteerRegPalette.mutedSlate,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            key: const Key('volunteer_incident_offline_note'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                color: VolunteerRegPalette.mutedSlate,
                height: 1.35,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPendingSyncCard(
    VolunteerRegistrationL10n l10n,
    VolunteerIncidentReportRecord record,
  ) {
    return Container(
      key: const Key('volunteer_incident_pending_sync_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.incidentPendingSyncTitle,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF92400E),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.incidentPendingSyncBody(record.localId),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF78350F),
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            key: const Key('volunteer_incident_retry_sync_button'),
            onPressed: _isSubmitting ? null : _retryPendingSync,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF92400E),
              side: const BorderSide(color: Color(0xFFD97706)),
            ),
            child: Text(l10n.retrySyncButton),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;

  const _SectionCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
      child: child,
    );
  }
}

class _RequiredEyebrow extends StatelessWidget {
  final String label;
  final VolunteerRegistrationL10n l10n;

  const _RequiredEyebrow({required this.label, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: label,
        style: l10n.applyStyle(
          const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: VolunteerRegPalette.mutedSlate,
            letterSpacing: 0.7,
          ),
        ),
        children: const [
          TextSpan(
            text: ' *',
            style: TextStyle(
              color: VolunteerRegPalette.requiredRed,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeverityOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final Color selectedBg;
  final Color selectedBorder;
  final Color selectedText;
  final VolunteerRegistrationL10n l10n;
  final VoidCallback onTap;

  const _SeverityOptionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.selectedBg,
    required this.selectedBorder,
    required this.selectedText,
    required this.l10n,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? selectedBg : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? selectedBorder : VolunteerRegPalette.cardBorder,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: l10n.applyStyle(
                TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: selected ? selectedText : VolunteerRegPalette.navy,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: l10n.applyStyle(
                TextStyle(
                  fontSize: 11.5,
                  color: selected
                      ? selectedText.withValues(alpha: 0.9)
                      : VolunteerRegPalette.mutedSlate,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IncidentMapPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final waterPaint = Paint()
      ..color = const Color(0xFFCDE9EA)
      ..style = PaintingStyle.fill;

    final waterPath = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.4,
        size.height * 0.56,
        size.width,
        size.height * 0.78,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(waterPath, waterPaint);

    final roadPath = Path()
      ..moveTo(0, size.height * 0.35)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.15,
        size.width,
        size.height * 0.42,
      );
    canvas.drawPath(roadPath, roadPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
