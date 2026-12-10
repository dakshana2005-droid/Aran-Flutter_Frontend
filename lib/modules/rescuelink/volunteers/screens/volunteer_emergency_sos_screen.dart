import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../sos/models/rescue_request_model.dart';
import '../../sos/repositories/rescue_request_repository.dart';
import '../data/sri_lanka_ds_divisions.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../volunteer_screens.dart' show kSriLankaDistricts;
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import '../widgets/volunteer_sos_countdown_sheet.dart';
import 'volunteer_offline_sos_screen.dart';
import 'volunteer_sos_sent_screen.dart';

/// Callback to detect GPS coordinates / accuracy without blocking UI tests.
typedef VolunteerSosGpsDetector =
    Future<VolunteerSosLocationSnapshot?> Function();

/// Screen 13: Volunteer Emergency SOS form.
///
/// Accessed via a continuous 3-second hold on the central Volunteer SOS button.
/// Does not auto-select an emergency category, preserves volunteer availability
/// and active tasks on Cancel/Back, and opens Screen 14 Countdown Sheet when
/// "Send SOS" is validated and tapped.
class VolunteerEmergencySosScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerLanguage initialLanguage;
  final bool hasInternetConnection;
  final int unreadNotificationCount;
  final VolunteerSosLocationSnapshot? initialLocation;
  final VolunteerSosGpsDetector? onDetectGpsLocation;
  final VolunteerSosSubmitCallback? onSubmitSos;
  final VolunteerSosPersistOfflineCallback? onPersistOfflineSos;
  final VolunteerPhoneDialCallback? onCallHotline;
  final VolunteerSosCancelCallback? onCancelSos;
  final VolunteerSmsComposerCallback? onSendSms;
  final String? verifiedSmsRecipient;
  final bool isCoordinatorNotified;
  final bool isMatchingActive;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final int countdownSeconds;
  final DateTime Function()? nowProvider;

  const VolunteerEmergencySosScreen({
    super.key,
    required this.applicationRecord,
    this.initialLanguage = VolunteerLanguage.en,
    this.hasInternetConnection = true,
    this.unreadNotificationCount = 0,
    this.initialLocation,
    this.onDetectGpsLocation,
    this.onSubmitSos,
    this.onPersistOfflineSos,
    this.onCallHotline,
    this.onCancelSos,
    this.onSendSms,
    this.verifiedSmsRecipient,
    this.isCoordinatorNotified = false,
    this.isMatchingActive = false,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.countdownSeconds = 5,
    this.nowProvider,
  });

  @override
  State<VolunteerEmergencySosScreen> createState() =>
      _VolunteerEmergencySosScreenState();
}

class _VolunteerEmergencySosScreenState
    extends State<VolunteerEmergencySosScreen> {
  VolunteerSosType? _selectedType;
  final Set<VolunteerSosDetailFlag> _selectedDetails =
      <VolunteerSosDetailFlag>{};
  late VolunteerSosLocationSnapshot _location;
  bool _isDetectingGps = false;
  bool _isCountdownOpen = false;
  String? _validationError;
  RescueRequestModel? _latestSubmittedRequest;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _location = widget.initialLocation ?? const VolunteerSosLocationSnapshot();
    if (widget.initialLocation == null) {
      unawaited(_detectCurrentLocation());
    }
  }

  @override
  void didUpdateWidget(covariant VolunteerEmergencySosScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialLocation != oldWidget.initialLocation &&
        widget.initialLocation != null) {
      _location = widget.initialLocation!;
    }
  }

  Future<void> _detectCurrentLocation() async {
    if (_isDetectingGps) return;
    setState(() {
      _isDetectingGps = true;
    });

    VolunteerSosLocationSnapshot? detected;
    try {
      if (widget.onDetectGpsLocation != null) {
        detected = await widget.onDetectGpsLocation!();
      } else {
        detected = await _tryDeviceGpsLookup();
      }
    } catch (_) {
      detected = const VolunteerSosLocationSnapshot(isGpsUnavailable: true);
    }

    if (!mounted) return;
    setState(() {
      _isDetectingGps = false;
      if (detected != null) {
        _location = detected;
      } else if (!_location.hasValidLocation) {
        _location = const VolunteerSosLocationSnapshot(isGpsUnavailable: true);
      }
    });
  }

  Future<VolunteerSosLocationSnapshot> _tryDeviceGpsLookup() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 2));
      if (!serviceEnabled) {
        return const VolunteerSosLocationSnapshot(isGpsUnavailable: true);
      }

      var permission = await Geolocator.checkPermission().timeout(
        const Duration(seconds: 2),
      );
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission().timeout(
          const Duration(seconds: 3),
        );
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const VolunteerSosLocationSnapshot(isPermissionDenied: true);
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 4));

      // Keep area/district truthful without inventing reverse-geocoded labels.
      return VolunteerSosLocationSnapshot(
        area: widget.applicationRecord.dsDivision.trim(),
        district: widget.applicationRecord.district.trim(),
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy,
        updatedAt: _now(),
      );
    } catch (_) {
      return const VolunteerSosLocationSnapshot(isGpsUnavailable: true);
    }
  }

  Future<void> _openChangeLocationSheet() async {
    final l10n = _l10n;
    final initialDistrict = _location.district.isNotEmpty
        ? _location.district
        : (kSriLankaDistricts.contains(widget.applicationRecord.district)
              ? widget.applicationRecord.district
              : '');
    final initialDivisions =
        kSriLankaDsDivisionsByDistrict[initialDistrict] ?? const <String>[];
    final initialArea = initialDivisions.contains(_location.area)
        ? _location.area
        : (initialDivisions.contains(widget.applicationRecord.dsDivision)
              ? widget.applicationRecord.dsDivision
              : '');
    final initialLandmark =
        _location.isManual && !initialDivisions.contains(_location.area)
        ? _location.area
        : '';

    final updated = await showModalBottomSheet<VolunteerSosLocationSnapshot>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SosChangeLocationSheet(
        l10n: l10n,
        initialDistrict: initialDistrict,
        initialArea: initialArea,
        initialLandmark: initialLandmark,
        nowProvider: _now,
        onDetectGps: () async {
          if (widget.onDetectGpsLocation != null) {
            return widget.onDetectGpsLocation!();
          }
          return _tryDeviceGpsLookup();
        },
        onShowError: (msg) => _showSnackBar(msg, isError: true),
      ),
    );

    if (!mounted || updated == null) return;
    setState(() {
      _location = updated;
      _validationError = null;
    });
  }

  Future<void> _handleSendSosTap() async {
    if (_isCountdownOpen) return;
    final l10n = _l10n;

    if (_selectedType == null) {
      setState(() {
        _validationError = l10n.emergencyTypeRequiredError;
      });
      _showSnackBar(l10n.emergencyTypeRequiredError, isError: true);
      return;
    }

    if (!_location.hasValidLocation) {
      setState(() {
        _validationError = l10n.locationRequiredError;
      });
      _showSnackBar(l10n.locationRequiredError, isError: true);
      return;
    }

    setState(() {
      _validationError = null;
      _isCountdownOpen = true;
    });

    final selectedType = _selectedType!;
    final detailText = _selectedDetails.map(l10n.sosDetailLabel).join(', ');
    final now = _now();
    final draft = RescueRequestModel(
      localReferenceId: 'RL-SOS-${now.millisecondsSinceEpoch % 1000000}',
      emergencyCategory: _categoryWireValue(selectedType),
      location: _location.displayTitle,
      latitude: _location.latitude,
      longitude: _location.longitude,
      affectedPersonCount:
          _selectedDetails.contains(VolunteerSosDetailFlag.twoOrMorePeople)
          ? 2
          : 1,
      urgency: _selectedDetails.contains(VolunteerSosDetailFlag.someoneInjured)
          ? 'High'
          : 'Standard',
      description: detailText,
      contactNumber: widget.applicationRecord.maskedPhoneNumber ?? '',
      createdAt: now,
      transmissionStatus: widget.hasInternetConnection ? 'Sending' : 'Not sent',
    );

    final result = await showVolunteerSosCountdownSheet(
      context: context,
      l10n: l10n,
      emergencyType: selectedType,
      locationSummary: l10n.sosLocationDisplayTitle(_location),
      draftRequest: draft,
      hasInternetConnection: widget.hasInternetConnection,
      onSubmitRequest: widget.onSubmitSos,
      onPersistOfflineSos: widget.onPersistOfflineSos,
      initialCountdownSeconds: widget.countdownSeconds,
    );

    if (!mounted) return;
    setState(() {
      _isCountdownOpen = false;
      if (result != null) {
        _latestSubmittedRequest = result;
      }
    });

    if (result == null) {
      return;
    }

    if (result.isReceived) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/volunteer-sos-sent'),
          builder: (_) => VolunteerSosSentScreen(
            applicationRecord: widget.applicationRecord,
            sosRequest: result,
            initialLanguage: widget.initialLanguage,
            hasInternetConnection: widget.hasInternetConnection,
            isCoordinatorNotified: widget.isCoordinatorNotified,
            isMatchingActive: widget.isMatchingActive,
            unreadNotificationCount: widget.unreadNotificationCount,
            onCallHotline: widget.onCallHotline,
            onCancelSos: widget.onCancelSos,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
          ),
        ),
      );
      return;
    }

    final savedInRepo = RescueRequestRepository.instance.requests.any(
      (r) => r.localReferenceId == result.localReferenceId,
    );
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-offline-sos'),
        builder: (_) => VolunteerOfflineSosScreen(
          applicationRecord: widget.applicationRecord,
          sosRequest: result,
          locationSnapshot: _location,
          initialLanguage: widget.initialLanguage,
          hasInternetConnection: widget.hasInternetConnection,
          isSavedLocally: savedInRepo,
          unreadNotificationCount: widget.unreadNotificationCount,
          verifiedSmsRecipient: widget.verifiedSmsRecipient,
          onRetrySubmitSos: widget.onSubmitSos,
          onCallHotline: widget.onCallHotline,
          onSendSms: widget.onSendSms,
          onNotificationsPressed: widget.onNotificationsPressed,
          onTabSelected: widget.onTabSelected,
        ),
      ),
    );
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

  void _handleCancelOrBack() {
    Navigator.of(context).pop();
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
    final online = widget.hasInternetConnection;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isCountdownOpen) {
          _handleCancelOrBack();
        }
      },
      child: Scaffold(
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
                onLeadingPressed: _handleCancelOrBack,
                leadingIcon: Icons.arrow_back_rounded,
                leadingTooltip: l10n.backTooltip,
                leadingButtonKey: const Key('volunteer_sos_back_button'),
                showLeadingButton: true,
                showLanguageSelector: false,
                trailingAction: _buildNotificationBell(l10n),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: Container(
                    color: VolunteerRegPalette.sheetBg,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_latestSubmittedRequest != null) ...[
                            _buildSubmissionStatusBanner(
                              l10n,
                              _latestSubmittedRequest!,
                            ),
                            const SizedBox(height: 14),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.emergencySosTitle,
                                  key: const Key('volunteer_sos_screen_title'),
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 23.5,
                                      fontWeight: FontWeight.w800,
                                      color: VolunteerRegPalette.navy,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              _buildConnectivityPill(l10n, online),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.emergencySosSubtitle,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 13.5,
                                color: VolunteerRegPalette.mutedSlate,
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          _buildSectionHeader(
                            l10n,
                            l10n.emergencyTypeEyebrow,
                            requiredMark: true,
                          ),
                          const SizedBox(height: 10),
                          _buildEmergencyTypeGrid(l10n),
                          if (_validationError != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _validationError!,
                              key: const Key('volunteer_sos_validation_error'),
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: VolunteerRegPalette.requiredRed,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          _buildSectionHeader(l10n, l10n.yourLocationEyebrow),
                          const SizedBox(height: 10),
                          _buildLocationCard(l10n),
                          const SizedBox(height: 18),
                          _buildSectionHeader(
                            l10n,
                            l10n.moreDetailsEyebrow,
                            optionalSuffix: l10n.optionalParenthetical,
                          ),
                          const SizedBox(height: 10),
                          _buildMoreDetailsChips(l10n),
                          const SizedBox(height: 22),
                          _buildSendSosButton(l10n),
                          const SizedBox(height: 10),
                          Center(
                            child: TextButton(
                              key: const Key('volunteer_sos_cancel_button'),
                              onPressed: _isCountdownOpen
                                  ? null
                                  : _handleCancelOrBack,
                              style: TextButton.styleFrom(
                                foregroundColor: VolunteerRegPalette.navy,
                              ),
                              child: Text(
                                l10n.availabilityCancelAction,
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
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: VolunteerBottomNavBar(
          activeTab: VolunteerNavTab.home,
          isSosActive: true,
          l10n: l10n,
          onTabSelected: (tab) {
            if (widget.onTabSelected != null) {
              widget.onTabSelected!(tab);
              return;
            }
            if (tab == VolunteerNavTab.home) {
              _handleCancelOrBack();
            }
          },
          onSosTriggered: () {},
        ),
      ),
    );
  }

  Widget _buildNotificationBell(VolunteerRegistrationL10n l10n) {
    final unread = widget.unreadNotificationCount;
    return Semantics(
      button: true,
      label: l10n.notificationsHeading,
      child: InkWell(
        key: const Key('volunteer_sos_notification_button'),
        borderRadius: BorderRadius.circular(20),
        onTap: _handleNotificationsTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 24,
                color: VolunteerRegPalette.navy,
              ),
              if (unread > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    decoration: BoxDecoration(
                      color: VolunteerRegPalette.requiredRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        height: 1,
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

  Widget _buildSubmissionStatusBanner(
    VolunteerRegistrationL10n l10n,
    RescueRequestModel request,
  ) {
    final received = request.isReceived;
    final bgColor = received
        ? const Color(0xFFECF9F2)
        : const Color(0xFFFEF2F2);
    final borderColor = received
        ? const Color(0xFF22A06B)
        : const Color(0xFFFCA5A5);
    final inkColor = received
        ? const Color(0xFF15803D)
        : const Color(0xFF991B1B);

    return Container(
      key: const Key('volunteer_sos_submission_status_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            received
                ? Icons.check_circle_outline_rounded
                : Icons.schedule_rounded,
            color: inkColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              received
                  ? l10n.sosReceivedByServerMessage(request.displayRequestId)
                  : '${l10n.sosNotSentLabel} · ${request.localReferenceId}',
              style: l10n.applyStyle(
                TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: inkColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectivityPill(VolunteerRegistrationL10n l10n, bool online) {
    final bgColor = online ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2);
    final dotColor = online
        ? const Color(0xFF16A34A)
        : VolunteerRegPalette.requiredRed;
    final textColor = online
        ? const Color(0xFF15803D)
        : const Color(0xFF991B1B);

    return Container(
      key: const Key('volunteer_sos_connectivity_pill'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 6),
          Text(
            online ? l10n.onlineStatusLabel : l10n.offlineStatusLabel,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    VolunteerRegistrationL10n l10n,
    String text, {
    bool requiredMark = false,
    String? optionalSuffix,
  }) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: text,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: VolunteerRegPalette.mutedSlate,
              ),
            ),
          ),
          if (requiredMark)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.requiredRed,
              ),
            ),
          if (optionalSuffix != null)
            TextSpan(
              text: ' $optionalSuffix',
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: VolunteerRegPalette.stepMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmergencyTypeGrid(VolunteerRegistrationL10n l10n) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildTypeCard(
                l10n,
                type: VolunteerSosType.medical,
                icon: Icons.medical_services_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTypeCard(
                l10n,
                type: VolunteerSosType.accident,
                icon: Icons.directions_car_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildTypeCard(
                l10n,
                type: VolunteerSosType.trapped,
                icon: Icons.accessibility_new_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTypeCard(
                l10n,
                type: VolunteerSosType.other,
                icon: Icons.more_horiz_rounded,
              ),
            ),
          ],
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
    final fgColor = selected
        ? const Color(0xFF991B1B)
        : VolunteerRegPalette.navy;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: selected ? const Color(0xFFFEF2F2) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: Key('volunteer_sos_type_${type.name}'),
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              setState(() {
                _selectedType = type;
                _validationError = null;
              });
            },
            child: Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? VolunteerRegPalette.requiredRed
                      : VolunteerRegPalette.stepInactiveBorder,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 22, color: fgColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.sosTypeLabel(type),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: l10n.applyStyle(
                        TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: fgColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (selected)
          Positioned(
            top: -7,
            right: -6,
            child: Container(
              key: Key('volunteer_sos_type_check_${type.name}'),
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFB91C1C),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLocationCard(VolunteerRegistrationL10n l10n) {
    final hasLoc = _location.hasValidLocation;
    final String subtitle;
    if (_isDetectingGps) {
      subtitle = l10n.detectingLocationLabel;
    } else if (_location.accuracyMeters != null &&
        _location.updatedAt != null) {
      subtitle =
          '${l10n.gpsAccuracyMetersText(_location.accuracyMeters!)} · ${l10n.updatedTimeLabel(_location.updatedAt!, _now())}';
    } else if (_location.isManual && _location.updatedAt != null) {
      subtitle =
          '${l10n.manualLocationTag} · ${l10n.updatedTimeLabel(_location.updatedAt!, _now())}';
    } else if (_location.isPermissionDenied) {
      subtitle = l10n.locationPermissionDeniedSubtitle;
    } else if (_location.isGpsUnavailable || !hasLoc) {
      subtitle = l10n.locationUnavailableSubtitle;
    } else if (_location.updatedAt != null) {
      subtitle = l10n.updatedTimeLabel(_location.updatedAt!, _now());
    } else {
      subtitle = l10n.locationUnavailableSubtitle;
    }

    return Container(
      key: const Key('volunteer_sos_location_card'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: SizedBox(
              height: 108,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Positioned.fill(
                    child: CustomPaint(painter: _SosMapPreviewPainter()),
                  ),
                  if (hasLoc)
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: VolunteerRegPalette.accentTeal.withValues(
                          alpha: 0.25,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: VolunteerRegPalette.accentTeal,
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.location_off_outlined,
                        size: 20,
                        color: VolunteerRegPalette.mutedSlate,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasLoc
                            ? l10n.sosLocationDisplayTitle(_location)
                            : l10n.locationNotSetLabel,
                        key: const Key('volunteer_sos_location_title'),
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        key: const Key('volunteer_sos_location_subtitle'),
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 12,
                            color: VolunteerRegPalette.mutedSlate,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: const Key('volunteer_sos_change_location_button'),
                  onPressed: _openChangeLocationSheet,
                  style: TextButton.styleFrom(
                    foregroundColor: VolunteerRegPalette.accentTeal,
                  ),
                  child: Text(
                    l10n.changeLocationButton,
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
          ),
        ],
      ),
    );
  }

  Widget _buildMoreDetailsChips(VolunteerRegistrationL10n l10n) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: VolunteerSosDetailFlag.values.map((flag) {
        final selected = _selectedDetails.contains(flag);
        return Material(
          color: selected ? const Color(0xFFFEF2F2) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            key: Key('volunteer_sos_detail_${flag.name}'),
            borderRadius: BorderRadius.circular(22),
            onTap: () {
              setState(() {
                if (selected) {
                  _selectedDetails.remove(flag);
                } else {
                  _selectedDetails.add(flag);
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected
                      ? VolunteerRegPalette.requiredRed
                      : VolunteerRegPalette.stepInactiveBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Color(0xFF991B1B),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      l10n.sosDetailLabel(flag),
                      style: l10n.applyStyle(
                        TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? const Color(0xFF991B1B)
                              : VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSendSosButton(VolunteerRegistrationL10n l10n) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: VolunteerRegPalette.requiredRed.withValues(alpha: 0.30),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        key: const Key('volunteer_sos_send_button'),
        onPressed: _isCountdownOpen ? null : _handleSendSosTap,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: VolunteerRegPalette.requiredRed,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        icon: const Icon(Icons.send_outlined, size: 19),
        label: Text(
          l10n.sendSosButton,
          style: l10n.applyStyle(
            const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

class _SosMapPreviewPainter extends CustomPainter {
  const _SosMapPreviewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFE6F3EE);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final waterPaint = Paint()..color = const Color(0xFFCEE8EE);
    final path = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.48,
        size.width,
        size.height * 0.80,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, waterPaint);

    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, size.height * 0.36),
      Offset(size.width * 0.78, 0),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.32, 0),
      Offset(size.width * 0.56, size.height),
      roadPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.58),
      Offset(size.width, size.height * 0.46),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SosChangeLocationSheet extends StatefulWidget {
  final VolunteerRegistrationL10n l10n;
  final String initialDistrict;
  final String initialArea;
  final String initialLandmark;
  final DateTime Function() nowProvider;
  final Future<VolunteerSosLocationSnapshot?> Function() onDetectGps;
  final ValueChanged<String> onShowError;

  const _SosChangeLocationSheet({
    required this.l10n,
    required this.initialDistrict,
    required this.initialArea,
    required this.initialLandmark,
    required this.nowProvider,
    required this.onDetectGps,
    required this.onShowError,
  });

  @override
  State<_SosChangeLocationSheet> createState() =>
      _SosChangeLocationSheetState();
}

class _SosChangeLocationSheetState extends State<_SosChangeLocationSheet> {
  late String _chosenDistrict;
  late String _chosenArea;
  late final TextEditingController _landmarkController;

  @override
  void initState() {
    super.initState();
    _chosenDistrict = widget.initialDistrict;
    _chosenArea = widget.initialArea;
    _landmarkController = TextEditingController(text: widget.initialLandmark);
  }

  @override
  void dispose() {
    _landmarkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final divisions =
        kSriLankaDsDivisionsByDistrict[_chosenDistrict] ?? const <String>[];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.selectEmergencyLocationTitle,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('volunteer_sos_use_gps_button'),
              onPressed: () async {
                VolunteerSosLocationSnapshot? gps;
                try {
                  gps = await widget.onDetectGps();
                } catch (_) {
                  gps = const VolunteerSosLocationSnapshot(
                    isGpsUnavailable: true,
                  );
                }
                if (!context.mounted) return;
                if (gps != null && gps.hasValidLocation) {
                  Navigator.of(context).pop(gps);
                } else {
                  widget.onShowError(l10n.locationUnavailableSubtitle);
                }
              },
              icon: const Icon(Icons.my_location_rounded, size: 18),
              label: Text(l10n.useCurrentGpsButton),
              style: OutlinedButton.styleFrom(
                foregroundColor: VolunteerRegPalette.accentTeal,
                side: const BorderSide(color: VolunteerRegPalette.accentTeal),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const Key('volunteer_sos_district_dropdown'),
              initialValue: kSriLankaDistricts.contains(_chosenDistrict)
                  ? _chosenDistrict
                  : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.districtLabel,
                filled: true,
                fillColor: VolunteerRegPalette.sheetBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: kSriLankaDistricts
                  .map(
                    (d) => DropdownMenuItem(
                      value: d,
                      child: Text(
                        l10n.districtDisplayName(d),
                        overflow: TextOverflow.ellipsis,
                        style: l10n.applyStyle(const TextStyle()),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _chosenDistrict = value;
                  _chosenArea = '';
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('volunteer_sos_ds_dropdown'),
              initialValue: divisions.contains(_chosenArea)
                  ? _chosenArea
                  : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.dsDivisionLabel,
                filled: true,
                fillColor: VolunteerRegPalette.sheetBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: divisions
                  .map(
                    (ds) => DropdownMenuItem(
                      value: ds,
                      child: Text(
                        l10n.dsDivisionDisplayName(
                          ds,
                          district: _chosenDistrict,
                        ),
                        overflow: TextOverflow.ellipsis,
                        style: l10n.applyStyle(const TextStyle()),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: divisions.isEmpty
                  ? null
                  : (value) {
                      if (value == null) return;
                      setState(() {
                        _chosenArea = value;
                      });
                    },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('volunteer_sos_landmark_field'),
              controller: _landmarkController,
              decoration: InputDecoration(
                labelText: l10n.areaOrLandmarkLabel,
                hintText: l10n.areaOrLandmarkPlaceholder,
                filled: true,
                fillColor: VolunteerRegPalette.sheetBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('volunteer_sos_confirm_location_button'),
              onPressed: () {
                final typedArea = _landmarkController.text.trim();
                final finalArea = typedArea.isNotEmpty
                    ? typedArea
                    : _chosenArea;
                if (finalArea.isEmpty && _chosenDistrict.isEmpty) {
                  return;
                }
                Navigator.of(context).pop(
                  VolunteerSosLocationSnapshot(
                    area: finalArea,
                    district: _chosenDistrict,
                    updatedAt: widget.nowProvider(),
                    isManual: true,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: VolunteerRegPalette.accentTeal,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(l10n.confirmLocationButton),
            ),
          ],
        ),
      ),
    );
  }
}
