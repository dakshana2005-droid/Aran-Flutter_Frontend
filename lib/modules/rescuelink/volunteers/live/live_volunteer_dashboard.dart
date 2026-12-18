import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/location/device_location_service.dart';
import '../../home/repositories/rescue_profile_repository.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../repositories/volunteer_task_api_repository.dart';
import '../screens/volunteer_home_dashboard_screen.dart';

final volunteerTaskApiRepositoryProvider = Provider<VolunteerTaskApiRepository>(
  (ref) {
    return VolunteerTaskApiRepository(ref.watch(apiClientProvider));
  },
);

/// Real (backend-driven) host for the volunteer dashboard and its whole
/// pickup-to-delivery journey. It only supplies data and callbacks; every
/// screen is the existing volunteer UI.
class LiveVolunteerDashboard extends ConsumerStatefulWidget {
  const LiveVolunteerDashboard({super.key, this.onSwitchedToUserMode});

  /// Called after the volunteer confirmed "Switch to User".
  final VoidCallback? onSwitchedToUserMode;

  @override
  ConsumerState<LiveVolunteerDashboard> createState() =>
      _LiveVolunteerDashboardState();
}

class _LiveVolunteerDashboardState
    extends ConsumerState<LiveVolunteerDashboard> {
  static const _pollEvery = Duration(seconds: 1);
  bool _polling = false;

  final DeviceLocationService _location = DeviceLocationService();
  Timer? _poll;
  bool _loading = true;
  String? _loadError;
  VolunteerDashboardState _state = const VolunteerDashboardState();
  List<VolunteerTaskItem> _completed = const [];
  VolunteerApplicationRecord? _record;

  VolunteerTaskApiRepository get _api =>
      ref.read(volunteerTaskApiRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _record = _buildRecord();
    _load();
    _poll = Timer.periodic(_pollEvery, (_) => _refreshIfIdle());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  VolunteerApplicationRecord _buildRecord() {
    final session = ref.read(authSessionServiceProvider).state;
    final profile = RescueProfileRepository.instance.currentProfile;
    final name = (session.profile?.displayName ?? profile.name).trim();
    // The account's registered mobile (synced into the RescueLink profile).
    final phone = profile.contactNumber.trim();
    final now = DateTime.now();
    final userId = session.userId ?? '';
    return VolunteerApplicationRecord(
      applicationId: 'live-$userId',
      applicantName: name.isEmpty ? 'Volunteer' : name,
      maskedPhoneNumber: phone.isEmpty ? null : maskVolunteerPhone(phone),
      district: '',
      dsDivision: '',
      selectedSkills: const [],
      idType: VolunteerIdType.nic,
      submittedAt: now,
      status: VolunteerApplicationStatus.approved,
      volunteerId: userId.length >= 6
          ? 'VOL-${userId.substring(0, 6).toUpperCase()}'
          : 'VOL',
      approvedAt: now,
      hasApprovedVolunteerRole: true,
    );
  }

  Future<VolunteerDashboardState> _fetchState() async {
    final presence = await _api.getPresence();
    final mine = await _api.myTasks();
    final active = mine.active.isEmpty ? null : mine.active.first;
    var nearby = <VolunteerTaskItem>[];
    if (presence.isOnline && active == null) {
      nearby = [
        ...await _api.openTasks(
          latitude: presence.latitude,
          longitude: presence.longitude,
        ),
      ];
      // Newest donation first, so a donation posted just now is on top.
      nearby.sort((a, b) {
        final at = a.createdAt, bt = b.createdAt;
        if (at == null && bt == null) return 0;
        if (at == null) return 1;
        if (bt == null) return -1;
        return bt.compareTo(at);
      });
    }
    final today = DateTime.now();
    final completedToday = mine.completed
        .where(
          (t) =>
              t.deliveredAt != null &&
              t.deliveredAt!.year == today.year &&
              t.deliveredAt!.month == today.month &&
              t.deliveredAt!.day == today.day,
        )
        .length;
    _completed = mine.completed;
    final hasLocation = presence.latitude != null;
    return VolunteerDashboardState(
      availability: presence.isOnline
          ? VolunteerAvailabilityStatus.online
          : VolunteerAvailabilityStatus.offline,
      isCoordinatorServiceConnected: true,
      hasLocationPermission: hasLocation,
      isLiveLocationSharingActive: presence.isOnline && hasLocation,
      onlineSessionStartedAt: presence.onlineSinceUtc,
      completedToday: completedToday,
      activeTask: active,
      nearbyTasks: nearby,
    );
  }

  Future<void> _load() async {
    try {
      final next = await _fetchState();
      if (!mounted) return;
      setState(() {
        _state = next;
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = VolunteerTaskApiRepository.messageOf(
          error,
          fallback: 'Could not load your volunteer dashboard.',
        );
      });
    }
  }

  /// Refreshes nearby tasks while online, only when the dashboard itself is the visible screen.
  Future<void> _refreshIfIdle() async {
    if (!mounted || _loading || _polling) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (_state.availability != VolunteerAvailabilityStatus.online) return;
    // Ticks every second; skip while the previous check is still running.
    _polling = true;
    try {
      final next = await _fetchState();
      if (mounted) setState(() => _state = next);
    } catch (_) {
      // Keep the last known state; the next tick retries.
    } finally {
      _polling = false;
    }
  }

  // ----------------------------------------------------------------- helpers

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<VolunteerPickupLocationSample> _currentLocation() async {
    try {
      final fix = await _location.getCurrent();
      return VolunteerPickupLocationSample(
        latitude: fix.latitude,
        longitude: fix.longitude,
        accuracyMeters: fix.accuracyMeters,
        recordedAt: fix.capturedAt,
      );
    } on LocationCaptureException catch (e) {
      return VolunteerPickupLocationSample(
        isPermissionDenied:
            e.failure == LocationCaptureFailure.permissionDenied ||
            e.failure == LocationCaptureFailure.permissionDeniedForever,
        isUnavailable:
            e.failure != LocationCaptureFailure.permissionDenied &&
            e.failure != LocationCaptureFailure.permissionDeniedForever,
      );
    } catch (_) {
      return const VolunteerPickupLocationSample(isUnavailable: true);
    }
  }

  Future<bool> _setAvailability(bool goOnline) async {
    try {
      final fix = goOnline ? await _currentLocation() : null;
      await _api.setPresence(
        isOnline: goOnline,
        latitude: fix?.hasCoordinates == true ? fix!.latitude : null,
        longitude: fix?.hasCoordinates == true ? fix!.longitude : null,
      );
      final next = await _fetchState();
      if (mounted) setState(() => _state = next);
      return true;
    } catch (error) {
      _toast(
        VolunteerTaskApiRepository.messageOf(
          error,
          fallback: 'Could not change your availability. Please try again.',
        ),
      );
      return false;
    }
  }

  Future<VolunteerTaskItem?> _accept(VolunteerTaskItem task) async {
    try {
      return await _api.accept(task.id);
    } catch (error) {
      _toast(
        VolunteerTaskApiRepository.messageOf(
          error,
          fallback: 'Could not accept this task.',
        ),
      );
      unawaited(_load());
      return null;
    }
  }

  Future<VolunteerTaskItem?> _markArrivedAtPickup(
    VolunteerTaskItem task,
  ) async {
    final fix = await _currentLocation();
    if (!fix.hasCoordinates) {
      _toast('Turn on location to confirm that you have arrived.');
      return null;
    }
    try {
      return await _api.arrivedAtPickup(task.id, fix.latitude!, fix.longitude!);
    } catch (error) {
      _toast(VolunteerTaskApiRepository.messageOf(error));
      return null;
    }
  }

  Future<VolunteerPickupVerificationResult> _verifyPickup(
    VolunteerPickupVerificationRequest request,
  ) async {
    try {
      await ref
          .read(pickupCredentialApiRepositoryProvider)
          .verify(
            deliveryId: request.task.id,
            credentialType: request.isQrVerified ? 'qr' : 'otp',
            credential: request.enteredCode,
            confirmationOperationReference: request.idempotencyKey,
            items: [
              for (final e in request.items)
                {
                  'deliveryItemId': e.itemId,
                  'pickedUpQuantity': e.collectedQuantity,
                },
            ],
          );
      final updated = await _api.getTask(request.task.id);
      return VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.verified,
        updatedTask: updated,
        confirmation: VolunteerPickupCollectionConfirmation(
          taskId: request.task.id,
          volunteerId: request.volunteer.volunteerId ?? '',
          donorName: request.task.protectedDonorName ?? 'Donor',
          items: request.items,
          confirmedAt: DateTime.now(),
          idempotencyKey: request.idempotencyKey,
        ),
      );
    } catch (error) {
      final message = VolunteerTaskApiRepository.messageOf(error);
      final left = _triesLeft(message);
      final lower = message.toLowerCase();
      if (lower.contains('locked') || (left != null && left == 0)) {
        return VolunteerPickupVerificationResult(
          status: VolunteerPickupVerificationStatus.attemptsExhausted,
          remainingAttempts: 0,
          errorMessage: message,
        );
      }
      if (lower.contains('invalid pickup credential')) {
        return VolunteerPickupVerificationResult(
          status: VolunteerPickupVerificationStatus.incorrectCode,
          remainingAttempts: left,
          errorMessage: message,
        );
      }
      if (error is NetworkException || error is TimeoutException) {
        return VolunteerPickupVerificationResult(
          status: VolunteerPickupVerificationStatus.networkError,
          errorMessage: message,
        );
      }
      if (lower.contains('quantit')) {
        return VolunteerPickupVerificationResult(
          status: VolunteerPickupVerificationStatus.invalidQuantity,
          errorMessage: message,
        );
      }
      return VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.serviceUnavailable,
        errorMessage: lower.contains('no active pickup credential')
            ? 'Ask the donor to open their pickup screen so a code is generated.'
            : message,
      );
    }
  }

  Future<void> _startDelivery(
    BuildContext context,
    VolunteerTaskItem task,
  ) async {
    try {
      await _api.startDelivery(task.id);
    } catch (error) {
      _toast(VolunteerTaskApiRepository.messageOf(error));
      rethrow;
    }
  }

  Future<VolunteerTaskItem?> _markArrivedAtDestination(
    VolunteerTaskItem task,
    VolunteerPickupLocationSample location,
  ) async {
    var fix = location;
    if (!fix.hasCoordinates) fix = await _currentLocation();
    // Demo: no GPS validation. Without a GPS fix, report the destination point.
    if (!fix.hasCoordinates && task.hasDeliveryCoordinates) {
      fix = VolunteerPickupLocationSample(
        latitude: task.deliveryDestinationLatitude,
        longitude: task.deliveryDestinationLongitude,
        recordedAt: DateTime.now(),
      );
    }
    if (!fix.hasCoordinates) {
      _toast('Turn on location to confirm that you have arrived.');
      return null;
    }
    try {
      // A task resumed from My Tasks can still be "Collected" on the server
      // (Start Delivery was skipped); start it first. The server treats a
      // repeat start as a no-op.
      if (task.deliveryStage == VolunteerDeliveryStage.collected) {
        await _api.startDelivery(task.id);
      }
      return await _api.arrivedAtDestination(
        task.id,
        fix.latitude!,
        fix.longitude!,
      );
    } catch (error) {
      _toast(VolunteerTaskApiRepository.messageOf(error));
      return null;
    }
  }

  Future<VolunteerDeliveryVerificationResult> _verifyDelivery(
    VolunteerDeliveryVerificationRequest request,
  ) async {
    try {
      final updated = await _api.deliver(
        request.task.id,
        code: request.enteredCode,
        clientRequestId: request.idempotencyKey,
        items: {for (final e in request.items) e.itemId: e.deliveredQuantity},
      );
      final fresh = await _fetchState();
      if (mounted) setState(() => _state = fresh);
      return VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.verified,
        updatedTask: updated,
        updatedCompletedToday: fresh.completedToday,
        confirmation: VolunteerDeliveryConfirmation(
          taskId: request.task.id,
          volunteerId: request.volunteer.volunteerId ?? '',
          destinationName:
              request.task.deliveryDestinationName ?? 'Destination',
          recipientName: request.task.protectedRecipientName ?? 'Recipient',
          items: request.items,
          confirmedAt: DateTime.now(),
          idempotencyKey: request.idempotencyKey,
          hasPhotoEvidence: request.photoEvidence != null,
        ),
      );
    } catch (error) {
      final message = VolunteerTaskApiRepository.messageOf(error);
      final left = _triesLeft(message);
      final lower = message.toLowerCase();
      if (lower.contains('locked') || (left != null && left == 0)) {
        return VolunteerDeliveryVerificationResult(
          status: VolunteerDeliveryVerificationStatus.attemptsExhausted,
          remainingAttempts: 0,
          errorMessage: message,
        );
      }
      if (lower.contains('incorrect code')) {
        return VolunteerDeliveryVerificationResult(
          status: VolunteerDeliveryVerificationStatus.incorrectCode,
          remainingAttempts: left,
          errorMessage: message,
        );
      }
      if (lower.contains('arrive')) {
        return VolunteerDeliveryVerificationResult(
          status: VolunteerDeliveryVerificationStatus.notArrived,
          errorMessage: message,
        );
      }
      if (error is NetworkException || error is TimeoutException) {
        return VolunteerDeliveryVerificationResult(
          status: VolunteerDeliveryVerificationStatus.networkError,
          errorMessage: message,
        );
      }
      return VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.serviceUnavailable,
        errorMessage: message,
      );
    }
  }

  static int? _triesLeft(String message) {
    final match = RegExp(r'(\d+)\s+tr(?:y|ies)\s+left').firstMatch(message);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  // ------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_loadError!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _loadError = null;
                    });
                    _load();
                  },
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final profile = RescueProfileRepository.instance.currentProfile;
    return VolunteerHomeDashboardScreen(
      applicationRecord: _record!,
      initialLanguage: VolunteerLanguage.fromProfileName(
        profile.preferredLanguage,
      ),
      initialState: _state,
      completedTasks: _completed,
      onAvailabilityChangeRequested: _setAvailability,
      onRequestLiveLocationSharing: () async =>
          (await _currentLocation()).hasCoordinates,
      onAcceptTask: _accept,
      onDetectPickupLocation: _currentLocation,
      onMarkArrived: _markArrivedAtPickup,
      onVerifyPickupCode: _verifyPickup,
      onStartDelivery: _startDelivery,
      onDetectDeliveryLocation: _currentLocation,
      onMarkDeliveryArrived: _markArrivedAtDestination,
      onVerifyDeliveryCode: _verifyDelivery,
      onConfirmSwitchToUser: () async {
        try {
          await _api.setPresence(isOnline: false);
        } catch (_) {}
        return true;
      },
      onSwitchedToUserMode: widget.onSwitchedToUserMode,
    );
  }
}
