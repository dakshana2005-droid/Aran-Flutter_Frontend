import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/location/device_location_service.dart';
import '../../../../core/location/open_location_code.dart';
import '../../../../app/routes/app_router.dart';
import '../../authentication/services/guest_usage_limit.dart';
import '../../../../l10n/rescuelink_localizations.dart';
import '../../../rescuelink/home/repositories/rescue_profile_repository.dart';
import '../../../rescuelink/sos/models/rescue_request_model.dart';
import '../../../rescuelink/sos/repositories/rescue_request_repository.dart';
import '../../../rescuelink/home/models/emergency_contact_model.dart';
import '../../../rescuelink/sos/services/emergency_sms_fallback_service.dart';
import '../../../rescuelink/sos/services/sos_auto_sms_service.dart';
import '../../../rescuelink/sos/services/sos_sms_gateway.dart';
import '../../../rescuelink/sos/widgets/sos_sms_permission_actions.dart';

/// Result of an actual server SOS transmission attempt.
enum SosTransmissionOutcome { notSent, sending, received, failed }

class SosTransmissionResult {
  final SosTransmissionOutcome outcome;
  final String? serverRequestId;
  final DateTime? acknowledgedAt;
  final String? qrPayload;
  final String? message;

  const SosTransmissionResult({
    required this.outcome,
    this.serverRequestId,
    this.acknowledgedAt,
    this.qrPayload,
    this.message,
  });
}

/// Simplified ARAN Emergency SOS Screen opened after Swipe for SOS on ARAN Home.
///
/// Reuses RescueLink LK's [RescueRequestModel], [RescueRequestRepository],
/// [RescueProfileRepository], and [RescueLinkLocalizations].
class AranSosEmergencyScreen extends StatefulWidget {
  final RescueRequestRepository? requestsRepository;
  final RescueProfileRepository? profileRepository;
  final Future<bool> Function()? isLocationServiceEnabled;
  final Future<LocationPermission> Function()? checkLocationPermission;
  final Future<LocationPermission> Function()? requestLocationPermission;
  final Future<Position> Function()? getCurrentPosition;
  final Future<Position?> Function()? getLastKnownPosition;
  final Future<SosTransmissionResult> Function(RescueRequestModel request)?
  onSubmitSos;
  final VoidCallback? onBackPressed;

  /// Android app SOS: a tap on an emergency type sends the SOS SMS straight
  /// away. Null means "Android app and web"; desktop keeps the form.
  final bool? autoSms;

  /// Sends the automatic SOS SMS. Defaults to the phone's SIM ([SosAutoSmsService]).
  final SosSmsBatchSender? sendSms;

  /// Numbers that receive the automatic SOS SMS. Defaults to [SosAutoSmsConfig.recipients].
  final List<String>? smsRecipients;

  /// Server SMS gateway for numbers the SIM could not text. Defaults to the
  /// ARAN backend when [sendSms] is not overridden.
  final SosSmsGatewaySender? smsGateway;

  /// Clock for the duplicate-SMS window. Defaults to [DateTime.now].
  final DateTime Function()? now;

  /// Pulses the SOS badge. Null means "on, except under `flutter test`"
  /// (a repeating animation never settles); reduce-motion always turns it off.
  final bool? animateSosBadge;

  /// Live position updates while the automatic SOS screen is open, so a fix is
  /// ready when an emergency is tapped. Defaults to the phone's location stream
  /// (only when [getCurrentPosition] is not injected).
  final Stream<Position> Function()? watchPosition;

  /// How long to keep looking for the location of an SOS sent without one
  /// before giving up on the follow-up location SMS.
  final Duration locationFollowUpLimit;

  const AranSosEmergencyScreen({
    super.key,
    this.requestsRepository,
    this.profileRepository,
    this.isLocationServiceEnabled,
    this.checkLocationPermission,
    this.requestLocationPermission,
    this.getCurrentPosition,
    this.getLastKnownPosition,
    this.onSubmitSos,
    this.onBackPressed,
    this.autoSms,
    this.sendSms,
    this.smsRecipients,
    this.smsGateway,
    this.now,
    this.animateSosBadge,
    this.watchPosition,
    this.locationFollowUpLimit = const Duration(minutes: 5),
  });

  @override
  State<AranSosEmergencyScreen> createState() => _AranSosEmergencyScreenState();
}

class _AranSosEmergencyScreenState extends State<AranSosEmergencyScreen> {
  static const Color _bgColor = Color(0xFFF5F8FD);
  static const Color _navy = Color(0xFF173B60);
  static const Color _secondaryBlue = Color(0xFF28669E);
  static const Color _sosRed = Color(0xFFC60019);
  static const Color _sosBrightRed = Color(0xFFE52232);
  static const Color _lightBlueBorder = Color(0xFFCFE0F0);

  static const List<({String id, IconData icon})> _categories = [
    (id: 'Flood', icon: Icons.water_drop_rounded),
    (id: 'Landslide', icon: Icons.terrain_rounded),
    (id: 'Fire', icon: Icons.local_fire_department_rounded),
    (id: 'Medical', icon: Icons.medical_services_rounded),
    (id: 'Trapped', icon: Icons.warning_amber_rounded),
    (id: 'Other', icon: Icons.help_outline_rounded),
  ];

  static const List<String> _urgencyLevels = ['Critical', 'High', 'Moderate'];

  late final RescueRequestRepository _requestsRepo;
  late final RescueProfileRepository _profileRepo;

  final _manualLocationController = TextEditingController();
  final _smsRecipientController = TextEditingController();
  final _peopleAffectedController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _additionalDetailsController = TextEditingController();

  String? _selectedCategory;
  String? _selectedUrgency;

  bool _isDetailsExpanded = false;
  bool _showManualLocationInput = false;
  bool _isCapturingGps = false;
  bool _isSubmitting = false;

  double? _latitude;
  double? _longitude;
  double? _locationAccuracyMeters;
  DateTime? _locationCapturedAtUtc;
  String _locationStatus = 'Location not captured yet';

  String? _validationError;
  RescueRequestModel? _latestSavedRequest;
  String? _transmissionMessage;
  SosTransmissionOutcome? _transmissionOutcome;
  String? _submissionClientRequestId;
  RescueRequestModel? _pendingSosRequest;
  List<EmergencyContactModel> _emergencyContacts = const [];
  final Set<String> _selectedEmergencyContactIds = {};
  bool _showSmsFallback = false;

  /// Rescue-team SMS number used by the device SMS fallback. The server sends its
  /// configured number with each SOS response; the build-time value covers offline use.
  static const String _buildRescueTeamSmsNumber = String.fromEnvironment(
    'RESCUE_TEAM_SMS_NUMBER',
  );
  String _rescueTeamSmsNumber = _buildRescueTeamSmsNumber;
  bool _serverSmsSent = false;

  // Android app: automatic SOS SMS to the configured numbers.
  static const Duration _duplicateWindow = Duration(seconds: 60);
  static const Duration _gpsWaitLimit = Duration(seconds: 20);
  static const Duration _freshFixAge = Duration(minutes: 2);
  static const String _stageLocating = 'Getting your GPS location...';
  static const String _stageSending = 'Sending SMS...';
  late final bool _autoSms;
  final _otherDetailsController = TextEditingController();
  bool _smsInFlight = false;
  String? _autoStage;
  String? _autoNotice;
  List<SosSmsRecipientResult> _smsResults = const [];
  _AutoSos? _activeSos;
  _GpsFix? _lastFix;
  Future<_GpsFix?>? _fixTask;
  StreamSubscription<Position>? _positionWatch;
  Completer<_GpsFix>? _nextWatchedFix;
  // Follow-up location SMS for an SOS sent before a location was found.
  String? _locationUpdateNote;
  bool _locationPermitted = false;
  Future<void> _serverReports = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _requestsRepo =
        widget.requestsRepository ?? RescueRequestRepository.instance;
    _profileRepo = widget.profileRepository ?? RescueProfileRepository.instance;
    _autoSms = widget.autoSms ?? (kIsWeb || Platform.isAndroid);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadEmergencyContacts();
      // Ask for location early so a GPS fix is ready when an emergency is tapped.
      if (_autoSms && mounted) {
        // Then the SMS permission, one prompt at a time, so the SOS SMS can
        // go out as soon as an emergency is tapped.
        final fix = _currentFix();
        // Then keep the location fresh while the screen is open.
        fix.whenComplete(_startWatchingPosition);
        if (widget.sendSms == null && !kIsWeb && Platform.isAndroid) {
          fix.whenComplete(SosAutoSmsService.warmUpPermission);
        }
      }
    });
  }

  Future<void> _loadEmergencyContacts() async {
    if (!mounted) return;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final session = container.read(authSessionServiceProvider).state;
      if (!session.isAuthenticated) return;
      final userId = session.userId;
      if (userId != null && userId.isNotEmpty) {
        final cached = await container
            .read(secureStorageServiceProvider)
            .readEmergencyContacts(userId: userId);
        if (!mounted) return;
        if (cached != null) {
          setState(() {
            _emergencyContacts = cached
                .map(EmergencyContactModel.fromJson)
                .where((contact) => contact.notifyOnSos)
                .toList();
          });
        }
      }
      final contacts = await container
          .read(emergencyContactApiRepositoryProvider)
          .list();
      if (!mounted) return;
      if (userId != null && userId.isNotEmpty) {
        await container
            .read(secureStorageServiceProvider)
            .saveEmergencyContacts(
              userId: userId,
              contacts: contacts.map((contact) => contact.toJson()).toList(),
            );
      }
      setState(() {
        _emergencyContacts = contacts
            .where((contact) => contact.notifyOnSos)
            .toList();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _emergencyContacts = const []);
    }
  }

  @override
  void dispose() {
    _manualLocationController.dispose();
    _smsRecipientController.dispose();
    _peopleAffectedController.dispose();
    _landmarkController.dispose();
    _additionalDetailsController.dispose();
    _otherDetailsController.dispose();
    _positionWatch?.cancel();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && context.canPop()) {
      context.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _captureGpsLocation() async {
    if (_isCapturingGps || _isSubmitting) return;

    setState(() {
      _isCapturingGps = true;
      _locationStatus = 'Checking location services...';
      _validationError = null;
    });

    try {
      final serviceEnabled =
          await (widget.isLocationServiceEnabled?.call() ??
              Geolocator.isLocationServiceEnabled());
      if (!mounted) return;
      if (!serviceEnabled) {
        setState(() {
          _locationStatus =
              'Location services disabled — enter location manually';
          _showManualLocationInput = true;
        });
        return;
      }

      var permission =
          await (widget.checkLocationPermission?.call() ??
              Geolocator.checkPermission());
      if (!mounted) return;

      if (permission == LocationPermission.denied) {
        permission =
            await (widget.requestLocationPermission?.call() ??
                Geolocator.requestPermission());
        if (!mounted) return;
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _locationStatus = 'GPS permission denied — enter location manually';
          _showManualLocationInput = true;
        });
        return;
      }

      setState(() {
        _locationStatus = 'Capturing GPS coordinates...';
      });

      final position =
          await (widget.getCurrentPosition?.call() ??
              Geolocator.getCurrentPosition());
      if (!mounted) return;

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationAccuracyMeters =
            position.accuracy.isFinite && position.accuracy >= 0
            ? position.accuracy
            : null;
        _locationCapturedAtUtc = position.timestamp;
        _locationStatus =
            'GPS captured (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})';
      });
    } catch (_) {
      if (!mounted) return;
      try {
        final lastKnown =
            await (widget.getLastKnownPosition?.call() ??
                Geolocator.getLastKnownPosition());
        if (!mounted) return;
        if (lastKnown != null &&
            DeviceLocationSnapshot.isValidCoordinate(
              latitude: lastKnown.latitude,
              longitude: lastKnown.longitude,
            )) {
          setState(() {
            _latitude = lastKnown.latitude;
            _longitude = lastKnown.longitude;
            _locationAccuracyMeters =
                lastKnown.accuracy.isFinite && lastKnown.accuracy >= 0
                ? lastKnown.accuracy
                : null;
            _locationCapturedAtUtc = lastKnown.timestamp;
            _locationStatus =
                'Last-known GPS location (not current) — captured ${lastKnown.timestamp.toLocal().toIso8601String()}';
          });
          return;
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _locationStatus = 'Unable to capture GPS — enter a manual location or submit without location';
        _showManualLocationInput = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isCapturingGps = false);
      }
    }
  }

  String _effectiveLocationText() {
    final manual = _manualLocationController.text.trim();
    final landmark = _landmarkController.text.trim();
    final base = manual.isNotEmpty
        ? manual
        : (_latitude != null && _longitude != null
              ? 'GPS: ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}'
              : '');
    if (landmark.isEmpty) return base;
    if (base.isEmpty) return landmark;
    return '$base (Near $landmark)';
  }

  String _generateSubmissionClientRequestId() {
    if (_submissionClientRequestId != null) {
      return _submissionClientRequestId!;
    }
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    _submissionClientRequestId =
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
    return _submissionClientRequestId!;
  }

  Future<void> _onSendSosTapped() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    if (_selectedCategory == null) {
      setState(() {
        _validationError = 'Please select an emergency category.';
      });
      return;
    }

    setState(() => _validationError = null);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Confirm Emergency SOS',
            style: TextStyle(
              color: _navy,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          content: Text(
            'Category: $_selectedCategory\n'
            'Location: ${_effectiveLocationText()}\n\n'
            'Proceed to submit this SOS request?',
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              key: const Key('aran_sos_confirm_cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('aran_sos_confirm_submit'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _sosRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirm & Send'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    // Guests share a limited number of SOS / help requests before registering.
    if (!await GuestUsageLimit.consumeOrPrompt(context) || !mounted) return;
    await _submitSosRequest();
  }

  Future<SosTransmissionResult> _submitSosToBackend(
    RescueRequestModel request,
  ) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final session = container.read(authSessionServiceProvider).state;
    String? guestToken;
    if (!session.isAuthenticated) {
      final guestSession = await container
          .read(guestSessionCoordinatorProvider)
          .ensureSession();
      guestToken = guestSession?.sessionToken;
      if (guestToken == null || guestToken.isEmpty) {
        throw StateError('Guest SOS session unavailable.');
      }
    }

    final response = await container
        .read(rescueSosApiRepositoryProvider)
        .submit(
          clientRequestId: _generateSubmissionClientRequestId(),
          emergencyCategory: request.emergencyCategory,
          locationDescription: request.location.trim().isEmpty
              ? null
              : request.location,
          nearbyLandmark: _landmarkController.text.trim().isEmpty
              ? null
              : _landmarkController.text.trim(),
          reporterPhone: request.contactNumber.trim().isEmpty
              ? null
              : request.contactNumber,
          latitude: request.latitude,
          longitude: request.longitude,
          locationAccuracyMeters: request.locationAccuracyMeters,
          locationCapturedAtUtc: request.locationCapturedAt,
          affectedPeopleCount: request.affectedPersonCount,
          urgency: request.urgency,
          description: request.description.trim().isEmpty
              ? null
              : request.description,
          selectedEmergencyContactIds: _selectedEmergencyContactIds.toList(
            growable: false,
          ),
          guestToken: guestToken,
        );

    final serverId = response['id']?.toString();
    if (serverId == null || serverId.isEmpty) {
      throw StateError(
        'SOS response did not contain an authoritative request ID.',
      );
    }
    final acknowledged =
        response['serverReceiptStatus']?.toString() == 'Received';
    if (!acknowledged) {
      return const SosTransmissionResult(
        outcome: SosTransmissionOutcome.failed,
        message: 'The server did not acknowledge SOS receipt.',
      );
    }

    final serverReceivedAt = DateTime.tryParse(
      response['serverReceivedAtUtc']?.toString() ?? '',
    );
    final receiverNumber = response['demonstrationReceiverNumber']?.toString();
    if (receiverNumber != null && receiverNumber.isNotEmpty) {
      _rescueTeamSmsNumber = receiverNumber;
    }
    final rescueSmsSent =
        response['demonstrationSmsStatus']?.toString() == 'SentByServer';
    final familySmsSent =
        response['personalSmsStatus']?.toString() == 'SentByServer';
    _serverSmsSent = rescueSmsSent || familySmsSent;
    final smsNote = _serverSmsSent
        ? ' SMS sent to ${[if (rescueSmsSent) 'rescue team', if (familySmsSent) 'family contact'].join(' and ')}.'
        : '';
    return SosTransmissionResult(
      outcome: SosTransmissionOutcome.received,
      serverRequestId: serverId,
      acknowledgedAt: serverReceivedAt,
      qrPayload: response['compactSmsPayload']?.toString(),
      message: 'SOS received by ARAN.$smsNote Emergency responder dispatch has not been confirmed.',
    );
  }

  Future<void> _submitSosRequest() async {
    if (_isSubmitting) return;

    final now = DateTime.now();
    final profile = _profileRepo.currentProfile;
    final parsedPeople = int.tryParse(_peopleAffectedController.text.trim());

    final initialRequest =
        _pendingSosRequest ??
        RescueRequestModel(
          localReferenceId: RescueRequestRepository.generateLocalReferenceId(
            now,
          ),
          emergencyCategory: _selectedCategory!,
          location: _effectiveLocationText(),
          latitude: _latitude,
          longitude: _longitude,
          locationAccuracyMeters: _locationAccuracyMeters,
          locationCapturedAt: _locationCapturedAtUtc,
          affectedPersonCount: parsedPeople,
          urgency: _selectedUrgency,
          description: _additionalDetailsController.text.trim(),
          contactNumber: profile.contactNumber,
          createdAt: now,
          transmissionStatus: 'Not sent',
        );
    _pendingSosRequest = initialRequest;

    _requestsRepo.addRequest(initialRequest);

    setState(() {
      _isSubmitting = true;
      _latestSavedRequest = initialRequest;
      _transmissionOutcome = SosTransmissionOutcome.sending;
      _transmissionMessage = null;
      _serverSmsSent = false;
    });

    try {
      if (widget.onSubmitSos == null) {
        final result = await _submitSosToBackend(initialRequest);
        if (!mounted) return;
        if (result.outcome == SosTransmissionOutcome.received &&
            result.serverRequestId != null) {
          final updated = initialRequest.copyWith(
            serverRequestId: result.serverRequestId,
            transmissionStatus: 'Received',
            acknowledgedAt: result.acknowledgedAt ?? DateTime.now(),
            qrPayload: result.qrPayload,
          );
          _requestsRepo.updateRequest(updated);
          setState(() {
            _latestSavedRequest = updated;
            _transmissionOutcome = SosTransmissionOutcome.received;
            _transmissionMessage = result.message ?? 'SOS received by ARAN. Emergency responder dispatch has not been confirmed.';
            _submissionClientRequestId = null;
            _pendingSosRequest = null;
            // Server SMS not sent (gateway missing or failed): use the phone's SMS app on mobile.
            _showSmsFallback = !_serverSmsSent && !kIsWeb;
          });
          // The Android automatic SOS has already sent its own SMS.
          if (!_autoSms &&
              _showSmsFallback &&
              _smsRecipientPhone().isNotEmpty) {
            await _openSmsComposer();
          }
        } else {
          setState(() {
            _transmissionOutcome = result.outcome;
            _transmissionMessage =
                result.message ?? 'Request remains saved locally as Not sent.';
            _showSmsFallback = true;
          });
        }
      } else {
        final result = await widget.onSubmitSos!(initialRequest);
        if (!mounted) return;

        if (result.outcome == SosTransmissionOutcome.received &&
            result.serverRequestId != null) {
          final updated = initialRequest.copyWith(
            serverRequestId: result.serverRequestId,
            transmissionStatus: 'Received',
            acknowledgedAt: result.acknowledgedAt ?? DateTime.now(),
            qrPayload: result.qrPayload,
          );
          _requestsRepo.updateRequest(updated);
          setState(() {
            _latestSavedRequest = updated;
            _transmissionOutcome = SosTransmissionOutcome.received;
            _transmissionMessage =
                result.message ??
                'Server acknowledged receipt (${updated.serverRequestId}). Receipt does not confirm rescue dispatch.';
            _submissionClientRequestId = null;
            _pendingSosRequest = null;
          });
        } else if (result.outcome == SosTransmissionOutcome.failed) {
          setState(() {
            _transmissionOutcome = SosTransmissionOutcome.failed;
            _transmissionMessage = result.message ?? 'Transmission failed. Request remains saved locally as Not sent.';
            _showSmsFallback = true;
          });
        } else {
          setState(() {
            _transmissionOutcome = result.outcome;
            _transmissionMessage = result.message ?? 'Saved locally (Not sent). Server acknowledgment has not been received.';
            _showSmsFallback = true;
          });
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _transmissionOutcome = SosTransmissionOutcome.failed;
        _transmissionMessage =
            'Transmission failed. Request remains saved locally as Not sent.';
        _showSmsFallback = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  DateTime _now() => widget.now?.call() ?? DateTime.now();

  /// Follows the phone's position while the automatic SOS screen is open, so
  /// a tap sends a current location without waiting for GPS.
  void _startWatchingPosition() {
    if (!mounted || _positionWatch != null || !_locationPermitted) return;
    final Stream<Position> stream;
    if (widget.watchPosition != null) {
      stream = widget.watchPosition!();
    } else if (widget.getCurrentPosition == null) {
      stream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } else {
      return; // Tests inject one-off readings only.
    }
    _positionWatch = stream.listen(
      (position) {
        final fix = _GpsFix.fromPosition(
          position,
          isLastKnown: false,
          obtainedAt: _now(),
        );
        if (fix == null) return;
        _lastFix = fix;
        final waiter = _nextWatchedFix;
        _nextWatchedFix = null;
        if (waiter != null && !waiter.isCompleted) waiter.complete(fix);
      },
      onError: (Object _) {
        // Location switched off or permission withdrawn: one-off reads remain.
        _positionWatch?.cancel();
        _positionWatch = null;
      },
      cancelOnError: true,
    );
  }

  /// The next position from the live watch (never completes without one).
  Future<_GpsFix> _watchedFix() =>
      (_nextWatchedFix ??= Completer<_GpsFix>()).future;

  /// Best-effort GPS fix for the automatic SOS. Never throws; null when no
  /// location could be read.
  Future<_GpsFix?> _readGpsFix() async {
    var permitted = false;
    try {
      final serviceEnabled =
          await (widget.isLocationServiceEnabled?.call() ??
              Geolocator.isLocationServiceEnabled());
      var permission =
          await (widget.checkLocationPermission?.call() ??
              Geolocator.checkPermission());
      if (permission == LocationPermission.denied) {
        permission =
            await (widget.requestLocationPermission?.call() ??
                Geolocator.requestPermission());
      }
      permitted =
          permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
      _locationPermitted = permitted;
      if (permitted && _autoSms) _startWatchingPosition();
      if (permitted && serviceEnabled) {
        Future<_GpsFix?> reading =
            (widget.getCurrentPosition?.call() ??
                    Geolocator.getCurrentPosition(
                      locationSettings: const LocationSettings(
                        accuracy: LocationAccuracy.high,
                      ),
                    ))
                .then(
                  (position) => _GpsFix.fromPosition(
                    position,
                    isLastKnown: false,
                    obtainedAt: _now(),
                  ),
                );
        if (_positionWatch != null) {
          // Whichever comes first: this reading or the live watch.
          reading = Future.any<_GpsFix?>([
            reading.then<_GpsFix?>(
              (fix) => fix ?? _watchedFix(),
              onError: (Object _) => _watchedFix(),
            ),
            _watchedFix(),
          ]);
        }
        final fix = await reading.timeout(_gpsWaitLimit);
        if (fix != null) return fix;
      }
    } catch (_) {}
    if (!permitted) return null;
    // GPS satellites can take long indoors; Wi-Fi/mobile network location is
    // quick (less precise, and the SMS states its accuracy).
    if (widget.getCurrentPosition == null) {
      try {
        final coarse = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
          ),
        ).timeout(const Duration(seconds: 10));
        final fix = _GpsFix.fromPosition(
          coarse,
          isLastKnown: false,
          obtainedAt: _now(),
        );
        if (fix != null) return fix;
      } catch (_) {}
    }
    try {
      final lastKnown =
          await (widget.getLastKnownPosition?.call() ??
                  Geolocator.getLastKnownPosition())
              .timeout(const Duration(seconds: 5));
      if (lastKnown != null) {
        return _GpsFix.fromPosition(
          lastKnown,
          isLastKnown: true,
          obtainedAt: _now(),
        );
      }
    } catch (_) {}
    return null;
  }

  /// A fix from the last two minutes, otherwise a new reading. If the new
  /// reading fails, an older fix is used and labelled as last known.
  Future<_GpsFix?> _currentFix() async {
    final previous = _lastFix;
    if (previous != null &&
        !previous.isLastKnown &&
        _now().difference(previous.obtainedAt) < _freshFixAge) {
      return previous;
    }
    final fresh = await (_fixTask ??= _readGpsFix().whenComplete(
      () => _fixTask = null,
    ));
    if (fresh != null) {
      _lastFix = fresh;
      return fresh;
    }
    return previous?.asLastKnown();
  }

  void _onAutoCategoryTapped(String category) {
    if (category == 'Other') {
      setState(() {
        _selectedCategory = 'Other';
        _autoNotice = null;
      });
      return;
    }
    _sendAutoSos(category);
  }

  /// Android app: captures GPS and sends the SOS SMS to every configured number,
  /// while the existing server SOS report runs alongside.
  Future<void> _sendAutoSos(String category, {String details = ''}) async {
    if (_smsInFlight) return;
    FocusScope.of(context).unfocus();

    final active = _activeSos;
    if (active != null &&
        _now().difference(active.startedAt) < _duplicateWindow) {
      await _retryActiveSos(active);
      return;
    }

    final recipients = widget.smsRecipients ?? SosAutoSmsConfig.recipients;
    setState(() {
      _smsInFlight = true;
      _activeSos = null;
      _selectedCategory = category;
      _autoStage = _stageLocating;
      _locationUpdateNote = null;
      _autoNotice = recipients.isEmpty
          ? 'No SOS SMS numbers are configured in this app.'
          : null;
      _smsResults = [
        for (final recipient in recipients)
          SosSmsRecipientResult.sending(recipient),
      ];
    });

    final fix = await _currentFix();
    if (!mounted) return;
    final sentAt = _now();
    final profile = _profileRepo.currentProfile;
    final smsDetails = SosSmsDetails(
      emergencyType: category,
      details: details,
      reporterName: profile.name,
      reporterPhone: profile.contactNumber,
      latitude: fix?.latitude,
      longitude: fix?.longitude,
      accuracyMeters: fix?.accuracyMeters,
      locationTime: fix?.capturedAt,
      isLastKnownLocation: fix?.isLastKnown ?? false,
      sentAt: sentAt,
      // No location yet: the SOS goes now and the location follows by SMS.
      locationPending: fix == null && _locationPermitted,
    );
    final sos = _AutoSos(
      category: category,
      startedAt: sentAt,
      fix: fix,
      smsId: newSosSmsId(),
      smsDetails: smsDetails,
      message: smsDetails.toMessage(),
    );
    setState(() {
      _activeSos = sos;
      _autoStage = _stageSending;
      // The server report reads the same location and details.
      _latitude = fix?.latitude;
      _longitude = fix?.longitude;
      _locationAccuracyMeters = fix?.accuracyMeters;
      _locationCapturedAtUtc = fix?.capturedAt;
      _additionalDetailsController.text = details;
    });

    _queueServerReport(sos, newRequest: true);
    final results = await _deliverSms(recipients, sos);
    if (!mounted) return;
    setState(() {
      _smsResults = results;
      _smsInFlight = false;
      _autoStage = null;
    });
    if (smsDetails.locationPending) {
      unawaited(_followUpLocation(sos, recipients));
    }
  }

  /// An SOS that went out before any location was found: keep looking and,
  /// as soon as the location is known, text it to the same numbers.
  Future<void> _followUpLocation(_AutoSos sos, List<String> recipients) async {
    final deadline = _now().add(widget.locationFollowUpLimit);
    setState(() {
      _locationUpdateNote =
          'Still looking for your location. It will be sent by SMS as soon as it is found.';
    });
    _GpsFix? fix;
    while (mounted && identical(_activeSos, sos)) {
      fix = await _currentFix();
      if (fix != null || !_now().isBefore(deadline)) break;
      await Future<void>.delayed(const Duration(seconds: 5));
    }
    if (!mounted || !identical(_activeSos, sos)) return;
    if (fix == null) {
      setState(() {
        _locationUpdateNote =
            'Your location could not be found. Turn on Location (GPS), move '
            'near a window or outside, and send the SOS again.';
      });
      return;
    }
    final found = fix;
    final sentAt = _now();
    final update = _AutoSos(
      category: sos.category,
      startedAt: sentAt,
      fix: found,
      smsId: newSosSmsId(),
      smsDetails: SosSmsDetails(
        emergencyType: sos.category,
        details: sos.smsDetails.details,
        reporterName: sos.smsDetails.reporterName,
        reporterPhone: sos.smsDetails.reporterPhone,
        latitude: found.latitude,
        longitude: found.longitude,
        accuracyMeters: found.accuracyMeters,
        locationTime: found.capturedAt,
        isLastKnownLocation: found.isLastKnown,
        sentAt: sentAt,
      ),
      message: SosAutoSmsMessage.buildLocationUpdate(
        emergencyType: sos.category,
        latitude: found.latitude,
        longitude: found.longitude,
        accuracyMeters: found.accuracyMeters,
        isLastKnownLocation: found.isLastKnown,
        sentAt: sentAt,
      ),
    );
    setState(() {
      sos.locationUpdate = found;
      _locationUpdateNote = 'Location found. Sending it by SMS...';
    });
    final results = await _deliverSms(recipients, update);
    if (!mounted || !identical(_activeSos, sos)) return;
    final sent = results.where((result) => result.isSent).length;
    setState(() {
      _locationUpdateNote = sent == 0
          ? 'Location found, but the location SMS could not be sent.'
          : 'Location SMS sent at ${_clockTime(sentAt)} to $sent of '
                '${results.length} number(s).';
    });
  }

  /// A tap within [_duplicateWindow] of an SOS never sends it twice to a
  /// number that already sent: it only retries the numbers that failed.
  Future<void> _retryActiveSos(_AutoSos sos) async {
    final failed = [
      for (final result in _smsResults)
        // Only numbers that clearly failed: a timed-out one may already have it.
        if (result.state == SosSmsRecipientState.failed) result.recipient,
    ];
    final retryServer =
        sos.serverReportStarted &&
        _transmissionOutcome != SosTransmissionOutcome.received &&
        !_isSubmitting;
    if (failed.isEmpty) {
      setState(() {
        _autoNotice =
            'This ${sos.category} SOS was already sent to every number at '
            '${_clockTime(sos.startedAt)}. To prevent duplicate messages, '
            'another SOS can be sent after ${_clockTime(sos.startedAt.add(_duplicateWindow))}.';
      });
      if (retryServer) _queueServerReport(sos, newRequest: false);
      return;
    }

    setState(() {
      _smsInFlight = true;
      _autoStage = _stageSending;
      _autoNotice =
          'Retrying the ${sos.category} SOS for the number(s) that did not send. '
          'Numbers that already sent are not sent again.';
      _smsResults = [
        for (final result in _smsResults)
          result.isSent
              ? result
              : SosSmsRecipientResult.sending(result.recipient),
      ];
    });
    if (retryServer) _queueServerReport(sos, newRequest: false);
    final retried = {
      for (final result in await _deliverSms(failed, sos))
        result.recipient: result,
    };
    if (!mounted) return;
    setState(() {
      _smsResults = [
        for (final result in _smsResults) retried[result.recipient] ?? result,
      ];
      _smsInFlight = false;
      _autoStage = null;
      _autoNotice = null;
    });
  }

  /// Runs the existing server SOS report after any earlier one has finished.
  void _queueServerReport(_AutoSos sos, {required bool newRequest}) {
    _serverReports = _serverReports.then((_) async {
      if (!mounted) return;
      if (newRequest) {
        _pendingSosRequest = null;
        _submissionClientRequestId = null;
        // Guests share a limited number of SOS requests (existing rule). The
        // emergency SMS above is sent either way.
        if (!await GuestUsageLimit.consumeOrPrompt(context) || !mounted) {
          return;
        }
        sos.serverReportStarted = true;
      }
      await _submitSosRequest();
    });
  }

  /// SIM first; numbers the SIM clearly could not text go to the server SMS
  /// gateway (shared with the Volunteer SOS, see [SosSmsDispatcher]).
  Future<List<SosSmsRecipientResult>> _deliverSms(
    List<String> recipients,
    _AutoSos sos,
  ) {
    final gateway =
        widget.smsGateway ??
        (widget.sendSms == null ? sosSmsGatewayFromContext(context) : null);
    return SosSmsDispatcher.deliver(
      recipients: recipients,
      clientSmsId: sos.smsId,
      details: sos.smsDetails,
      message: sos.message,
      sim: widget.sendSms,
      gateway: gateway,
    );
  }

  String _clockTime(DateTime time) =>
      DateFormat('HH:mm:ss').format(time.toLocal());

  @override
  Widget build(BuildContext context) {
    final loc = RescueLinkLocalizations.fromLanguage(
      _profileRepo.currentProfile.preferredLanguage,
    );

    return Scaffold(
      backgroundColor: _bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              key: const Key('aran_sos_scroll'),
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1–2. Back button (left) and RescueLink LK branding
                  // (centred) share one row.
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: _lightBlueBorder),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0C173B60),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            key: const Key('aran_sos_back_button'),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: _navy,
                            ),
                            tooltip: 'Back',
                            padding: EdgeInsets.zero,
                            onPressed: _handleBack,
                          ),
                        ),
                      ),

                      Padding(
                        // Clear of the back button on narrow phones.
                        padding: const EdgeInsets.symmetric(horizontal: 48),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              AppAssets.rescuelinkHomeLogo,
                              width: 38,
                              height: 38,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.health_and_safety_rounded,
                                color: Color(0xFF0F766E),
                                size: 34,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Flexible(
                              child: Text.rich(
                                TextSpan(
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'RescueLink ',
                                      style: TextStyle(color: _navy),
                                    ),
                                    TextSpan(
                                      text: 'LK',
                                      style: TextStyle(
                                        color: Color(0xFF0F766E),
                                      ),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // 3. Large animated SOS badge
                  Center(
                    child: _PulsingSosBadge(
                      color: _sosRed,
                      animate: widget.animateSosBadge,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 4. Heading: "Emergency SOS"
                  const Text(
                    'Emergency SOS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),

                  const SizedBox(height: 4),

                  // 5. Subtitle
                  const Text(
                    'What kind of emergency are you facing?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 6. 2-column Emergency Category grid
                  _buildCategoryGrid(loc),

                  // Android app: only the emergency types; a tap sends the SOS SMS.
                  if (_autoSms) ..._buildAutoSosSections(loc),

                  if (!_autoSms) ...[
                    const SizedBox(height: 14),

                    // 7. Compact Location Card
                    _buildLocationCard(),

                    const SizedBox(height: 12),

                    // 8. Collapsible Emergency Details section
                    _buildCollapsibleDetails(),

                    const SizedBox(height: 12),

                    // Emergency contacts are optional and account-scoped.
                    _buildEmergencyContactsCard(),

                    if (_validationError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _validationError!,
                        key: const Key('aran_sos_validation_error'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _sosRed,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],

                    if (_latestSavedRequest != null) ...[
                      const SizedBox(height: 12),
                      _buildStatusBanner(loc),
                      if (_showSmsFallback) ...[
                        const SizedBox(height: 12),
                        _buildSmsFallbackCard(),
                      ],
                    ],

                    const SizedBox(height: 16),

                    // 9. Full-width red Send SOS button
                    _buildSendSosButton(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryGrid(RescueLinkLocalizations loc) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.35,
      ),
      itemBuilder: (context, index) {
        final item = _categories[index];
        final isSelected = _selectedCategory == item.id;
        final label = loc.emergencyCategory(item.id);

        return Semantics(
          button: true,
          selected: isSelected,
          label: label,
          child: Material(
            color: isSelected ? const Color(0xFFEAF3FC) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: Key('aran_sos_category_${item.id}'),
              borderRadius: BorderRadius.circular(14),
              onTap: (_autoSms ? _smsInFlight : _isSubmitting)
                  ? null
                  : () {
                      if (_autoSms) {
                        _onAutoCategoryTapped(item.id);
                        return;
                      }
                      setState(() {
                        _selectedCategory = item.id;
                        _validationError = null;
                      });
                    },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? _secondaryBlue : _lightBlueBorder,
                    width: isSelected ? 2.0 : 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      item.icon,
                      size: 22,
                      color: isSelected ? _secondaryBlue : _navy,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _navy,
                          fontSize: 13.5,
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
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
    );
  }

  Widget _buildLocationCard() {
    return Container(
      key: const Key('aran_sos_location_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lightBlueBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A173B60),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: _secondaryBlue,
                size: 20,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Your Location',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                key: const Key('aran_sos_manual_location_toggle'),
                onPressed: () {
                  setState(() {
                    _showManualLocationInput = !_showManualLocationInput;
                  });
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                ),
                child: Text(
                  _showManualLocationInput ? 'Hide Manual' : 'Enter Manually',
                  style: const TextStyle(
                    color: _secondaryBlue,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _locationStatus,
            key: const Key('aran_sos_location_status'),
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('aran_sos_gps_button'),
              onPressed: _isCapturingGps ? null : _captureGpsLocation,
              icon: _isCapturingGps
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.my_location_rounded,
                      size: 18,
                      color: _secondaryBlue,
                    ),
              label: const Text(
                'Use Current GPS Location',
                style: TextStyle(
                  color: _secondaryBlue,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _lightBlueBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                minimumSize: const Size(0, 42),
              ),
            ),
          ),
          if (_showManualLocationInput) ...[
            const SizedBox(height: 10),
            TextField(
              key: const Key('aran_sos_location_field'),
              controller: _manualLocationController,
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'Enter village, street, or address',
                filled: true,
                fillColor: _bgColor,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _lightBlueBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _lightBlueBorder),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCollapsibleDetails() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lightBlueBorder),
      ),
      child: Column(
        children: [
          InkWell(
            key: const Key('aran_sos_details_toggle'),
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              setState(() => _isDetailsExpanded = !_isDetailsExpanded);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Emergency Details (Optional)',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    _isDetailsExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _secondaryBlue,
                  ),
                ],
              ),
            ),
          ),
          if (_isDetailsExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('aran_sos_people_affected_field'),
                    controller: _peopleAffectedController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'People Affected',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: const Key('aran_sos_urgency_selector'),
                    initialValue: _selectedUrgency,
                    decoration: const InputDecoration(
                      labelText: 'Urgency Level',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: _urgencyLevels
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (val) => setState(() => _selectedUrgency = val),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('aran_sos_landmark_field'),
                    controller: _landmarkController,
                    decoration: const InputDecoration(
                      labelText: 'Nearby Landmark',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('aran_sos_additional_details_field'),
                    controller: _additionalDetailsController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Additional Details',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmergencyContactsCard() {
    if (_emergencyContacts.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      key: const Key('aran_sos_emergency_contacts_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lightBlueBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Emergency Contacts (Optional)',
            style: TextStyle(
              color: _navy,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select saved trusted contacts for this SOS.',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
          ),
          ..._emergencyContacts.map(
            (contact) => CheckboxListTile(
              key: Key('aran_sos_contact_${contact.id}'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: _selectedEmergencyContactIds.contains(contact.id),
              activeColor: _secondaryBlue,
              title: Text(
                contact.name,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                contact.phoneNumber,
                style: const TextStyle(fontSize: 12),
              ),
              onChanged: _isSubmitting
                  ? null
                  : (selected) {
                      setState(() {
                        if (selected == true) {
                          _selectedEmergencyContactIds
                            ..clear()
                            ..add(contact.id);
                        } else {
                          _selectedEmergencyContactIds.remove(contact.id);
                        }
                      });
                    },
            ),
          ),
        ],
      ),
    );
  }

  /// Rescue team number plus the selected family contacts (or the typed number), comma-separated.
  String _smsRecipientPhone() {
    final recipients = <String>[];
    if (_rescueTeamSmsNumber.trim().isNotEmpty) {
      recipients.add(_rescueTeamSmsNumber.trim());
    }
    if (_selectedEmergencyContactIds.isNotEmpty) {
      for (final contact in _emergencyContacts) {
        if (_selectedEmergencyContactIds.contains(contact.id)) {
          recipients.add(contact.phoneNumber);
        }
      }
    } else if (_smsRecipientController.text.trim().isNotEmpty) {
      recipients.add(_smsRecipientController.text.trim());
    }
    return recipients.toSet().join(',');
  }

  String _buildEmergencySmsMessage() {
    final request = _latestSavedRequest;
    if (request == null) return '';
    final lines = <String>[
      'ARAN SOS - Emergency assistance requested.',
      'Emergency: ${request.emergencyCategory}',
    ];

    if (request.latitude != null && request.longitude != null) {
      lines
        ..add('Latitude: ${request.latitude}')
        ..add('Longitude: ${request.longitude}');
      try {
        final plusCode = OpenLocationCode.encode(
          latitude: request.latitude!,
          longitude: request.longitude!,
        );
        lines.add('Plus Code: $plusCode');
      } on OpenLocationCodeException {
        // No Plus Code is generated for invalid coordinates.
      }
      if (request.locationAccuracyMeters != null) {
        lines.add(
          'Location accuracy: ${request.locationAccuracyMeters!.toStringAsFixed(1)} m',
        );
      }
      if (request.locationCapturedAt != null) {
        lines.add(
          'Location time: ${request.locationCapturedAt!.toUtc().toIso8601String()}',
        );
      }
    } else if (request.location.trim().isNotEmpty) {
      lines.add('Location: ${request.location.trim()}');
    }

    lines.add(
      'Report reference: ${request.serverRequestId != null ? 'server ${request.serverRequestId}' : 'local ${request.localReferenceId}'}',
    );
    if (request.description.trim().isNotEmpty) {
      lines.add('Details: ${request.description.trim()}');
    }
    lines.add(
      request.serverRequestId != null
          ? 'ARAN server acknowledgement: Received.'
          : 'ARAN server acknowledgement: Not confirmed.',
    );
    return lines.join('\n');
  }

  Future<void> _openSmsComposer() async {
    final recipient = _smsRecipientPhone();
    if (recipient.isEmpty) {
      setState(() {
        _transmissionMessage =
            'Enter or select one SMS recipient before opening the composer.';
      });
      return;
    }
    // Android: send automatically from the SIM. Otherwise (or if denied) open the SMS app.
    final sentDirect = await const EmergencySmsFallbackService().sendDirect(
      recipient: recipient,
      message: _buildEmergencySmsMessage(),
    );
    if (!mounted) return;
    if (sentDirect) {
      setState(() {
        _showSmsFallback = false;
        _transmissionMessage =
            'SOS SMS sent from your SIM to: ${recipient.replaceAll(',', ', ')}';
      });
      return;
    }
    final status = await const EmergencySmsFallbackService().openComposer(
      recipient: recipient,
      message: _buildEmergencySmsMessage(),
    );
    if (!mounted) return;
    setState(() {
      switch (status) {
        case EmergencySmsComposerStatus.opened:
          _transmissionMessage = 'SMS composer opened. Sending and delivery are not confirmed. ARAN SOS remains Not sent.';
        case EmergencySmsComposerStatus.failedToOpen:
          _transmissionMessage =
              'SMS composer could not be opened. ARAN SOS remains Not sent.';
        case EmergencySmsComposerStatus.unsupported:
          _transmissionMessage = 'Carrier SMS composer is unavailable on this platform. ARAN SOS remains Not sent.';
      }
    });
  }

  Widget _buildSmsFallbackCard() {
    return Container(
      key: const Key('aran_sos_sms_fallback_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3B4B4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'SMS fallback',
            style: TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Opening the carrier SMS composer does not send or deliver the SOS or confirm ARAN server receipt.',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
          if (_selectedEmergencyContactIds.isEmpty) ...[
            const SizedBox(height: 10),
            TextField(
              key: const Key('aran_sos_sms_recipient_field'),
              controller: _smsRecipientController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'SMS recipient',
                hintText: '0712345678',
                isDense: true,
              ),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('aran_sos_sms_composer_button'),
            onPressed: _openSmsComposer,
            icon: const Icon(Icons.sms_outlined, color: _sosRed),
            label: const Text(
              'Open SMS Composer',
              style: TextStyle(color: _sosRed, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(RescueLinkLocalizations loc) {
    final outcome = _transmissionOutcome ?? SosTransmissionOutcome.notSent;
    final statusLabel = switch (outcome) {
      SosTransmissionOutcome.notSent => loc.statusNotSent,
      SosTransmissionOutcome.sending => loc.statusSending,
      SosTransmissionOutcome.received => loc.statusReceived,
      SosTransmissionOutcome.failed => loc.statusNotSent,
    };

    final isReceived = outcome == SosTransmissionOutcome.received;
    final bg = isReceived ? const Color(0xFFE6F7EE) : const Color(0xFFFFF8EB);
    final border = isReceived
        ? const Color(0xFFBDE8D1)
        : const Color(0xFFE7C78C);
    final textColor = isReceived
        ? const Color(0xFF0F766E)
        : const Color(0xFF7A5100);

    return Container(
      key: const Key('aran_sos_status_banner'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status: $statusLabel (${_latestSavedRequest!.displayRequestId})',
            style: TextStyle(
              color: textColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_transmissionMessage != null) ...[
            const SizedBox(height: 4),
            Text(
              _transmissionMessage!,
              style: TextStyle(color: textColor, fontSize: 12.5, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSendSosButton() {
    return Semantics(
      button: true,
      label: 'Send SOS',
      enabled: !_isSubmitting,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          gradient: LinearGradient(
            colors: _isSubmitting
                ? const [Color(0xFFDC7A84), Color(0xFFC45C66)]
                : const [_sosBrightRed, _sosRed],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33C60019),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('aran_sos_send_button'),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            onTap: _isSubmitting ? null : _onSendSosTapped,
            child: Center(
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Send SOS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildAutoSosSections(RescueLinkLocalizations loc) {
    return [
      if (_selectedCategory == 'Other') ...[
        const SizedBox(height: 12),
        _buildOtherDetailsCard(),
      ],
      if (_smsInFlight || _smsResults.isNotEmpty) ...[
        const SizedBox(height: 12),
        _buildSmsResultsCard(),
      ],
      if (_autoNotice != null) ...[
        const SizedBox(height: 10),
        Text(
          _autoNotice!,
          key: const Key('aran_sos_auto_notice'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _navy,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
      ],
      if (_latestSavedRequest != null) ...[
        const SizedBox(height: 12),
        const Text(
          'ARAN server report',
          style: TextStyle(
            color: _navy,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        _buildStatusBanner(loc),
      ],
    ];
  }

  Widget _buildOtherDetailsCard() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _lightBlueBorder),
    );
    return Container(
      key: const Key('aran_sos_other_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lightBlueBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('aran_sos_other_details_field'),
            controller: _otherDetailsController,
            enabled: !_smsInFlight,
            minLines: 2,
            maxLines: 3,
            maxLength: SosAutoSmsMessage.maxDetailsLength,
            decoration: InputDecoration(
              hintText: 'Describe the emergency',
              filled: true,
              fillColor: _bgColor,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: border,
              enabledBorder: border,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              key: const Key('aran_sos_other_send_button'),
              onPressed: _smsInFlight
                  ? null
                  : () => _sendAutoSos(
                      'Other',
                      details: _otherDetailsController.text.trim(),
                    ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _sosRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text(
                'Send',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmsResultsCard() {
    final sos = _activeSos;
    return Container(
      key: const Key('aran_sos_sms_results_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lightBlueBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sms_rounded, color: _sosRed, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  sos == null
                      ? 'Emergency SMS'
                      : 'Emergency SMS: ${sos.category}',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (_autoStage != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _autoStage!,
                    key: const Key('aran_sos_auto_stage'),
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
          for (final result in _smsResults) _buildRecipientResult(result),
          if (sos != null &&
              !_smsInFlight &&
              SosSmsPermissionActions.isNeeded(_smsResults))
            SosSmsPermissionActions(
              results: _smsResults,
              message: sos.message,
              onResend: () => _retryActiveSos(sos),
            ),
          if (sos != null) ...[
            const SizedBox(height: 10),
            Text(
              _autoLocationLine(sos),
              key: const Key('aran_sos_auto_location'),
              style: const TextStyle(
                color: _navy,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
            if (_locationUpdateNote != null) ...[
              const SizedBox(height: 6),
              Text(
                _locationUpdateNote!,
                key: const Key('aran_sos_location_update'),
                style: const TextStyle(
                  color: _navy,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ],
          const SizedBox(height: 8),
          const Text(
            '"Sent" means your phone handed the SMS to the mobile network; '
            '"Submitted" means the ARAN SMS gateway accepted it. '
            'It does not confirm delivery or rescue.',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipientResult(SosSmsRecipientResult result) {
    final (IconData icon, Color color, String status) = switch (result.state) {
      SosSmsRecipientState.sending => (
        Icons.schedule_rounded,
        _secondaryBlue,
        'Sending...',
      ),
      SosSmsRecipientState.sent => (
        Icons.check_circle_rounded,
        const Color(0xFF0F766E),
        'Sent to the mobile network',
      ),
      SosSmsRecipientState.gatewayAccepted => (
        Icons.cloud_done_rounded,
        const Color(0xFF0F766E),
        'Submitted to the ARAN SMS gateway (phone SMS was not possible). Delivery not confirmed.',
      ),
      SosSmsRecipientState.failed => (
        Icons.error_rounded,
        _sosRed,
        'Not sent: ${result.reason ?? 'unknown error'}',
      ),
      SosSmsRecipientState.notConfirmed => (
        Icons.help_rounded,
        const Color(0xFF7A5100),
        'Not confirmed: ${result.reason ?? 'no result from the phone'}',
      ),
    };
    return Padding(
      key: Key('aran_sos_sms_result_${result.recipient}'),
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.recipient,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  key: Key('aran_sos_sms_status_${result.recipient}'),
                  style: TextStyle(color: color, fontSize: 12.5, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _autoLocationLine(_AutoSos sos) {
    final fix = sos.fix ?? sos.locationUpdate;
    if (fix == null) {
      return sos.smsDetails.locationPending
          ? 'Location: not found yet. The SMS says a location SMS will follow.'
          : 'Location: unavailable. The SMS says the GPS location could not be captured.';
    }
    final coordinates =
        '${fix.latitude.toStringAsFixed(5)}, ${fix.longitude.toStringAsFixed(5)}';
    final accuracy = fix.accuracyMeters == null
        ? ''
        : ' (about ${fix.accuracyMeters!.round()} m)';
    return fix.isLastKnown
        ? 'Location: last known GPS position $coordinates$accuracy. It may not be current.'
        : 'Location: GPS $coordinates$accuracy';
  }
}

/// Large SOS badge with expanding ripples and a gentle heartbeat pulse.
class _PulsingSosBadge extends StatefulWidget {
  const _PulsingSosBadge({required this.color, this.animate});

  final Color color;
  final bool? animate;

  static const double size = 150;
  static const double core = 96;

  @override
  State<_PulsingSosBadge> createState() => _PulsingSosBadgeState();
}

class _PulsingSosBadgeState extends State<_PulsingSosBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  bool get _underTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _PulsingSosBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final on = !reduceMotion && (widget.animate ?? !_underTest);
    if (on && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!on && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _ripple(double t) {
    final eased = Curves.easeOut.transform(t);
    final diameter =
        _PulsingSosBadge.core +
        (_PulsingSosBadge.size - _PulsingSosBadge.core) * eased;
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.color.withValues(alpha: 0.16 * (1 - t)),
        border: Border.all(
          color: widget.color.withValues(alpha: 0.45 * (1 - t)),
          width: 2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        key: const Key('aran_sos_badge'),
        width: _PulsingSosBadge.size,
        height: _PulsingSosBadge.size,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            final t = _pulse.value;
            final moving = _pulse.isAnimating;
            // Heartbeat: a quick swell early in each cycle, then rest.
            final beat = t < 0.3 ? sin(t / 0.3 * pi) : 0.0;
            return Stack(
              alignment: Alignment.center,
              children: [
                if (moving) ...[
                  _ripple(t),
                  _ripple((t + 0.5) % 1),
                ] else
                  _ripple(0.55),
                Transform.scale(
                  scale: 1 + 0.07 * beat,
                  child: Container(
                    width: _PulsingSosBadge.core,
                    height: _PulsingSosBadge.core,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFF87171),
                          Color(0xFFDC2626),
                          Color(0xFFB91C1C),
                        ],
                      ),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: widget.color.withValues(
                            alpha: 0.35 + 0.2 * beat,
                          ),
                          blurRadius: 18 + 10 * beat,
                          spreadRadius: 1 + 3 * beat,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Text(
                      'SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A GPS reading used by the Android automatic SOS.
class _GpsFix {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime? capturedAt;
  final bool isLastKnown;

  /// When the app read it (for reuse), not when the phone measured it.
  final DateTime obtainedAt;

  const _GpsFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.capturedAt,
    required this.isLastKnown,
    required this.obtainedAt,
  });

  static _GpsFix? fromPosition(
    Position position, {
    required bool isLastKnown,
    required DateTime obtainedAt,
  }) {
    if (!DeviceLocationSnapshot.isValidCoordinate(
      latitude: position.latitude,
      longitude: position.longitude,
    )) {
      return null;
    }
    return _GpsFix(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy.isFinite && position.accuracy >= 0
          ? position.accuracy
          : null,
      capturedAt: position.timestamp,
      isLastKnown: isLastKnown,
      obtainedAt: obtainedAt,
    );
  }

  _GpsFix asLastKnown() => _GpsFix(
    latitude: latitude,
    longitude: longitude,
    accuracyMeters: accuracyMeters,
    capturedAt: capturedAt,
    isLastKnown: true,
    obtainedAt: obtainedAt,
  );
}

/// The SOS SMS sent from this screen, kept so a repeat tap cannot resend it.
class _AutoSos {
  final String category;
  final String message;
  final DateTime startedAt;
  final _GpsFix? fix;
  final String smsId;
  final SosSmsDetails smsDetails;
  bool serverReportStarted = false;

  /// Location found after the SOS went out without one (sent by a follow-up SMS).
  _GpsFix? locationUpdate;

  _AutoSos({
    required this.category,
    required this.message,
    required this.startedAt,
    required this.fix,
    required this.smsId,
    required this.smsDetails,
  });
}
