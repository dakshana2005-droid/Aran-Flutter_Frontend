import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';

import '../../../../l10n/nearfix_localizations.dart';
import '../../home/widgets/nearfix_assets.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../repositories/booking_repository.dart';
import '../services/live_poller.dart';
import '../utils/customer_area_label.dart';
import 'request_details_screen.dart';

/// Data model representing a mock customer request.
class DemoRequest {
  final String id;
  final String title;
  final String service;
  final String? assetPath;
  final IconData? icon;
  final String badge;
  final Color badgeBg;
  final Color badgeColor;
  final String location;
  final String time;
  final String description;
  final bool isAccepted;
  final String? fullAddress;
  final String? landmark;
  final double? latitude;
  final double? longitude;
  final String? customerName;
  final String? customerPhone;
  final bool isContactAuthorized;
  final bool isLocationAuthorized;
  final double? distanceKm;
  final String? providerId;
  final double? serviceCharge;

  const DemoRequest({
    this.id = '',
    required this.title,
    required this.service,
    this.assetPath,
    this.icon,
    required this.badge,
    required this.badgeBg,
    required this.badgeColor,
    required this.location,
    required this.time,
    required this.description,
    this.isAccepted = false,
    this.fullAddress,
    this.landmark,
    this.latitude,
    this.longitude,
    this.customerName,
    this.customerPhone,
    this.isContactAuthorized = true,
    this.isLocationAuthorized = true,
    this.distanceKm,
    this.providerId,
    this.serviceCharge,
  });

  String get effectiveId =>
      id.isNotEmpty ? id : title.toLowerCase().replaceAll(' ', '_');

  /// Resolves the corresponding 3D service illustration path.
  String get service3DAssetPath => (assetPath != null && assetPath!.isNotEmpty)
      ? assetPath!
      : NearFixAssets.get3DServiceAsset(
          '$effectiveId $title $service ${assetPath ?? ''}',
        );

  static DemoRequest? findById(String id, [List<DemoRequest>? list]) {
    final pool = list ?? NewRequestsScreen.mockRequests;
    for (final req in pool) {
      if (req.effectiveId == id || req.id == id) {
        return req;
      }
    }
    return null;
  }

  DemoRequest copyWith({
    String? id,
    String? title,
    String? service,
    String? assetPath,
    IconData? icon,
    String? badge,
    Color? badgeBg,
    Color? badgeColor,
    String? location,
    String? time,
    String? description,
    bool? isAccepted,
    String? fullAddress,
    String? landmark,
    double? latitude,
    double? longitude,
    String? customerName,
    String? customerPhone,
    bool? isContactAuthorized,
    bool? isLocationAuthorized,
    double? distanceKm,
    String? providerId,
    double? serviceCharge,
  }) {
    return DemoRequest(
      id: id ?? this.id,
      title: title ?? this.title,
      service: service ?? this.service,
      assetPath: assetPath ?? this.assetPath,
      icon: icon ?? this.icon,
      badge: badge ?? this.badge,
      badgeBg: badgeBg ?? this.badgeBg,
      badgeColor: badgeColor ?? this.badgeColor,
      location: location ?? this.location,
      time: time ?? this.time,
      description: description ?? this.description,
      isAccepted: isAccepted ?? this.isAccepted,
      fullAddress: fullAddress ?? this.fullAddress,
      landmark: landmark ?? this.landmark,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      isContactAuthorized: isContactAuthorized ?? this.isContactAuthorized,
      isLocationAuthorized: isLocationAuthorized ?? this.isLocationAuthorized,
      distanceKm: distanceKm ?? this.distanceKm,
      providerId: providerId ?? this.providerId,
      serviceCharge: serviceCharge ?? this.serviceCharge,
    );
  }
}

/// Record representing a declined or cancelled service request.
class DemoRequestCancellationRecord {
  final String requestId;
  final String providerId;
  final DateTime timestamp;
  final String reason;

  const DemoRequestCancellationRecord({
    required this.requestId,
    required this.providerId,
    required this.timestamp,
    required this.reason,
  });
}

/// Screen 02: New Requests (Provider Workflow Preview)
///
/// Matches the New Request Service Cards design reference:
/// - Circular back button
/// - "New Requests" header
/// - Scrollable list of clearly labelled mock requests
/// - View Details and Accept action buttons showing preview notice
class NewRequestsScreen extends StatefulWidget {
  final List<DemoRequest>? initialRequests;

  const NewRequestsScreen({super.key, this.initialRequests});

  /// Tracks accepted request IDs in demo state so they do not reappear as pending.
  static final Set<String> acceptedRequestIds = {};

  /// Tracks declined request IDs in demo state so they do not reappear as pending.
  static final Set<String> declinedRequestIds = {};

  /// Records of provider-initiated cancellations / declines for audit and tracking.
  static final List<DemoRequestCancellationRecord> cancellationRecords = [];

  /// Simulated failure flag for testing error handling.
  static bool simulateFailure = false;

  /// Active count of pending new requests based on the demo requests data source.
  static int get pendingRequestCount => mockRequests
      .where(
        (r) =>
            !acceptedRequestIds.contains(r.effectiveId) &&
            !declinedRequestIds.contains(r.effectiveId) &&
            !r.isAccepted,
      )
      .length;

  /// Resets demo state (useful for tests).
  static void resetDemoState() {
    acceptedRequestIds.clear();
    declinedRequestIds.clear();
    cancellationRecords.clear();
    simulateFailure = false;
  }

  static const List<DemoRequest> mockRequests = [
    DemoRequest(
      id: 'req_tap_repair',
      title: 'Tap Repair',
      service: 'Plumbing Service',
      assetPath: NearFixAssets.serviceTapRepair3D,
      icon: Icons.plumbing_rounded,
      badge: 'Urgent',
      badgeBg: Color(0xFFFDEEE6),
      badgeColor: Color(0xFFE85A1C),
      location: 'Duplication Road, Kollupitiya, Colombo 03 — 2.3 km away',
      time: 'Today; 10:00 AM',
      description: 'Kitchen tap leaking. Need quick repair.',
      fullAddress:
          'No. 12, Duplication Road, Kollupitiya, Colombo 03, Sri Lanka',
      landmark: 'Behind Kollupitiya Market',
      latitude: 6.9034,
      longitude: 79.8541,
      customerName: 'Dilshan Mendis',
      customerPhone: '+94 77 234 5678',
      distanceKm: 2.3,
      providerId: 'ravi_ac_01',
      serviceCharge: 3500,
    ),
    DemoRequest(
      id: 'req_light_installation',
      title: 'Light Installation',
      service: 'Electrical Work',
      assetPath: NearFixAssets.serviceLightInstallation3D,
      icon: Icons.lightbulb_outline_rounded,
      badge: 'Normal',
      badgeBg: Color(0xFFFFF6E5),
      badgeColor: Color(0xFFD9780A),
      location: 'Havelock Road, Colombo 05 — 4.1 km away',
      time: 'Today; 1:00 PM',
      description: 'Need new ceiling light installed in bedroom.',
      fullAddress: 'No. 35, Havelock Road, Colombo 05, Sri Lanka',
      landmark: 'Near Havelock City Mall',
      latitude: 6.8795,
      longitude: 79.8660,
      customerName: 'Suresh Jayawardena',
      customerPhone: '+94 71 345 6789',
      distanceKm: 4.1,
      providerId: 'ravi_ac_01',
      serviceCharge: 2800,
    ),
    DemoRequest(
      id: 'req_ac_service',
      title: 'AC Service',
      service: 'Appliance Service',
      assetPath: NearFixAssets.serviceAcService3D,
      icon: Icons.hvac_rounded,
      badge: 'Flexible',
      badgeBg: Color(0xFFF0F7EB),
      badgeColor: Color(0xFF5E8B3E),
      location: 'Galle Road, Wellawatte — 6.8 km away',
      time: 'Tomorrow; 11:00 AM',
      description: 'Annual AC service for 1.5 ton split AC.',
      fullAddress: 'No. 74, Galle Road, Wellawatte, Colombo 06, Sri Lanka',
      landmark: 'Near Wellawatte Canal Bridge',
      latitude: 6.8743,
      longitude: 79.8601,
      customerName: 'R. Sivakumar',
      customerPhone: '+94 77 567 8901',
      distanceKm: 6.8,
      providerId: 'ravi_ac_01',
      serviceCharge: 4500,
    ),
    DemoRequest(
      id: 'req_washing_machine_repair',
      title: 'Washing Machine Repair',
      service: 'Appliance Service',
      assetPath: NearFixAssets.serviceApplianceRepair,
      icon: Icons.local_laundry_service_rounded,
      badge: 'Urgent',
      badgeBg: Color(0xFFFDEEE6),
      badgeColor: Color(0xFFE85A1C),
      location: 'Baseline Road, Borella — 3.5 km away',
      time: 'Today; 3:30 PM',
      description: 'Washing machine drum not spinning during rinse cycle.',
      fullAddress: 'No. 92, Baseline Road, Borella, Colombo 08, Sri Lanka',
      landmark: 'Near Borella Junction',
      latitude: 6.9147,
      longitude: 79.8778,
      customerName: 'Manjula Wickramasinghe',
      customerPhone: '+94 76 678 9012',
      distanceKm: 3.5,
      providerId: 'ravi_ac_01',
      serviceCharge: 4200,
    ),
    DemoRequest(
      id: 'req_door_lock_repair',
      title: 'Door Lock Repair',
      service: 'Locksmith Service',
      assetPath: NearFixAssets.serviceLockRepair,
      icon: Icons.lock_outline_rounded,
      badge: 'Normal',
      badgeBg: Color(0xFFFFF6E5),
      badgeColor: Color(0xFFD9780A),
      location: 'Station Road, Bambalapitiya — 1.8 km away',
      time: 'Tomorrow; 9:00 AM',
      description: 'Main entrance door lock jammed. Key not turning smoothly.',
      fullAddress:
          'No. 15/4, Station Road, Bambalapitiya, Colombo 04, Sri Lanka',
      landmark: 'Near Majestic City',
      latitude: 6.8923,
      longitude: 79.8562,
      customerName: 'Pradeep Kumara',
      customerPhone: '+94 78 789 0123',
      distanceKm: 1.8,
      providerId: 'ravi_ac_01',
      serviceCharge: 2500,
    ),
  ];

  @override
  State<NewRequestsScreen> createState() => _NewRequestsScreenState();
}

class _NewRequestsScreenState extends State<NewRequestsScreen> {
  late List<DemoRequest> _requests;

  @override
  void initState() {
    super.initState();
    // Live mode: never seed demo requests; only real pending requests from
    // the backend are shown once they load.
    final seed = widget.initialRequests ??
        (BookingRepository.isDemoMode
            ? NewRequestsScreen.mockRequests
            : const <DemoRequest>[]);
    _requests = List<DemoRequest>.from(
      seed.where(
        (r) =>
            !NewRequestsScreen.acceptedRequestIds.contains(r.effectiveId) &&
            !NewRequestsScreen.declinedRequestIds.contains(r.effectiveId) &&
            !r.isAccepted,
      ),
    );
    // New requests reach this screen without a manual refresh: adaptive
    // polling (fast while requests change, slower when idle, paused in the
    // background).
    _livePoller = LivePoller(
      onTick: _loadLiveRequests,
      isVisible: () => mounted && (ModalRoute.of(context)?.isCurrent ?? true),
    )..start();
  }

  LivePoller? _livePoller;

  /// Ids of the live requests last shown; unchanged reads do not rebuild
  /// the list.
  String? _liveSignature;

  @override
  void dispose() {
    _livePoller?.dispose();
    super.dispose();
  }

  Future<String?> _loadLiveRequests() async {
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      container = null;
    }
    if (container == null) {
      if ((!kDebugMode || !BookingRepository.isDemoMode) && mounted) {
        setState(() => _requests = const []);
      }
      return null;
    }
    try {
      final api = container.read(nearFixProviderApiRepositoryProvider);
      final rows = await api.getBookings();
      final live = rows
          .where((row) => row['status']?.toString() == 'Pending')
          .map(
            (row) => DemoRequest(
              id: row['bookingId']?.toString() ?? '',
              title:
                  row['workDescription']?.toString() ?? 'Live service request',
              service: row['serviceName']?.toString() ?? 'NearFix service',
              badge: 'Pending',
              badgeBg: const Color(0xFFFFF6E5),
              badgeColor: const Color(0xFFD9780A),
              location: CustomerAreaLabel.describe(
                (row['customerLatitude'] as num?)?.toDouble(),
                (row['customerLongitude'] as num?)?.toDouble(),
              ),
              time: row['preferredAtUtc']?.toString() ?? 'Scheduled',
              description:
                  row['workDescription']?.toString() ?? 'Service request',
              providerId: row['providerId']?.toString(),
              latitude: (row['customerLatitude'] as num?)?.toDouble(),
              longitude: (row['customerLongitude'] as num?)?.toDouble(),
              serviceCharge: (row['agreedLabourChargeLkr'] as num?)?.toDouble(),
            ),
          )
          .where((item) => item.id.isNotEmpty)
          .toList();
      final signature = live.map((r) => r.id).join(',');
      if (!mounted) return signature;
      if (signature != _liveSignature) {
        _liveSignature = signature;
        setState(() => _requests = live);
      }
      return signature;
    } catch (_) {
      // A failed poll keeps the requests already shown; only a first load
      // that fails shows the empty state.
      if (!mounted || _liveSignature != null) rethrow;
      if (!BookingRepository.isDemoMode || !kDebugMode) {
        setState(() => _requests = const []);
      }
      rethrow;
    }
  }

  Future<void> _openRequestDetails(
    BuildContext context,
    DemoRequest request,
  ) async {
    final dynamic result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (context) => RequestDetailsScreen(
          request: request,
          onDeclineConfirmed: () {
            NewRequestsScreen.declinedRequestIds.add(request.effectiveId);
            if (mounted) {
              setState(() {
                _requests.removeWhere(
                  (r) =>
                      r.effectiveId == request.effectiveId ||
                      r.title == request.title,
                );
              });
            }
          },
          onAcceptConfirmed: () {
            NewRequestsScreen.acceptedRequestIds.add(request.effectiveId);
            if (mounted) {
              setState(() {
                _requests.removeWhere(
                  (r) =>
                      r.effectiveId == request.effectiveId ||
                      r.title == request.title,
                );
              });
            }
          },
        ),
      ),
    );

    if (mounted) {
      setState(() {
        _requests.removeWhere(
          (r) =>
              NewRequestsScreen.acceptedRequestIds.contains(r.effectiveId) ||
              NewRequestsScreen.declinedRequestIds.contains(r.effectiveId) ||
              r.isAccepted ||
              (result == true &&
                  (r.effectiveId == request.effectiveId ||
                      r.title == request.title)),
        );
      });
    }
  }

  bool _isProcessingCancel = false;

  Future<void> _handleCancelRequest(DemoRequest request) async {
    if (_isProcessingCancel) return;

    final String? reason = await _showCancelConfirmationDialog(
      context,
      request,
    );
    if (reason == null || !mounted) return;

    setState(() {
      _isProcessingCancel = true;
    });

    try {
      if (NewRequestsScreen.simulateFailure) {
        throw Exception('Simulated cancellation failure');
      }

      final booking = BookingRepository.getBookingById(request.effectiveId);
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      if (container != null && !BookingRepository.isDemoMode) {
        final providerApi = container.read(
          nearFixProviderApiRepositoryProvider,
        );
        await providerApi.rejectBooking(request.effectiveId, reason: reason);
      } else if (booking != null && container != null) {
        final providerApi = container.read(
          nearFixProviderApiRepositoryProvider,
        );
        await providerApi.rejectBooking(booking.id, reason: reason);
      } else if (kReleaseMode) {
        throw StateError('Live provider session is unavailable.');
      }
      if (BookingRepository.isDemoMode &&
          booking != null &&
          !BookingRepository.simulateProviderDecline(
            booking.id,
            reason: reason,
          )) {
        throw StateError(booking.outcomeDescription);
      }

      // Record decline and cancellation details in demo state
      NewRequestsScreen.declinedRequestIds.add(request.effectiveId);
      NewRequestsScreen.cancellationRecords.add(
        DemoRequestCancellationRecord(
          requestId: request.effectiveId,
          providerId: 'provider_rahul',
          timestamp: DateTime.now(),
          reason: reason,
        ),
      );

      // Remove only that request from the active list
      if (!mounted) return;
      setState(() {
        _requests.removeWhere(
          (r) =>
              r.effectiveId == request.effectiveId || r.title == request.title,
        );
      });

      // Display success message
      final l10n = NearFixLocalizations.of(context);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: NearFixPalette.navy,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: Text(
            l10n.msgRequestDeclinedSuccess,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final l10n = NearFixLocalizations.of(context);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFDC2626),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: Text(
            l10n.errCancellationFailed,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingCancel = false;
        });
      }
    }
  }

  Future<String?> _showCancelConfirmationDialog(
    BuildContext context,
    DemoRequest request,
  ) {
    final l10n = NearFixLocalizations.of(context);
    String? selectedReasonKey;
    final otherController = TextEditingController();

    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x66161B35),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final reasonOptions = [
              ('not_available', l10n.reasonNotAvailable),
              ('outside_area', l10n.reasonOutsideArea),
              ('service_not_supported', l10n.reasonServiceNotSupported),
              ('schedule_conflict', l10n.reasonScheduleConflict),
              ('other', l10n.reasonOther),
            ];

            final bool isOther = selectedReasonKey == 'other';
            final bool isValid =
                selectedReasonKey != null &&
                (!isOther || otherController.text.trim().isNotEmpty);

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: NearFixTapSpotlight(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  decoration: BoxDecoration(
                    color: NearFixPalette.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33161B35),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Red circular warning icon
                        Center(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFEE2E2),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.warning_amber_rounded,
                                color: Color(0xFFDC2626),
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Title: Cancel Request?
                        Text(
                          l10n.cancelRequestTitle,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: NearFixPalette.navy,
                            letterSpacing: -0.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),

                        // Message: Are you sure you want to decline this service request?
                        Text(
                          l10n.cancelRequestConfirmMessage,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: NearFixPalette.slate,
                            height: 1.35,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),

                        // Section Title: Reason for cancellation
                        Text(
                          l10n.reasonForCancellation,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: NearFixPalette.navy,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Radio / Option List
                        for (final opt in reasonOptions) ...[
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              setDialogState(() {
                                selectedReasonKey = opt.$1;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6,
                                horizontal: 4,
                              ),
                              child: Row(
                                children: [
                                  Radio<String>(
                                    value: opt.$1,
                                    // ignore: deprecated_member_use
                                    groupValue: selectedReasonKey,
                                    activeColor: const Color(0xFFDC2626),
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    // ignore: deprecated_member_use
                                    onChanged: (val) {
                                      setDialogState(() {
                                        selectedReasonKey = val;
                                      });
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      opt.$2,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: selectedReasonKey == opt.$1
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: NearFixPalette.navy,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        // Custom reason text field if 'Other' is selected
                        if (isOther) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: otherController,
                            maxLines: 2,
                            onChanged: (_) {
                              setDialogState(() {});
                            },
                            decoration: InputDecoration(
                              hintText: l10n.enterReasonHint,
                              hintStyle: const TextStyle(
                                fontSize: 13,
                                color: NearFixPalette.slate,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFDC2626),
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),

                        // Action Buttons: Keep Request & Confirm Cancel
                        Row(
                          children: [
                            // Keep Request Button
                            Expanded(
                              child: NearFixTapSpotlightTarget(
                                borderRadius: 16,
                                isNavigation: false,
                                onTap: () {
                                  Navigator.of(dialogContext).pop(null);
                                },
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFFCBD5E1),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        l10n.keepRequest,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: NearFixPalette.slate,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Confirm Cancel Button
                            Expanded(
                              child: NearFixTapSpotlightTarget(
                                borderRadius: 16,
                                isNavigation: false,
                                onTap: isValid
                                    ? () {
                                        final matched = reasonOptions
                                            .firstWhere(
                                              (o) => o.$1 == selectedReasonKey,
                                            )
                                            .$2;
                                        final finalReason = isOther
                                            ? otherController.text.trim()
                                            : matched;
                                        Navigator.of(dialogContext)
                                            .pop(finalReason);
                                      }
                                    : null,
                                child: Opacity(
                                  opacity: isValid ? 1.0 : 0.45,
                                  child: Container(
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDC2626),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: isValid
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFFDC2626)
                                                    .withValues(alpha: 0.3),
                                                blurRadius: 8,
                                                offset: const Offset(0, 3),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          l10n.confirmCancel,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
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
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: SafeArea(
          child: Column(
            children: [
              // Top Bar: Circular Back Button & Title
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Semantics(
                      label: l10n.back,
                      button: true,
                      child: NearFixTapSpotlightTarget(
                        isCircle: true,
                        isNavigation: true,
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: NearFixPalette.vividOrange.withValues(
                                alpha: 0.6,
                              ),
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: NearFixPalette.navy,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          l10n.statNewRequests,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: NearFixPalette.navy,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 40), // Balance back button
                  ],
                ),
              ),

              // Active Booking Warning Banner + Scrollable List of Demo Requests
              Expanded(
                child: AnimatedBuilder(
                  animation: BookingRepository.bookingsNotifier,
                  builder: (context, _) {
                    // Demo seed data only; the backend enforces the
                    // one-active-booking rule for live requests.
                    final hasActive = BookingRepository.isDemoMode &&
                        BookingRepository.hasActiveBookingForProvider(
                          'ravi_ac_01',
                        );
                    return Column(
                      children: [
                        if (hasActive)
                          Container(
                            key: const Key(
                              'new_requests_active_booking_banner',
                            ),
                            width: double.infinity,
                            margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3E6),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFFED7AA),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: NearFixPalette.peachCream,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.lock_rounded,
                                      color: NearFixPalette.vividOrange,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'You have an active booking',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF9A3412),
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Complete your current service before accepting another request.',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF9A3412),
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: _requests.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 40,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 64,
                                          height: 64,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFFFF7ED),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Center(
                                            child: Icon(
                                              Icons.inbox_rounded,
                                              size: 32,
                                              color: NearFixPalette.vividOrange,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          l10n.noNewRequests,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: NearFixPalette.navy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : SingleChildScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    8,
                                    20,
                                    24,
                                  ),
                                  child: Column(
                                    children: [
                                      for (
                                        int i = 0;
                                        i < _requests.length;
                                        i++
                                      ) ...[
                                        _buildRequestCard(
                                          context,
                                          _requests[i],
                                          l10n,
                                        ),
                                        if (i < _requests.length - 1)
                                          const SizedBox(height: 16),
                                      ],
                                    ],
                                  ),
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequestCard(
    BuildContext context,
    DemoRequest request,
    NearFixLocalizations l10n,
  ) {
    return NearFixTapSpotlightTarget(
      borderRadius: 20,
      isNavigation: true,
      onTap: () => _openRequestDetails(context, request),
      child: Container(
        decoration: BoxDecoration(
          color: NearFixPalette.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: NearFixPalette.cardShadow,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Responsive Card Header: Cream Illustration Tile + Service Info
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 320;
                if (isNarrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildIllustrationTile(request),
                          _buildPriorityBadge(request),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildServiceInfo(request, showBadge: false),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIllustrationTile(request),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildServiceInfo(request, showBadge: true),
                    ),
                  ],
                );
              },
            ),

            // Notes / Description in Soft Cream Strip (if available)
            if (request.description.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: NearFixPalette.cream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  request.description,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: NearFixPalette.navy,
                    height: 1.35,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),

            // Action Button: View Details (Full Width Orange Outline)
            NearFixTapSpotlightTarget(
              borderRadius: 24,
              isNavigation: true,
              onTap: () => _openRequestDetails(context, request),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: NearFixPalette.white,
                  border: Border.all(
                    color: NearFixPalette.vividOrange,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Center(
                  child: Text(
                    l10n.viewDetails,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: NearFixPalette.navy,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Action Button: Cancel Request (Full Width Red Outline)
            NearFixTapSpotlightTarget(
              borderRadius: 24,
              isNavigation: false,
              onTap: () => _handleCancelRequest(request),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: NearFixPalette.white,
                  border: Border.all(
                    color: const Color(0xFFDC2626),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Center(
                  child: Text(
                    l10n.cancelRequest,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFDC2626),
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

  /// Compact rounded cream illustration tile on the left of each request card.
  Widget _buildIllustrationTile(DemoRequest request) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: NearFixPalette.peachCream,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Center(child: _buildServicePicture(request)),
      ),
    );
  }

  /// Maps the request to its corresponding 3D service illustration.
  Widget _buildServicePicture(DemoRequest request) {
    return Image.asset(
      request.service3DAssetPath,
      width: 72,
      height: 72,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Icon(
        request.icon ?? Icons.build_rounded,
        size: 34,
        color: NearFixPalette.vividOrange,
      ),
    );
  }

  /// Priority badge positioned at the top right of the card.
  Widget _buildPriorityBadge(DemoRequest request) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: request.badgeBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        request.badge,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: request.badgeColor,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  /// Service information column containing title, category, location, distance, and scheduled time.
  Widget _buildServiceInfo(DemoRequest request, {required bool showBadge}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                request.title,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  color: NearFixPalette.navy,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            if (showBadge) ...[
              const SizedBox(width: 8),
              _buildPriorityBadge(request),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          request.service,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: NearFixPalette.slate,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.location_on_rounded,
              size: 14,
              color: NearFixPalette.vividOrange,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                request.location,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: NearFixPalette.navy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(
              Icons.access_time_rounded,
              size: 14,
              color: NearFixPalette.vividOrange,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                request.time,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: NearFixPalette.navy,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
