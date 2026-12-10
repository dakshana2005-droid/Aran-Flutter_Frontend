import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/theme/app_theme.dart';
import 'modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_active_delivery_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_approved_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_correction_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_submitted_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_confirm_delivery_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_delivery_completed_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_hub_handover_completed_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_hub_handover_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_identity_verification_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_incident_report_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_incident_report_sent_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_live_map_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_my_tasks_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_notifications_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_profile_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_registration_screen.dart';
import 'modules/rescuelink/volunteers/widgets/volunteer_email_otp_dialog.dart';
import 'modules/rescuelink/volunteers/widgets/volunteer_registration_chrome.dart';

/// Standalone development preview entry point for RescueLink LK
/// Volunteer Registration (VOL-01..VOL-07).
///
/// Launch directly in Mobile Preview Mode (DEV sidebar hidden by default):
/// `flutter run -d edge -t lib/rescuelink_volunteer_preview.dart`
///
/// Launch in Developer Testing Mode (with DEV sidebar):
/// `flutter run -d edge -t lib/rescuelink_volunteer_preview.dart --dart-define=VOLUNTEER_DEV_CONTROLS=true`
///
/// Launch in Simulated Mobile Journey Mode (no DEV sidebar):
/// `flutter run -d edge -t lib/rescuelink_volunteer_preview.dart --dart-define=VOLUNTEER_SIMULATE_JOURNEY=true`
///
/// NOTE: Simulated email OTP (`123456`), simulated application submission,
/// and simulated admin approval/withdrawal in this file are strictly isolated
/// to the development preview. Document & face capture use the live camera.
const bool kEnableVolunteerDevControls = bool.fromEnvironment(
  'VOLUNTEER_DEV_CONTROLS',
  defaultValue: false,
);

const bool kSimulateVolunteerJourney = bool.fromEnvironment(
  'VOLUNTEER_SIMULATE_JOURNEY',
  defaultValue: false,
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RescueLinkVolunteerPreviewApp());
}

/// Preview-only sample account matching the approved Volunteer_01 / Volunteer_02 references.
const VolunteerAccountSummary _previewSampleAccount = VolunteerAccountSummary(
  fullName: 'Suresh Kumar',
  phoneNumber: '+94 77 123 4521',
  email: 'kumar@gmail.com',
  isEmailVerified: false,
);

/// Preview-only simulated OTP session strictly isolated from production code.
class _PreviewSimulatedOtpController {
  static const String initialPreviewOtp = '123456';

  final Duration otpValidity;
  final DateTime Function() nowProvider;
  String _activeOtp = initialPreviewOtp;
  late DateTime _expiresAt;

  _PreviewSimulatedOtpController({
    this.otpValidity = const Duration(minutes: 5),
    DateTime Function()? nowProvider,
  }) : nowProvider = nowProvider ?? DateTime.now {
    _expiresAt = this.nowProvider().add(otpValidity);
  }

  String get activeOtp => _activeOtp;

  void issueInitial() {
    _activeOtp = initialPreviewOtp;
    _expiresAt = nowProvider().add(otpValidity);
  }

  String issueReplacement() {
    // Invalidate previous OTP whenever a new OTP is issued on resend.
    _activeOtp = _activeOtp == '123456' ? '654321' : '123456';
    _expiresAt = nowProvider().add(otpValidity);
    return _activeOtp;
  }

  Future<VolunteerOtpVerificationResult> verify(String enteredOtp) async {
    if (nowProvider().isAfter(_expiresAt)) {
      return const VolunteerOtpVerificationResult.expired();
    }
    if (enteredOtp == _activeOtp) {
      return const VolunteerOtpVerificationResult.verified();
    }
    return const VolunteerOtpVerificationResult.invalid();
  }
}

/// Preview-only simulated 6-digit donor handover verification & attempt limiter
/// strictly isolated from production Volunteer code.
class _PreviewSimulatedPickupVerifier {
  static const int maxPreviewAttempts = 3;
  static const String previewSimulatedHandoverCode = '123456';

  final DateTime Function() nowProvider;
  final Map<String, int> _remainingByTask = {};
  final Map<String, VolunteerPickupCollectionConfirmation>
      _confirmationsByTask = {};

  _PreviewSimulatedPickupVerifier({DateTime Function()? nowProvider})
      : nowProvider = nowProvider ?? DateTime.now;

  String _key(String taskId, String volunteerId) => '$volunteerId::$taskId';

  void reset() {
    _remainingByTask.clear();
    _confirmationsByTask.clear();
  }

  void clearTaskForVolunteer({
    required String taskId,
    required String volunteerId,
  }) {
    final k = _key(taskId, volunteerId);
    _remainingByTask.remove(k);
    _confirmationsByTask.remove(k);
  }

  VolunteerDonorCodeRecoveryResult recoverTask(
    String taskId, {
    String volunteerId = '',
  }) {
    _remainingByTask[_key(taskId, volunteerId)] = maxPreviewAttempts;
    return const VolunteerDonorCodeRecoveryResult(
      supported: true,
      didResetAttempts: true,
      remainingAttempts: maxPreviewAttempts,
      isSimulated: true,
      message:
          'DEV PREVIEW · Simulated code recovery completed (3 attempts restored). Simulated donor code: $previewSimulatedHandoverCode.',
    );
  }

  Future<VolunteerPickupVerificationResult> verifyAndConfirm(
    VolunteerPickupVerificationRequest request,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final task = request.task;
    final volunteerId = request.volunteer.volunteerId?.trim() ?? '';
    if (!request.volunteer.canAccessVolunteerDashboard ||
        !task.isAssigned ||
        volunteerId.isEmpty) {
      return const VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.unauthorized,
      );
    }

    final sessionKey = _key(task.id, volunteerId);
    final existing = _confirmationsByTask[sessionKey];
    if (existing != null) {
      if (existing.idempotencyKey == request.idempotencyKey) {
        return VolunteerPickupVerificationResult(
          status: VolunteerPickupVerificationStatus.verified,
          confirmation: existing,
          updatedTask: task.copyWith(
            pickupStage: VolunteerPickupStage.collected,
            verifiedAt: existing.confirmedAt,
            collectedAt: existing.confirmedAt,
            collectionConfirmation: existing,
          ),
        );
      }
      return VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.alreadyCollected,
        confirmation: existing,
        updatedTask: task.copyWith(
          pickupStage: VolunteerPickupStage.collected,
          verifiedAt: existing.confirmedAt,
          collectedAt: existing.confirmedAt,
          collectionConfirmation: existing,
        ),
      );
    }

    if (task.pickupStage == VolunteerPickupStage.collected ||
        task.collectionConfirmation != null) {
      return VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.alreadyCollected,
        confirmation: task.collectionConfirmation,
        updatedTask: task,
      );
    }

    if (request.items.isEmpty ||
        request.items.any((entry) => entry.collectedQuantity <= 0)) {
      return const VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.invalidQuantity,
      );
    }

    final currentRemaining =
        _remainingByTask.putIfAbsent(sessionKey, () => maxPreviewAttempts);
    if (currentRemaining <= 0) {
      return const VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.attemptsExhausted,
        remainingAttempts: 0,
      );
    }

    if (request.enteredCode.trim() != previewSimulatedHandoverCode) {
      final nextRemaining = currentRemaining - 1;
      _remainingByTask[sessionKey] = nextRemaining;
      if (nextRemaining <= 0) {
        return const VolunteerPickupVerificationResult(
          status: VolunteerPickupVerificationStatus.attemptsExhausted,
          remainingAttempts: 0,
        );
      }
      return VolunteerPickupVerificationResult(
        status: VolunteerPickupVerificationStatus.incorrectCode,
        remainingAttempts: nextRemaining,
      );
    }

    final confirmedAt = nowProvider();
    final confirmation = VolunteerPickupCollectionConfirmation(
      taskId: task.id,
      volunteerId: volunteerId,
      donorName: (task.protectedDonorName ?? 'Donor')
          .replaceFirst(RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false), ''),
      items: request.items,
      confirmedAt: confirmedAt,
      idempotencyKey: request.idempotencyKey,
      isSimulated: true,
    );
    _confirmationsByTask[sessionKey] = confirmation;
    _remainingByTask.remove(sessionKey);

    return VolunteerPickupVerificationResult(
      status: VolunteerPickupVerificationStatus.verified,
      confirmation: confirmation,
      updatedTask: task.copyWith(
        pickupStage: VolunteerPickupStage.collected,
        verifiedAt: confirmedAt,
        collectedAt: confirmedAt,
        collectionConfirmation: confirmation,
      ),
    );
  }
}

/// Preview-only simulated 6-digit recipient delivery verification & attempt limiter
/// strictly isolated from production Volunteer code and from donor pickup verification.
class _PreviewSimulatedDeliveryVerifier {
  static const int maxPreviewAttempts = 3;
  static const String previewSimulatedRecipientCode = '123456';

  final DateTime Function() nowProvider;
  final Map<String, int> _remainingByTask = {};
  final Map<String, VolunteerDeliveryConfirmation> _confirmationsByTask = {};
  int _completedCountToday = 0;

  _PreviewSimulatedDeliveryVerifier({DateTime Function()? nowProvider})
      : nowProvider = nowProvider ?? DateTime.now;

  void reset() {
    _remainingByTask.clear();
    _confirmationsByTask.clear();
    _completedCountToday = 0;
  }

  VolunteerRecipientRecoveryResult recoverTask(String taskId) {
    _remainingByTask[taskId] = maxPreviewAttempts;
    return const VolunteerRecipientRecoveryResult(
      supported: true,
      didResetAttempts: true,
      remainingAttempts: maxPreviewAttempts,
      isSimulated: true,
      message:
          'DEV PREVIEW · Simulated recipient code recovery completed (3 attempts restored). Simulated recipient code: $previewSimulatedRecipientCode.',
    );
  }

  Future<VolunteerDeliveryVerificationResult> verifyAndComplete(
    VolunteerDeliveryVerificationRequest request,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final task = request.task;
    final volunteerId = request.volunteer.volunteerId?.trim() ?? '';
    if (!request.volunteer.canAccessVolunteerDashboard ||
        !task.isAssigned ||
        volunteerId.isEmpty) {
      return const VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.unauthorized,
      );
    }

    if (task.deliveryStage.index < VolunteerDeliveryStage.arrived.index) {
      return const VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.notArrived,
      );
    }

    final existing = _confirmationsByTask[task.id];
    if (existing != null) {
      if (existing.idempotencyKey == request.idempotencyKey) {
        return VolunteerDeliveryVerificationResult(
          status: VolunteerDeliveryVerificationStatus.verified,
          confirmation: existing,
          updatedCompletedToday: _completedCountToday,
          updatedTask: task.copyWith(
            status: VolunteerTaskStatus.completed,
            deliveryStage: VolunteerDeliveryStage.delivered,
            deliveredAt: existing.confirmedAt,
            deliveryConfirmation: existing,
            isCompletedToday: true,
          ),
        );
      }
      return const VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.alreadyDelivered,
      );
    }

    if (request.items.isEmpty ||
        request.items.any((entry) => entry.deliveredQuantity <= 0)) {
      return const VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.invalidQuantity,
      );
    }

    final currentRemaining =
        _remainingByTask.putIfAbsent(task.id, () => maxPreviewAttempts);
    if (currentRemaining <= 0) {
      return const VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.attemptsExhausted,
        remainingAttempts: 0,
      );
    }

    if (request.enteredCode.trim() != previewSimulatedRecipientCode) {
      final nextRemaining = currentRemaining - 1;
      _remainingByTask[task.id] = nextRemaining;
      if (nextRemaining <= 0) {
        return const VolunteerDeliveryVerificationResult(
          status: VolunteerDeliveryVerificationStatus.attemptsExhausted,
          remainingAttempts: 0,
        );
      }
      return VolunteerDeliveryVerificationResult(
        status: VolunteerDeliveryVerificationStatus.incorrectCode,
        remainingAttempts: nextRemaining,
      );
    }

    final deliveredAt = nowProvider();
    final confirmation = VolunteerDeliveryConfirmation(
      taskId: task.id,
      volunteerId: volunteerId,
      destinationName: (task.deliveryDestinationName ??
              task.protectedDropoffAddress ??
              'Relief Centre')
          .replaceFirst(RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false), ''),
      recipientName: (task.protectedRecipientName ?? 'Recipient')
          .replaceFirst(RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false), ''),
      items: request.items,
      confirmedAt: deliveredAt,
      idempotencyKey: request.idempotencyKey,
      isSynced: true,
      isSimulated: true,
      hasPhotoEvidence: request.photoEvidence != null,
      photoFileName: request.photoEvidence?.fileName,
    );
    _confirmationsByTask[task.id] = confirmation;
    _completedCountToday += 1;

    return VolunteerDeliveryVerificationResult(
      status: VolunteerDeliveryVerificationStatus.verified,
      confirmation: confirmation,
      updatedCompletedToday: _completedCountToday,
      updatedTask: task.copyWith(
        status: VolunteerTaskStatus.completed,
        deliveryStage: VolunteerDeliveryStage.delivered,
        deliveredAt: deliveredAt,
        deliveryConfirmation: confirmation,
        isCompletedToday: true,
      ),
    );
  }
}

/// Preview-only simulated 6-digit hub coordinator handover verification &
/// attempt limiter strictly isolated from production code and from Donor/Local Delivery.
class _PreviewSimulatedHubHandoverVerifier {
  static const int maxPreviewAttempts = 3;
  static const String previewSimulatedCoordinatorCode = '123456';

  final DateTime Function() nowProvider;
  final Map<String, int> _remainingByTask = {};
  final Map<String, VolunteerHubHandoverConfirmation> _confirmationsByTask = {};

  _PreviewSimulatedHubHandoverVerifier({DateTime Function()? nowProvider})
      : nowProvider = nowProvider ?? DateTime.now;

  void reset() {
    _remainingByTask.clear();
    _confirmationsByTask.clear();
  }

  VolunteerHubHandoverRecoveryResult recoverTask(String taskId) {
    _remainingByTask[taskId] = maxPreviewAttempts;
    return const VolunteerHubHandoverRecoveryResult(
      supported: true,
      didResetAttempts: true,
      remainingAttempts: maxPreviewAttempts,
      isSimulated: true,
      message:
          'DEV PREVIEW · Simulated coordinator code recovery completed (3 attempts restored). Simulated coordinator code: $previewSimulatedCoordinatorCode.',
    );
  }

  Future<VolunteerHubHandoverVerificationResult> verifyAndComplete(
    VolunteerHubHandoverVerificationRequest request,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final task = request.task;
    final volunteerId = request.volunteer.volunteerId?.trim() ?? '';
    if (!request.volunteer.canAccessVolunteerDashboard ||
        !task.isAssigned ||
        volunteerId.isEmpty) {
      return const VolunteerHubHandoverVerificationResult(
        status: VolunteerHubHandoverVerificationStatus.unauthorized,
      );
    }

    if (task.deliveryStage.index < VolunteerDeliveryStage.arrived.index) {
      return const VolunteerHubHandoverVerificationResult(
        status: VolunteerHubHandoverVerificationStatus.notArrived,
      );
    }

    if (request.photoEvidence.bytes.isEmpty) {
      return const VolunteerHubHandoverVerificationResult(
        status: VolunteerHubHandoverVerificationStatus.missingPhoto,
      );
    }

    final existing = _confirmationsByTask[task.id];
    if (existing != null) {
      if (existing.idempotencyKey == request.idempotencyKey) {
        return VolunteerHubHandoverVerificationResult(
          status: VolunteerHubHandoverVerificationStatus.verified,
          confirmation: existing,
          updatedTask: task.copyWith(
            status: VolunteerTaskStatus.completed,
            deliveryStage: VolunteerDeliveryStage.delivered,
            deliveredAt: existing.confirmedAt,
            hubHandoverConfirmation: existing,
            isCompletedToday: true,
          ),
        );
      }
      return const VolunteerHubHandoverVerificationResult(
        status: VolunteerHubHandoverVerificationStatus.alreadyHandedOver,
      );
    }

    if (request.items.isEmpty ||
        request.items.any((entry) => entry.deliveredQuantity <= 0)) {
      return const VolunteerHubHandoverVerificationResult(
        status: VolunteerHubHandoverVerificationStatus.invalidQuantity,
      );
    }

    final currentRemaining =
        _remainingByTask.putIfAbsent(task.id, () => maxPreviewAttempts);
    if (currentRemaining <= 0) {
      return const VolunteerHubHandoverVerificationResult(
        status: VolunteerHubHandoverVerificationStatus.attemptsExhausted,
        remainingAttempts: 0,
      );
    }

    if (request.enteredCode.trim() != previewSimulatedCoordinatorCode) {
      final nextRemaining = currentRemaining - 1;
      _remainingByTask[task.id] = nextRemaining;
      if (nextRemaining <= 0) {
        return const VolunteerHubHandoverVerificationResult(
          status: VolunteerHubHandoverVerificationStatus.attemptsExhausted,
          remainingAttempts: 0,
        );
      }
      return VolunteerHubHandoverVerificationResult(
        status: VolunteerHubHandoverVerificationStatus.incorrectCode,
        remainingAttempts: nextRemaining,
      );
    }

    final confirmedAt = nowProvider();
    final confirmation = VolunteerHubHandoverConfirmation(
      taskId: task.id,
      volunteerId: volunteerId,
      hubName: (task.deliveryDestinationName ??
              task.protectedDropoffAddress ??
              'Relief Hub')
          .replaceFirst(RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false), ''),
      coordinatorName: (task.protectedHubCoordinatorName ?? 'Coordinator')
          .replaceFirst(RegExp(r'^DEV PREVIEW\s*·\s*', caseSensitive: false), ''),
      items: request.items,
      confirmedAt: confirmedAt,
      idempotencyKey: request.idempotencyKey,
      isSynced: true,
      isSimulated: true,
      photoFileName: request.photoEvidence.fileName,
    );
    _confirmationsByTask[task.id] = confirmation;

    return VolunteerHubHandoverVerificationResult(
      status: VolunteerHubHandoverVerificationStatus.verified,
      confirmation: confirmation,
      updatedTask: task.copyWith(
        status: VolunteerTaskStatus.completed,
        deliveryStage: VolunteerDeliveryStage.delivered,
        deliveredAt: confirmedAt,
        hubHandoverConfirmation: confirmation,
        isCompletedToday: true,
      ),
    );
  }
}

class RescueLinkVolunteerPreviewApp extends StatefulWidget {
  final int resendCooldownSeconds;
  final Duration otpValidityDuration;
  final DateTime Function()? nowProvider;
  final VolunteerDocumentPickerCallback? onPickDocumentImage;
  final VolunteerFaceCaptureCallback? onCaptureFacePhoto;
  final bool showDevControls;
  final bool simulateJourney;

  const RescueLinkVolunteerPreviewApp({
    super.key,
    this.resendCooldownSeconds = 60,
    this.otpValidityDuration = const Duration(minutes: 5),
    this.nowProvider,
    this.onPickDocumentImage,
    this.onCaptureFacePhoto,
    this.showDevControls = kEnableVolunteerDevControls,
    this.simulateJourney = kSimulateVolunteerJourney,
  });

  @override
  State<RescueLinkVolunteerPreviewApp> createState() =>
      _RescueLinkVolunteerPreviewAppState();
}

class _RescueLinkVolunteerPreviewAppState
    extends State<RescueLinkVolunteerPreviewApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final ValueNotifier<VolunteerApplicationRecord?> _submittedRecordNotifier =
      ValueNotifier<VolunteerApplicationRecord?>(null);
  final ValueNotifier<VolunteerPickupLocationSample?>
      _simulatedPickupLocationNotifier =
      ValueNotifier<VolunteerPickupLocationSample?>(null);
  final ValueNotifier<VolunteerPickupLocationSample?>
      _simulatedDeliveryLocationNotifier =
      ValueNotifier<VolunteerPickupLocationSample?>(null);
  late final _PreviewSimulatedOtpController _previewOtpController;
  late final _PreviewSimulatedPickupVerifier _previewPickupVerifier;
  late final _PreviewSimulatedDeliveryVerifier _previewDeliveryVerifier;
  late final _PreviewSimulatedHubHandoverVerifier _previewHubHandoverVerifier;
  final Map<String, VolunteerIncidentReportRecord> _previewIncidentReports =
      {};
  VolunteerApplicationRecord? _submittedRecord;
  VolunteerTaskItem? _activePreviewTask;
  Timer? _simulatedApprovalTimer;

  bool get _useSimulatedPreviewServices =>
      widget.showDevControls || widget.simulateJourney;

  @override
  void initState() {
    super.initState();
    _previewOtpController = _PreviewSimulatedOtpController(
      otpValidity: widget.otpValidityDuration,
      nowProvider: widget.nowProvider,
    );
    _previewPickupVerifier = _PreviewSimulatedPickupVerifier(
      nowProvider: widget.nowProvider,
    );
    _previewDeliveryVerifier = _PreviewSimulatedDeliveryVerifier(
      nowProvider: widget.nowProvider,
    );
    _previewHubHandoverVerifier = _PreviewSimulatedHubHandoverVerifier(
      nowProvider: widget.nowProvider,
    );
  }

  @override
  void dispose() {
    _simulatedApprovalTimer?.cancel();
    _submittedRecordNotifier.dispose();
    _simulatedPickupLocationNotifier.dispose();
    _simulatedDeliveryLocationNotifier.dispose();
    super.dispose();
  }

  VolunteerNotificationFeedState _buildPreviewNotificationsFeed(
    VolunteerApplicationRecord record,
  ) {
    final now = widget.nowProvider?.call() ?? DateTime.now();
    return VolunteerNotificationFeedState(
      lastUpdated: now,
      isSavedOnPhone: false,
      isSimulated: true,
      items: [
        VolunteerNotificationItem(
          id: 'notif_alert_1',
          kind: VolunteerNotificationKind.disasterAlert,
          category: VolunteerNotificationCategory.alerts,
          title: 'Heavy rainfall warning',
          body:
              '${record.district} district · Valid until 6:00 PM today',
          officialSource: 'Source: Department of Meteorology (DEV PREVIEW)',
          timestamp: now.subtract(const Duration(minutes: 30)),
          timeLabel: '30 min',
          isUnread: true,
          isSimulated: true,
        ),
        VolunteerNotificationItem(
          id: 'notif_sec_1',
          kind: VolunteerNotificationKind.accountSecurity,
          category: VolunteerNotificationCategory.system,
          title: 'New sign-in on your account',
          body: 'Signed in from a new device in Colombo.',
          timestamp: now.subtract(const Duration(minutes: 12)),
          timeLabel: '12 min',
          isUnread: true,
          isSimulated: true,
          supportsNotMeAction: true,
        ),
        VolunteerNotificationItem(
          id: 'notif_task_1',
          kind: VolunteerNotificationKind.newDonationTask,
          category: VolunteerNotificationCategory.tasks,
          title: 'New donation task',
          body: '20 food packs · ${record.dsDivision} · 1.8 km.',
          timestamp: now.subtract(const Duration(minutes: 5)),
          timeLabel: '5 min',
          isUnread: true,
          isSimulated: true,
          isTaskAvailable: true,
        ),
        VolunteerNotificationItem(
          id: 'notif_done_1',
          kind: VolunteerNotificationKind.deliveryCompleted,
          category: VolunteerNotificationCategory.tasks,
          title: 'Delivery completed',
          body: 'Task DN-4082 was verified by the server.',
          timestamp: now.subtract(const Duration(hours: 1)),
          timeLabel: '1 h',
          isUnread: false,
          isSimulated: true,
        ),
      ],
    );
  }

  VolunteerLiveMapSnapshot _buildPreviewMapSnapshot(
    VolunteerApplicationRecord record,
  ) {
    final now = widget.nowProvider?.call() ?? DateTime.now();
    return VolunteerLiveMapSnapshot(
      volunteerLatitude: 9.6640,
      volunteerLongitude: 80.0245,
      lastUpdated: now,
      isSimulated: true,
      items: [
        VolunteerLiveMapItem(
          id: 'preview_task_1',
          kind: VolunteerMapLocationKind.donation,
          title: 'Food packs · ${record.district}',
          approximateArea: '${record.dsDivision}, ${record.district}',
          subtitle:
              '20 packs · approx. area. Exact address after you accept.',
          latitude: 9.6695,
          longitude: 80.0310,
          distanceKm: 1.8,
          estimatedMinutes: 6,
          isUrgent: true,
          isSimulated: true,
        ),
        VolunteerLiveMapItem(
          id: 'preview_hub_1',
          kind: VolunteerMapLocationKind.hub,
          title: 'Relief hub · ${record.dsDivision}',
          approximateArea: '${record.dsDivision}, ${record.district}',
          subtitle: 'Open · accepts food & medical',
          latitude: 9.6625,
          longitude: 80.0320,
          distanceKm: 2.4,
          estimatedMinutes: 8,
          hubAcceptsLabel: 'Accepts: food packs, medical supplies',
          hubHoursLabel: 'Open 24 hours',
          isSimulated: true,
        ),
        VolunteerLiveMapItem(
          id: 'preview_incident_1',
          kind: VolunteerMapLocationKind.incident,
          title: 'Flooding · ${record.dsDivision} Bridge',
          approximateArea: '${record.dsDivision}, ${record.district}',
          subtitle: 'Road partially flooded · verified ground report',
          latitude: 9.6590,
          longitude: 80.0205,
          distanceKm: 1.1,
          isVerifiedIncident: true,
          incidentSeverity: VolunteerIncidentSeverity.high,
          isSimulated: true,
        ),
      ],
    );
  }

  VolunteerApplicationRecord _buildDefaultPreviewApprovedRecord() {
    final existing = _submittedRecord;
    if (existing != null && existing.canAccessVolunteerDashboard) {
      return existing;
    }
    final now = widget.nowProvider?.call() ?? DateTime.now();
    return VolunteerApplicationRecord(
      applicationId: 'RL-PREVIEW-APP-01',
      applicantName: _previewSampleAccount.fullName,
      maskedPhoneNumber: _previewSampleAccount.phoneNumber,
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['First aid / Medical', 'Driving'],
      availability: 'Anytime',
      travelDistance: 'Up to 25 km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: now.subtract(const Duration(days: 2)),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'RL-VOL-0482',
      approvedAt: now.subtract(const Duration(days: 1)),
      hasApprovedVolunteerRole: true,
      isSimulatedPreview: true,
    );
  }

  VolunteerTaskItem _buildPreviewCollectedDeliveryTask({
    VolunteerDeliveryStage stage = VolunteerDeliveryStage.onTheWay,
  }) {
    final now = widget.nowProvider?.call() ?? DateTime.now();
    final collectedAt = DateTime(now.year, now.month, now.day, 9, 58);
    final deliveredAt = DateTime(now.year, now.month, now.day, 10, 21);
    final collectionConfirmation = VolunteerPickupCollectionConfirmation(
      taskId: 'preview_task_1',
      volunteerId: 'RL-VOL-0482',
      donorName: 'R. Thivakaran',
      items: const [
        VolunteerCollectionQuantityEntry(
          itemId: 'item_1',
          itemName: 'food packs',
          unit: 'food packs',
          expectedQuantity: 20,
          collectedQuantity: 20,
        ),
      ],
      confirmedAt: collectedAt,
      idempotencyKey: 'preview-pickup-dn-4082',
      isSimulated: true,
    );

    final deliveryConfirmation = stage == VolunteerDeliveryStage.delivered
        ? VolunteerDeliveryConfirmation(
            taskId: 'preview_task_1',
            volunteerId: 'RL-VOL-0482',
            destinationName: 'Jaffna Relief Centre',
            recipientName: 'R. Anushan',
            items: const [
              VolunteerDeliveryQuantityEntry(
                itemId: 'item_1',
                itemName: 'food packs',
                unit: 'food packs',
                collectedQuantity: 20,
                deliveredQuantity: 20,
              ),
            ],
            confirmedAt: deliveredAt,
            idempotencyKey: 'preview-delivery-dn-4082',
            isSynced: true,
            isSimulated: true,
          )
        : null;

    return VolunteerTaskItem(
      id: 'preview_task_1',
      title: 'Local delivery',
      generalArea: 'Jaffna',
      category: VolunteerTaskCategory.donationPickup,
      distanceLabel: '2.4 km',
      timeAgoLabel: '5 min ago',
      referenceCode: 'Task DN-4082',
      quantityAndWeightLabel: '20 food packs · about 10 kg',
      priority: VolunteerTaskPriority.urgent,
      deliveryMethod: VolunteerDeliveryMethod.localDelivery,
      status: stage == VolunteerDeliveryStage.delivered
          ? VolunteerTaskStatus.completed
          : VolunteerTaskStatus.assigned,
      requiredSkills: const ['First Aid'],
      requiredVehicleLabel: 'van or three-wheeler',
      completionWindow: const Duration(hours: 2),
      pickupWindowLabel: 'Today, 10 AM – 12 PM',
      protectedDonorName: 'DEV PREVIEW · R. Thivakaran',
      protectedPickupAddress: 'DEV PREVIEW · Collection Point A, Jaffna',
      protectedDropoffAddress: 'Jaffna Relief Centre',
      deliveryDestinationName: 'Jaffna Relief Centre',
      deliveryDestinationAddress: 'Hospital Road, Jaffna',
      deliveryDestinationLatitude: 9.6685,
      deliveryDestinationLongitude: 80.0205,
      protectedRecipientName: 'R. Anushan',
      protectedRecipientPhone: 'DEV PREVIEW · 077 234 5678',
      deliveryDistanceLabel: '3.2 km',
      deliveryEtaLabel: 'about 15 min',
      isDeliveryRoutingSimulated: true,
      protectedContactPhone: 'DEV PREVIEW · 077 456 7890',
      pickupLatitude: 9.6615,
      pickupLongitude: 80.0255,
      pickupStage: VolunteerPickupStage.collected,
      collectedAt: collectedAt,
      collectionConfirmation: collectionConfirmation,
      deliveryStage: stage,
      deliveryArrivedAt: stage.index >= VolunteerDeliveryStage.arrived.index
          ? now
          : null,
      deliveredAt: stage == VolunteerDeliveryStage.delivered ? deliveredAt : null,
      deliveryConfirmation: deliveryConfirmation,
      isAssigned: true,
      isFreeService: true,
      isSimulatedPreviewData: true,
    );
  }

  void _setSubmittedRecord(VolunteerApplicationRecord? record) {
    _submittedRecordNotifier.value = record;
    setState(() {
      _submittedRecord = record;
    });
  }

  Future<bool> _openSimulatedOtpPopup(
    BuildContext context,
    VolunteerAccountSummary account,
  ) async {
    _previewOtpController.issueInitial();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'DEV PREVIEW: Simulated OTP is 123456 (no real email sent).',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF0A2248),
          duration: Duration(seconds: 4),
        ),
      );

    final activeLanguage = VolunteerLanguage.fromProfileName(
      RescueProfileRepository.instance.currentProfile.preferredLanguage,
    );
    final l10n = VolunteerRegistrationL10n(activeLanguage);
    return showVolunteerEmailOtpDialog(
      context: context,
      l10n: l10n,
      maskedEmail: account.maskedEmail,
      resendCooldownSeconds: widget.resendCooldownSeconds,
      otpValidityDuration: widget.otpValidityDuration,
      nowProvider: widget.nowProvider,
      onVerifyOtp: _previewOtpController.verify,
      onResendOtp: () async {
        final nextCode = _previewOtpController.issueReplacement();
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'DEV PREVIEW: Previous OTP invalidated. New simulated OTP: $nextCode (no real email sent).',
                ),
                behavior: SnackBarBehavior.floating,
                backgroundColor: const Color(0xFF0A2248),
                duration: const Duration(seconds: 4),
              ),
            );
        }
        return true;
      },
    );
  }

  Future<VolunteerApplicationRecord?> _submitApplicationInPreview(
    VolunteerPersonalDetailsData personal,
    VolunteerSkillsAvailabilityData skills,
    VolunteerIdentityVerificationData identity,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final record = VolunteerApplicationRecord(
      applicationId: 'PREVIEW-${DateTime.now().millisecondsSinceEpoch}',
      applicantName: personal.account.fullName,
      maskedPhoneNumber: maskVolunteerPhone(personal.account.phoneNumber),
      district: personal.district,
      dsDivision: personal.dsDivision,
      selectedSkills: skills.selectedSkills.toList(growable: false),
      availability: skills.availability,
      travelDistance: skills.travelDistance,
      idType: identity.idType,
      maskedDocumentNumber: maskVolunteerDocumentNumber(
        identity.normalizedDocumentNumber,
      ),
      submittedAt: widget.nowProvider?.call() ?? DateTime.now(),
      status: VolunteerApplicationStatus.pendingAdminReview,
      isSimulatedPreview: true,
    );
    if (mounted) {
      final currentProfile = RescueProfileRepository.instance.currentProfile;
      RescueProfileRepository.instance.updateProfile(
        currentProfile.copyWith(
          name: currentProfile.hasName
              ? currentProfile.name
              : personal.account.fullName,
          contactNumber: currentProfile.hasContactNumber
              ? currentProfile.contactNumber
              : personal.account.phoneNumber,
        ),
      );
      _setSubmittedRecord(record);
      if (widget.simulateJourney && !widget.showDevControls) {
        _simulatedApprovalTimer?.cancel();
        _simulatedApprovalTimer = Timer(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          final latest = _submittedRecord;
          if (latest == null ||
              latest.applicationId != record.applicationId ||
              latest.canAccessVolunteerDashboard) {
            return;
          }
          _simulateAdminApprovalInPreview(latest);
        });
      }
    }
    return record;
  }

  Future<bool> _withdrawApplicationInPreview(
    VolunteerApplicationRecord record,
  ) async {
    _simulatedApprovalTimer?.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (mounted) {
      _setSubmittedRecord(null);
    }
    _navKey.currentState?.popUntil((route) => route.isFirst);
    return true;
  }

  void _handlePreviewGoToHome() {
    final navContext = _navKey.currentContext;
    if (navContext != null && navContext.mounted) {
      ScaffoldMessenger.maybeOf(navContext)?.clearSnackBars();
    }
    RescueLinkHomeScreen.selectTab(0);
    _navKey.currentState?.popUntil((route) => route.isFirst);
  }

  void _simulateAdminApprovalInPreview(VolunteerApplicationRecord pending) {
    final approvedAt = widget.nowProvider?.call() ?? DateTime.now();
    final approvedRecord = pending.copyWith(
      status: VolunteerApplicationStatus.approved,
      approvedAt: approvedAt,
      volunteerId: 'RL-SIM-0482',
      hasApprovedVolunteerRole: true,
      clearReviewFeedback: true,
    );
    _setSubmittedRecord(approvedRecord);
    _openApprovedPreviewScreen(approvedRecord);
  }

  void _simulateCorrectionRequestInPreview(VolunteerApplicationRecord pending) {
    final reviewedAt = widget.nowProvider?.call() ?? DateTime.now();
    final correctionRecord = pending.copyWith(
      status: VolunteerApplicationStatus.correctionRequired,
      hasApprovedVolunteerRole: false,
      reviewFeedback: VolunteerApplicationReviewFeedback(
        adminMessage:
            'The back side of your NIC photo is blurry and the number can\'t be read. Please retake it in good light.',
        reviewedAt: reviewedAt,
        requirementsToFix: const [
          VolunteerCorrectionRequirement(
            itemType: VolunteerCorrectionItemType.backDocument,
            reason: 'Photo unclear',
          ),
        ],
        acceptedItems: const [
          VolunteerAcceptedItemType.personalDetails,
        ],
      ),
    );
    _setSubmittedRecord(correctionRecord);
    _openCorrectionPreviewScreen(correctionRecord);
  }

  Future<VolunteerApplicationRecord?> _resubmitCorrectionsInPreview(
    VolunteerApplicationRecord current,
    Map<VolunteerCorrectionItemType, VolunteerPickedImage> updatedFiles,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final pendingAgain = current.copyWith(
      status: VolunteerApplicationStatus.pendingAdminReview,
      hasApprovedVolunteerRole: false,
      clearReviewFeedback: true,
    );
    if (mounted) {
      _setSubmittedRecord(pendingAgain);
    }
    return pendingAgain;
  }

  void _openCorrectionPreviewScreen(VolunteerApplicationRecord correctionRecord) {
    final activeLanguage = VolunteerLanguage.fromProfileName(
      RescueProfileRepository.instance.currentProfile.preferredLanguage,
    );
    _navKey.currentState?.push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-application-correction'),
        builder: (_) => VolunteerApplicationCorrectionScreen(
          applicationRecord: correctionRecord,
          initialLanguage: activeLanguage,
          onCloseToHome: _handlePreviewGoToHome,
          onResubmitCorrections: _resubmitCorrectionsInPreview,
          onOpenVolunteerDashboard: () =>
              _openDashboardPreviewScreen(_submittedRecord ?? correctionRecord),
          onWithdrawApplication: _withdrawApplicationInPreview,
        ),
      ),
    );
  }

  void _openApprovedPreviewScreen(VolunteerApplicationRecord approvedRecord) {
    final activeLanguage = VolunteerLanguage.fromProfileName(
      RescueProfileRepository.instance.currentProfile.preferredLanguage,
    );
    _navKey.currentState?.push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-application-approved'),
        builder: (_) => VolunteerApplicationApprovedScreen(
          applicationRecord: approvedRecord,
          initialLanguage: activeLanguage,
          onCloseToHome: _handlePreviewGoToHome,
          onOpenVolunteerDashboard: () =>
              _openDashboardPreviewScreen(approvedRecord),
        ),
      ),
    );
  }

  void _openDashboardPreviewScreen(VolunteerApplicationRecord approvedRecord) {
    final activeLanguage = VolunteerLanguage.fromProfileName(
      RescueProfileRepository.instance.currentProfile.preferredLanguage,
    );
    final areaLabel = approvedRecord.dsDivision.trim().isNotEmpty
        ? approvedRecord.dsDivision.trim()
        : approvedRecord.district;

    _navKey.currentState?.push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-home-dashboard'),
        builder: (_) => VolunteerHomeDashboardScreen(
          applicationRecord: approvedRecord,
          initialLanguage: activeLanguage,
          initialState: VolunteerDashboardState(
            availability: VolunteerAvailabilityStatus.offline,
            completedToday: 0,
            activeTask: null,
            verifiedAlert: VolunteerAlertSummary(
              id: 'preview_alert_1',
              title: 'DEV PREVIEW · Flood alert · $areaLabel',
              subtitle: 'Simulated preview alert for UI verification',
            ),
            nearbyTasks: [
              VolunteerTaskItem(
                id: 'preview_task_1',
                title: 'DEV PREVIEW · Food packs',
                generalArea: areaLabel,
                category: VolunteerTaskCategory.donationPickup,
                distanceLabel: '2.4 km',
                timeAgoLabel: '5 min ago',
                referenceCode: 'Task DN-4082',
                quantityAndWeightLabel: '20 food packs · about 10 kg',
                priority: VolunteerTaskPriority.urgent,
                deliveryMethod: VolunteerDeliveryMethod.localDelivery,
                requiredSkills: const ['First aid / Medical'],
                requiredVehicleLabel: 'van or three-wheeler',
                completionWindow: const Duration(hours: 2),
                pickupWindowLabel: 'Today, 10 AM – 12 PM',
                protectedDonorName: 'DEV PREVIEW · R. Thivakaran',
                protectedPickupAddress:
                    'DEV PREVIEW · Collection Point A, $areaLabel',
                protectedDropoffAddress: 'Jaffna Relief Centre',
                deliveryDestinationName: 'Jaffna Relief Centre',
                deliveryDestinationAddress: 'Hospital Road, Jaffna',
                deliveryDestinationLatitude: 9.6685,
                deliveryDestinationLongitude: 80.0205,
                protectedRecipientName: 'R. Anushan',
                protectedRecipientPhone: 'DEV PREVIEW · 077 234 5678',
                deliveryDistanceLabel: '3.2 km',
                deliveryEtaLabel: 'about 15 min',
                isDeliveryRoutingSimulated: true,
                protectedContactPhone: 'DEV PREVIEW · 077 456 7890',
                pickupLatitude: 9.6615,
                pickupLongitude: 80.0255,
                isSimulatedPreviewData: true,
              ),
              VolunteerTaskItem(
                id: 'preview_task_2',
                title: 'DEV PREVIEW · Family ration donation pickup',
                generalArea: approvedRecord.district,
                category: VolunteerTaskCategory.donationPickup,
                distanceLabel: '4.1 km',
                timeAgoLabel: '12 min ago',
                referenceCode: 'Task PREVIEW-4091',
                quantityAndWeightLabel: '12 parcels · about 18 kg',
                priority: VolunteerTaskPriority.normal,
                deliveryMethod: VolunteerDeliveryMethod.hubTransfer,
                requiredSkills: const [],
                completionWindow: const Duration(hours: 3),
                pickupWindowLabel: 'Today, 2 PM – 4 PM',
                protectedDonorName: 'DEV PREVIEW · M. Silva',
                protectedPickupAddress:
                    'DEV PREVIEW · Donor House, ${approvedRecord.district}',
                protectedDropoffAddress:
                    'DEV PREVIEW · District Hub, ${approvedRecord.district}',
                deliveryDestinationName:
                    'DEV PREVIEW · District Hub, ${approvedRecord.district}',
                deliveryDestinationAddress:
                    'Main Relief Hub, ${approvedRecord.district}',
                deliveryDestinationLatitude: 9.6742,
                deliveryDestinationLongitude: 80.0292,
                protectedRecipientName: 'DEV PREVIEW · S. Fernando',
                protectedHubCoordinatorName: 'DEV PREVIEW · K. Nirmalan',
                protectedHubCoordinatorPhone: 'DEV PREVIEW · 077 345 6789',
                deliveryDistanceLabel: '5.4 km',
                deliveryEtaLabel: 'about 22 min',
                isDeliveryRoutingSimulated: true,
                protectedContactPhone: 'DEV PREVIEW · +94 77 000 0001',
                pickupLatitude: 9.6650,
                pickupLongitude: 80.0300,
                isSimulatedPreviewData: true,
              ),
            ],
            unreadNotificationCount: 1,
          ),
          nowProvider: widget.nowProvider,
          simulatedPickupLocationListenable: _useSimulatedPreviewServices
              ? _simulatedPickupLocationNotifier
              : null,
          onDetectPickupLocation: _useSimulatedPreviewServices
              ? () async =>
                  _simulatedPickupLocationNotifier.value ??
                  VolunteerPickupLocationSample(
                    latitude: 9.6710,
                    longitude: 80.0350,
                    accuracyMeters: 15,
                    recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                    isSimulated: true,
                  )
              : null,
          onNavigateToPickup: (task) async {
            final navContext = _navKey.currentContext;
            if (navContext != null && navContext.mounted) {
              ScaffoldMessenger.maybeOf(navContext)?.showSnackBar(
                SnackBar(
                  content: Text(
                    'DEV PREVIEW · Simulated map navigation for ${task.referenceCode ?? task.id}',
                  ),
                ),
              );
            }
            if (widget.simulateJourney && task.hasPickupCoordinates) {
              _simulatedPickupLocationNotifier.value =
                  VolunteerPickupLocationSample(
                latitude: task.pickupLatitude! + 0.00036,
                longitude: task.pickupLongitude,
                accuracyMeters: 10,
                recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                isSimulated: true,
              );
            }
            return true;
          },
          onMarkArrived: (task) async {
            await Future<void>.delayed(const Duration(milliseconds: 180));
            return task.copyWith(
              pickupStage: VolunteerPickupStage.arrived,
              arrivedAt: widget.nowProvider?.call() ?? DateTime.now(),
            );
          },
          onCallDonor: (phone) async {
            final navContext = _navKey.currentContext;
            if (navContext != null && navContext.mounted) {
              ScaffoldMessenger.maybeOf(navContext)?.showSnackBar(
                SnackBar(
                  content: Text('DEV PREVIEW · Simulated dialer for $phone'),
                ),
              );
            }
            return true;
          },
          onIssueQrToken: (volunteer, task) async {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            final now = widget.nowProvider?.call() ?? DateTime.now();
            return VolunteerPickupQrToken(
              qrPayload:
                  'RESCUELINK:PREVIEW:VOL:${volunteer.volunteerId}:TASK:${task.id}:${now.millisecondsSinceEpoch}',
              taskId: task.id,
              volunteerId: volunteer.volunteerId ?? 'RL-SIM-0482',
              issuedAt: now,
              expiresAt: now.add(const Duration(seconds: 45)),
              isSimulated: true,
            );
          },
          onVerifyPickupCode: _previewPickupVerifier.verifyAndConfirm,
          onRequestDonorCodeRecovery: (volunteer, task) async =>
              _previewPickupVerifier.recoverTask(
            task.id,
            volunteerId: volunteer.volunteerId?.trim() ?? '',
          ),
          simulatedDeliveryLocationListenable: _useSimulatedPreviewServices
              ? _simulatedDeliveryLocationNotifier
              : null,
          onDetectDeliveryLocation: _useSimulatedPreviewServices
              ? () async =>
                  _simulatedDeliveryLocationNotifier.value ??
                  VolunteerPickupLocationSample(
                    latitude: 9.6850,
                    longitude: 80.0450,
                    accuracyMeters: 15,
                    recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                    isSimulated: true,
                  )
              : null,
          onStartDeliveryNavigation: (task) async {
            final navContext = _navKey.currentContext;
            if (navContext != null && navContext.mounted) {
              ScaffoldMessenger.maybeOf(navContext)?.showSnackBar(
                SnackBar(
                  content: Text(
                    'DEV PREVIEW · Simulated delivery navigation for ${task.referenceCode ?? task.id}',
                  ),
                ),
              );
            }
            if (widget.simulateJourney && task.hasDeliveryCoordinates) {
              _simulatedDeliveryLocationNotifier.value =
                  VolunteerPickupLocationSample(
                latitude: task.deliveryDestinationLatitude,
                longitude: task.deliveryDestinationLongitude,
                accuracyMeters: 10,
                recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                isSimulated: true,
              );
            }
            return true;
          },
          onMarkDeliveryArrived: (task, _) async {
            await Future<void>.delayed(const Duration(milliseconds: 180));
            final updated = task.copyWith(
              deliveryStage: VolunteerDeliveryStage.arrived,
              deliveryArrivedAt: widget.nowProvider?.call() ?? DateTime.now(),
            );
            _activePreviewTask = updated;
            return updated;
          },
          onVerifyDeliveryCode: _previewDeliveryVerifier.verifyAndComplete,
          onRequestRecipientRecovery: (_, task) async =>
              _previewDeliveryVerifier.recoverTask(task.id),
          onVerifyHubHandover: _previewHubHandoverVerifier.verifyAndComplete,
          onRequestCoordinatorRecovery: (_, task) async =>
              _previewHubHandoverVerifier.recoverTask(task.id),
          onDeliveryCompleted: (completedTask, _) {
            _activePreviewTask = completedTask;
          },
          onBackToHome: (_) {
            _navKey.currentState?.popUntil(
              (route) =>
                  route.settings.name == '/volunteer-home-dashboard' ||
                  route.isFirst,
            );
          },
          onAvailabilityChangeRequested: (_) async {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            return true;
          },
          onRequestLiveLocationSharing: () async => true,
          onDetectIncidentLocation: () async => VolunteerIncidentLocation(
            latitude: 9.6685,
            longitude: 80.0282,
            displayName: 'Nallur, Jaffna',
            accuracyMeters: 12,
            recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
            isManualPin: false,
            isSimulated: true,
          ),
          onSubmitIncidentReport: (request) async {
            await Future<void>.delayed(const Duration(milliseconds: 180));
            final existing = _previewIncidentReports[request.idempotencyKey];
            if (existing != null) {
              return VolunteerIncidentSubmissionResult(
                status: VolunteerIncidentSubmissionStatus.acknowledged,
                record: existing,
              );
            }
            final record = VolunteerIncidentReportRecord(
              localId: 'LOCAL-${_previewIncidentReports.length + 1}',
              referenceCode: 'RP-${2031 + _previewIncidentReports.length}',
              type: request.type,
              location: request.location,
              severity: request.severity,
              description: request.description,
              status: VolunteerIncidentReportStatus.sentUnderReview,
              submittedAt: request.submittedAt,
              idempotencyKey: request.idempotencyKey,
              supportsAdminReview: true,
              isSimulated: true,
              photoFileName: request.photoEvidence?.fileName,
            );
            _previewIncidentReports[request.idempotencyKey] = record;
            return VolunteerIncidentSubmissionResult(
              status: VolunteerIncidentSubmissionStatus.acknowledged,
              record: record,
            );
          },
          liveMapSnapshot: _buildPreviewMapSnapshot(approvedRecord),
          notificationFeedState: _buildPreviewNotificationsFeed(approvedRecord),
          emergencyContactsCount: 2,
          profileStats: const VolunteerProfileStats(
            completedCount: 12,
            activeCount: 1,
            volunteeredHoursLabel: '38 h',
          ),
          onAcceptTask: (task) async {
            await Future<void>.delayed(const Duration(milliseconds: 180));
            final volunteerId = approvedRecord.volunteerId?.trim() ?? '';
            if (task.collectionConfirmation == null &&
                task.pickupStage != VolunteerPickupStage.collected &&
                volunteerId.isNotEmpty) {
              _previewPickupVerifier.clearTaskForVolunteer(
                taskId: task.id,
                volunteerId: volunteerId,
              );
              if (task.isSimulatedPreviewData) {
                VolunteerPickupVerificationSessionStore.instance
                    .clearTaskForVolunteer(
                  taskId: task.id,
                  volunteerId: volunteerId,
                );
              }
            }
            final accepted = task.copyWith(
              isAssigned: true,
              status: VolunteerTaskStatus.assigned,
            );
            _activePreviewTask = accepted;
            if (_simulatedPickupLocationNotifier.value != null &&
                accepted.hasPickupCoordinates) {
              _simulatedPickupLocationNotifier.value =
                  VolunteerPickupLocationSample(
                latitude: accepted.pickupLatitude,
                longitude: accepted.pickupLongitude,
                accuracyMeters: 10,
                recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                isSimulated: true,
              );
            }
            if (_simulatedDeliveryLocationNotifier.value != null &&
                accepted.hasDeliveryCoordinates) {
              _simulatedDeliveryLocationNotifier.value =
                  VolunteerPickupLocationSample(
                latitude: accepted.deliveryDestinationLatitude,
                longitude: accepted.deliveryDestinationLongitude,
                accuracyMeters: 10,
                recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                isSimulated: true,
              );
            }
            return accepted;
          },
          onReportTaskProblem: (task, reason) async {
            await Future<void>.delayed(const Duration(milliseconds: 150));
            return true;
          },
          onDetectSosGpsLocation: () async => VolunteerSosLocationSnapshot(
            area: areaLabel,
            district: approvedRecord.district,
            updatedAt: widget.nowProvider?.call() ?? DateTime.now(),
            isManual: true,
          ),
          onSubmitSos: (draft, isOnline) async {
            await Future<void>.delayed(const Duration(milliseconds: 250));
            if (!isOnline) {
              return draft.copyWith(transmissionStatus: 'Not sent');
            }
            return draft.copyWith(
              serverRequestId: 'RL-SOS-SIM-001',
              transmissionStatus: 'Received',
              acknowledgedAt: widget.nowProvider?.call() ?? DateTime.now(),
            );
          },
          onCancelSos: (request) async {
            await Future<void>.delayed(const Duration(milliseconds: 180));
            return request.copyWith(transmissionStatus: 'Cancelled');
          },
          onCallHotline: (number) async {
            final navContext = _navKey.currentContext;
            if (navContext != null && navContext.mounted) {
              ScaffoldMessenger.maybeOf(navContext)?.showSnackBar(
                SnackBar(
                  content: Text('DEV PREVIEW · Simulated dialer for $number'),
                ),
              );
            }
            return true;
          },
          verifiedSosSmsRecipient: 'DEV-SMS-GATEWAY',
          onSendSms: (recipient, body) async {
            final navContext = _navKey.currentContext;
            if (navContext != null && navContext.mounted) {
              ScaffoldMessenger.maybeOf(navContext)?.showSnackBar(
                SnackBar(
                  content: Text(
                    'DEV PREVIEW · Simulated SMS preview to $recipient: $body',
                  ),
                ),
              );
            }
            return true;
          },
          onExitUnauthorized: _handlePreviewGoToHome,
        ),
      ),
    );
  }

  void _openSubmittedPreviewScreen(VolunteerApplicationRecord currentRecord) {
    final activeLanguage = VolunteerLanguage.fromProfileName(
      RescueProfileRepository.instance.currentProfile.preferredLanguage,
    );
    if (currentRecord.requiresCorrection) {
      _openCorrectionPreviewScreen(currentRecord);
      return;
    }
    if (currentRecord.canOpenApprovedScreen) {
      _openApprovedPreviewScreen(currentRecord);
      return;
    }
    _navKey.currentState?.push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-application-submitted'),
        builder: (_) => VolunteerApplicationSubmittedScreen(
          applicationRecord: currentRecord,
          initialLanguage: activeLanguage,
          onGoToHome: _handlePreviewGoToHome,
          onWithdrawApplication: _withdrawApplicationInPreview,
          onResubmitCorrections: _resubmitCorrectionsInPreview,
          onOpenVolunteerDashboard: () =>
              _openDashboardPreviewScreen(currentRecord),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(child: MaterialApp(
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      title: 'RescueLink LK - Volunteer Registration Preview',
      theme: AppTheme.lightTheme,
      routes: {
        '/rescuelink-home': (_) => const RescueLinkHomeScreen(),
        '/volunteer-active-delivery': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          final task = (_activePreviewTask != null &&
                  (_activePreviewTask!.pickupStage ==
                          VolunteerPickupStage.collected ||
                      _activePreviewTask!.collectionConfirmation != null))
              ? _activePreviewTask!
              : _buildPreviewCollectedDeliveryTask();
          if (_activePreviewTask == null || _submittedRecord == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                _activePreviewTask ??= task;
                _submittedRecord ??= record;
              });
            });
          }
          return VolunteerActiveDeliveryScreen(
            applicationRecord: record,
            task: task,
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
            simulatedDeliveryLocationListenable: _useSimulatedPreviewServices
                ? _simulatedDeliveryLocationNotifier
                : null,
            onDetectDeliveryLocation: _useSimulatedPreviewServices
                ? () async =>
                    _simulatedDeliveryLocationNotifier.value ??
                    VolunteerPickupLocationSample(
                      latitude: 9.6850,
                      longitude: 80.0450,
                      accuracyMeters: 15,
                      recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                      isSimulated: true,
                    )
                : null,
            onStartDeliveryNavigation: (t) async {
              if (widget.simulateJourney && t.hasDeliveryCoordinates) {
                _simulatedDeliveryLocationNotifier.value =
                    VolunteerPickupLocationSample(
                  latitude: t.deliveryDestinationLatitude,
                  longitude: t.deliveryDestinationLongitude,
                  accuracyMeters: 10,
                  recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                  isSimulated: true,
                );
              }
              return true;
            },
            onMarkDeliveryArrived: (t, _) async => t.copyWith(
              deliveryStage: VolunteerDeliveryStage.arrived,
              deliveryArrivedAt: widget.nowProvider?.call() ?? DateTime.now(),
            ),
            onVerifyDeliveryCode: _previewDeliveryVerifier.verifyAndComplete,
            onRequestRecipientRecovery: (_, t) async =>
                _previewDeliveryVerifier.recoverTask(t.id),
            onVerifyHubHandover: _previewHubHandoverVerifier.verifyAndComplete,
            onRequestCoordinatorRecovery: (_, t) async =>
                _previewHubHandoverVerifier.recoverTask(t.id),
            onCallContact: (phone) async {
              final navContext = _navKey.currentContext;
              if (navContext != null && navContext.mounted) {
                ScaffoldMessenger.maybeOf(navContext)?.showSnackBar(
                  SnackBar(
                    content: Text('DEV PREVIEW · Simulated dialer for $phone'),
                  ),
                );
              }
              return true;
            },
            onReportProblem: (_, _) async => true,
            nowProvider: widget.nowProvider,
          );
        },
        '/volunteer-confirm-delivery': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          final task = _buildPreviewCollectedDeliveryTask(
            stage: VolunteerDeliveryStage.arrived,
          );
          return VolunteerConfirmDeliveryScreen(
            applicationRecord: record,
            task: task,
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
            onVerifyDeliveryCode: _previewDeliveryVerifier.verifyAndComplete,
            onRequestRecipientRecovery: (_, t) async =>
                _previewDeliveryVerifier.recoverTask(t.id),
            onReportProblem: (_, _) async => true,
            nowProvider: widget.nowProvider,
          );
        },
        '/volunteer-delivery-completed': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          final task = _buildPreviewCollectedDeliveryTask(
            stage: VolunteerDeliveryStage.delivered,
          );
          return VolunteerDeliveryCompletedScreen(
            applicationRecord: record,
            task: task,
            confirmation: task.deliveryConfirmation!,
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
          );
        },
        '/volunteer-hub-handover': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          final task = _buildPreviewCollectedDeliveryTask(
            stage: VolunteerDeliveryStage.arrived,
          ).copyWith(
            deliveryMethod: VolunteerDeliveryMethod.hubTransfer,
            deliveryDestinationName: 'DEV PREVIEW · Nallur Relief Hub',
            deliveryDestinationAddress: 'Temple Road, Nallur',
            protectedHubCoordinatorName: 'DEV PREVIEW · Ms. Nirmala Devi',
            protectedHubCoordinatorPhone: 'DEV PREVIEW · 076 987 6543',
          );
          return VolunteerHubHandoverScreen(
            applicationRecord: record,
            task: task,
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
            onVerifyHubHandover: _previewHubHandoverVerifier.verifyAndComplete,
            onRequestCoordinatorRecovery: (_, t) async =>
                _previewHubHandoverVerifier.recoverTask(t.id),
            onReportProblem: (_, _) async => true,
            nowProvider: widget.nowProvider,
          );
        },
        '/volunteer-hub-handover-completed': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          final now = widget.nowProvider?.call() ?? DateTime.now();
          final confirmation = VolunteerHubHandoverConfirmation(
            taskId: 'preview_task_2',
            volunteerId: record.volunteerId ?? 'RL-VOL-0482',
            hubName: 'Nallur Relief Hub',
            coordinatorName: 'Ms. Nirmala Devi',
            items: const [
              VolunteerDeliveryQuantityEntry(
                itemId: 'item_1',
                itemName: 'food packs',
                unit: 'food packs',
                collectedQuantity: 20,
                deliveredQuantity: 20,
              ),
            ],
            confirmedAt: now,
            idempotencyKey: 'preview-hub-dn-4082',
            isSynced: true,
            isSimulated: true,
            photoFileName: 'handover.jpg',
          );
          final task = _buildPreviewCollectedDeliveryTask(
            stage: VolunteerDeliveryStage.delivered,
          ).copyWith(
            deliveryMethod: VolunteerDeliveryMethod.hubTransfer,
            status: VolunteerTaskStatus.completed,
            hubHandoverConfirmation: confirmation,
          );
          return VolunteerHubHandoverCompletedScreen(
            applicationRecord: record,
            task: task,
            confirmation: confirmation,
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
          );
        },
        '/volunteer-incident-report': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          return VolunteerIncidentReportScreen(
            applicationRecord: record,
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
            onDetectIncidentLocation: () async => VolunteerIncidentLocation(
              latitude: 9.6685,
              longitude: 80.0282,
              displayName: 'Nallur, Jaffna',
              accuracyMeters: 12,
              recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
              isManualPin: false,
              isSimulated: true,
            ),
            onSubmitIncidentReport: (request) async {
              await Future<void>.delayed(const Duration(milliseconds: 180));
              final rec = VolunteerIncidentReportRecord(
                localId: 'LOCAL-PREVIEW-1',
                referenceCode: 'RP-2031',
                type: request.type,
                location: request.location,
                severity: request.severity,
                description: request.description,
                status: VolunteerIncidentReportStatus.sentUnderReview,
                submittedAt: request.submittedAt,
                idempotencyKey: request.idempotencyKey,
                supportsAdminReview: true,
                isSimulated: true,
                photoFileName: request.photoEvidence?.fileName,
              );
              return VolunteerIncidentSubmissionResult(
                status: VolunteerIncidentSubmissionStatus.acknowledged,
                record: rec,
              );
            },
            nowProvider: widget.nowProvider,
          );
        },
        '/volunteer-incident-report-sent': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          final now = widget.nowProvider?.call() ?? DateTime.now();
          return VolunteerIncidentReportSentScreen(
            applicationRecord: record,
            reportRecord: VolunteerIncidentReportRecord(
              localId: 'LOCAL-PREVIEW-1',
              referenceCode: 'RP-2031',
              type: VolunteerIncidentType.flood,
              location: VolunteerIncidentLocation(
                latitude: 9.6685,
                longitude: 80.0282,
                displayName: 'Nallur, Jaffna',
                accuracyMeters: 12,
                recordedAt: now,
                isSimulated: true,
              ),
              severity: VolunteerIncidentSeverity.high,
              description:
                  'Water level rising near Nallur bridge. About 3 families need help getting out.',
              status: VolunteerIncidentReportStatus.sentUnderReview,
              submittedAt: now,
              idempotencyKey: 'preview-incident-rp-2031',
              supportsAdminReview: true,
              isSimulated: true,
            ),
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
          );
        },
        '/volunteer-live-map': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          return VolunteerLiveMapScreen(
            applicationRecord: record,
            snapshot: _buildPreviewMapSnapshot(record),
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
            showBackButton: true,
          );
        },
        '/volunteer-live-map-offline': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          return VolunteerLiveMapScreen(
            applicationRecord: record,
            hasInternetConnection: false,
            snapshot: VolunteerLiveMapSnapshot(
              items: _buildPreviewMapSnapshot(record).items,
              lastUpdated: widget.nowProvider?.call() ?? DateTime.now(),
              isFromCache: true,
              isSimulated: true,
              offlineDownloadInfo: VolunteerOfflineMapDownloadInfo(
                regionName: record.district,
                downloadSizeLabel: '12 MB',
                supportsOfflineDownload: true,
                requiresInternetForDownload: true,
                isDownloaded: false,
              ),
            ),
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 1,
            showBackButton: true,
          );
        },
        '/volunteer-my-tasks': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          final active = _buildPreviewCollectedDeliveryTask(
            stage: VolunteerDeliveryStage.onTheWay,
          );
          return VolunteerMyTasksScreen(
            applicationRecord: record,
            activeTasks: [active],
            completedTasks: [
              _buildPreviewCollectedDeliveryTask(
                stage: VolunteerDeliveryStage.delivered,
              ),
            ],
            sentIncidentCount: 1,
            pendingIncidentCount: 1,
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 3,
          );
        },
        '/volunteer-profile': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          return VolunteerProfileScreen(
            applicationRecord: record,
            stats: const VolunteerProfileStats(
              completedCount: 12,
              activeCount: 2,
              volunteeredHoursLabel: '38 h',
            ),
            emergencyContactsCount: 2,
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
            unreadNotificationCount: 3,
          );
        },
        '/volunteer-notifications': (_) {
          final record = _buildDefaultPreviewApprovedRecord();
          return VolunteerNotificationsScreen(
            applicationRecord: record,
            initialFeedState: _buildPreviewNotificationsFeed(record),
            initialLanguage: VolunteerLanguage.fromProfileName(
              RescueProfileRepository.instance.currentProfile.preferredLanguage,
            ),
          );
        },
      },
      home: ValueListenableBuilder<VolunteerApplicationRecord?>(
        valueListenable: _submittedRecordNotifier,
        builder: (homeContext, currentRecord, _) {
          if (currentRecord != null) {
            // Preserve user session & pending status while showing the real
            // RescueLink LK normal User Home UI (never a preview placeholder).
            return const RescueLinkHomeScreen();
          }

          return VolunteerRegistrationScreen(
            account: _previewSampleAccount,
            onSendOtp: _openSimulatedOtpPopup,
            onPickDocumentImage: widget.onPickDocumentImage,
            onCaptureFacePhoto: widget.onCaptureFacePhoto,
            onSubmitApplication: _submitApplicationInPreview,
            onApplicationCompletedGoHome: _handlePreviewGoToHome,
            onWithdrawApplication: _withdrawApplicationInPreview,
          );
        },
      ),
      builder: (context, child) {
        if (child == null) {
          return const SizedBox.shrink();
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            final screenHeight = constraints.maxHeight;

            if (screenWidth <= 500) {
              return child;
            }

            const previewWidth = 393.0;
            final previewHeight = screenHeight < 852.0 ? screenHeight : 852.0;

            final phoneFrame = SizedBox(
              width: previewWidth,
              height: previewHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(size: Size(previewWidth, previewHeight)),
                  child: child,
                ),
              ),
            );

            final currentRecord = _submittedRecord;
            final showDesktopDevPanel = widget.showDevControls &&
                currentRecord != null &&
                screenWidth >= 760;

            return ColoredBox(
              color: const Color(0xFF06152B),
              child: Center(
                child: showDesktopDevPanel
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          phoneFrame,
                          const SizedBox(width: 24),
                          _PreviewDevStatusSidebar(
                            record: currentRecord,
                            onViewApplicationStatus: () =>
                                _openSubmittedPreviewScreen(currentRecord),
                            onSimulateCorrectionRequest: currentRecord.status ==
                                    VolunteerApplicationStatus
                                        .pendingAdminReview
                                ? () => _simulateCorrectionRequestInPreview(
                                      currentRecord,
                                    )
                                : null,
                            onSimulateAdminApproval: (currentRecord.status ==
                                        VolunteerApplicationStatus
                                            .pendingAdminReview ||
                                    currentRecord.status ==
                                        VolunteerApplicationStatus
                                            .correctionRequired)
                                ? () => _simulateAdminApprovalInPreview(
                                      currentRecord,
                                    )
                                : null,
                            simulatedPickupLocationListenable:
                                _simulatedPickupLocationNotifier,
                            onToggleSimulateWithinPickupRange: currentRecord
                                    .canAccessVolunteerDashboard
                                ? () {
                                    final isSimulating =
                                        _simulatedPickupLocationNotifier.value !=
                                            null;
                                    if (isSimulating) {
                                      _simulatedPickupLocationNotifier.value =
                                          null;
                                      return;
                                    }
                                    final targetTask = _activePreviewTask;
                                    final simLat =
                                        targetTask?.pickupLatitude ?? 9.6615;
                                    final simLon =
                                        targetTask?.pickupLongitude ?? 80.0255;
                                    _simulatedPickupLocationNotifier.value =
                                        VolunteerPickupLocationSample(
                                      latitude: simLat,
                                      longitude: simLon,
                                      accuracyMeters: 10,
                                      recordedAt: widget.nowProvider?.call() ??
                                          DateTime.now(),
                                      isSimulated: true,
                                    );
                                  }
                                : null,
                            simulatedDeliveryLocationListenable:
                                _simulatedDeliveryLocationNotifier,
                            onToggleSimulateWithinDeliveryRange: currentRecord
                                    .canAccessVolunteerDashboard
                                ? () {
                                    final isSimulating =
                                        _simulatedDeliveryLocationNotifier
                                                .value !=
                                            null;
                                    if (isSimulating) {
                                      _simulatedDeliveryLocationNotifier.value =
                                          null;
                                      return;
                                    }
                                    final targetTask = _activePreviewTask;
                                    final simLat = targetTask
                                            ?.deliveryDestinationLatitude ??
                                        9.6685;
                                    final simLon = targetTask
                                            ?.deliveryDestinationLongitude ??
                                        80.0205;
                                    _simulatedDeliveryLocationNotifier.value =
                                        VolunteerPickupLocationSample(
                                      latitude: simLat,
                                      longitude: simLon,
                                      accuracyMeters: 10,
                                      recordedAt: widget.nowProvider?.call() ??
                                          DateTime.now(),
                                      isSimulated: true,
                                    );
                                  }
                                : null,
                            onOpenScreen24Preview: currentRecord
                                    .canAccessVolunteerDashboard
                                ? (routeName) {
                                    _navKey.currentState?.pushNamed(routeName);
                                  }
                                : null,
                            onResetPreview: () {
                              _simulatedApprovalTimer?.cancel();
                              _simulatedPickupLocationNotifier.value = null;
                              _simulatedDeliveryLocationNotifier.value = null;
                              _activePreviewTask = null;
                              _previewPickupVerifier.reset();
                              _previewDeliveryVerifier.reset();
                              _previewHubHandoverVerifier.reset();
                              _previewIncidentReports.clear();
                              VolunteerOfflineIncidentQueueStore.instance
                                  .clear();
                              VolunteerPickupVerificationSessionStore.instance
                                  .clear();
                              VolunteerDeliveryVerificationSessionStore.instance
                                  .clear();
                              VolunteerHubHandoverSessionStore.instance.clear();
                              _setSubmittedRecord(null);
                              _navKey.currentState
                                  ?.popUntil((route) => route.isFirst);
                            },
                          ),
                        ],
                      )
                    : phoneFrame,
              ),
            );
          },
        );
      },
    ));
  }
}

/// Separate development-only volunteer simulation panel rendered strictly
/// outside the phone frame on wide desktop preview viewports, keeping the
/// RescueLink LK User Home UI completely unmodified.
class _PreviewDevStatusSidebar extends StatelessWidget {
  final VolunteerApplicationRecord record;
  final VoidCallback onViewApplicationStatus;
  final VoidCallback? onSimulateCorrectionRequest;
  final VoidCallback? onSimulateAdminApproval;
  final ValueListenable<VolunteerPickupLocationSample?>?
      simulatedPickupLocationListenable;
  final VoidCallback? onToggleSimulateWithinPickupRange;
  final ValueListenable<VolunteerPickupLocationSample?>?
      simulatedDeliveryLocationListenable;
  final VoidCallback? onToggleSimulateWithinDeliveryRange;
  final ValueChanged<String>? onOpenScreen24Preview;
  final VoidCallback onResetPreview;

  const _PreviewDevStatusSidebar({
    required this.record,
    required this.onViewApplicationStatus,
    this.onSimulateCorrectionRequest,
    this.onSimulateAdminApproval,
    this.simulatedPickupLocationListenable,
    this.onToggleSimulateWithinPickupRange,
    this.simulatedDeliveryLocationListenable,
    this.onToggleSimulateWithinDeliveryRange,
    this.onOpenScreen24Preview,
    required this.onResetPreview,
  });

  @override
  Widget build(BuildContext context) {
    final isApproved = record.canOpenApprovedScreen;
    final needsCorrection = record.requiresCorrection;
    return Material(
      key: const Key('volunteer_preview_dev_sidebar'),
      color: Colors.transparent,
      child: SizedBox(
        width: 280,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: VolunteerRegPalette.cardBorder),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: (MediaQuery.sizeOf(context).height - 48)
                  .clamp(240.0, 900.0),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                isApproved
                    ? Icons.verified_rounded
                    : (needsCorrection
                        ? Icons.warning_amber_rounded
                        : Icons.verified_user_outlined),
                size: 36,
                color: isApproved
                    ? const Color(0xFF16A34A)
                    : (needsCorrection
                        ? const Color(0xFFB45309)
                        : VolunteerRegPalette.accentTeal),
              ),
              const SizedBox(height: 10),
              const Text(
                'DEV ONLY · Volunteer Controls',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: VolunteerRegPalette.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isApproved
                    ? 'Application ${record.applicationId} is Simulated Approved (ID: ${record.volunteerId}).\n'
                        'Volunteer Dashboard: ${record.canAccessVolunteerDashboard ? "GRANTED (PREVIEW)" : "LOCKED"}.'
                    : (needsCorrection
                        ? 'Application ${record.applicationId} needs correction.\n'
                            'Volunteer Dashboard: LOCKED.'
                        : 'Application ${record.applicationId} is Pending Admin Review.\n'
                            'Volunteer Dashboard: ${!record.canAccessVolunteerDashboard ? "LOCKED" : "OPEN"}.'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: VolunteerRegPalette.mutedSlate,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                key: const Key('volunteer_preview_view_status_button'),
                onPressed: onViewApplicationStatus,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VolunteerRegPalette.accentTeal,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  isApproved
                      ? 'Open Application Approved (VOL-07)'
                      : (needsCorrection
                          ? 'Open Application Correction (VOL-08)'
                          : 'View Application Status (VOL-06)'),
                ),
              ),
              if (onSimulateCorrectionRequest != null) ...[
                const SizedBox(height: 8),
                ElevatedButton(
                  key: const Key(
                    'volunteer_preview_simulate_correction_button',
                  ),
                  onPressed: onSimulateCorrectionRequest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD97706),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'DEV ONLY: Simulate Correction Request → VOL-08',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              if (onSimulateAdminApproval != null) ...[
                const SizedBox(height: 8),
                ElevatedButton(
                  key: const Key(
                    'volunteer_preview_simulate_approval_button',
                  ),
                  onPressed: onSimulateAdminApproval,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'DEV ONLY: Simulate Admin Approval → VOL-07',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              if (onToggleSimulateWithinPickupRange != null &&
                  simulatedPickupLocationListenable != null) ...[
                const SizedBox(height: 8),
                ValueListenableBuilder<VolunteerPickupLocationSample?>(
                  valueListenable: simulatedPickupLocationListenable!,
                  builder: (_, sample, _) {
                    final active = sample != null;
                    return ElevatedButton(
                      key: const Key(
                        'volunteer_preview_simulate_arrival_button',
                      ),
                      onPressed: onToggleSimulateWithinPickupRange,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: active
                            ? const Color(0xFF0A4D48)
                            : const Color(0xFF007671),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        active
                            ? 'DEV ONLY: Clear Simulated <100m GPS'
                            : 'DEV ONLY: Simulate Within 100m Arrival',
                        textAlign: TextAlign.center,
                      ),
                    );
                  },
                ),
              ],
              if (onToggleSimulateWithinDeliveryRange != null &&
                  simulatedDeliveryLocationListenable != null) ...[
                const SizedBox(height: 8),
                ValueListenableBuilder<VolunteerPickupLocationSample?>(
                  valueListenable: simulatedDeliveryLocationListenable!,
                  builder: (_, sample, _) {
                    final active = sample != null;
                    return ElevatedButton(
                      key: const Key(
                        'volunteer_preview_simulate_delivery_arrival_button',
                      ),
                      onPressed: onToggleSimulateWithinDeliveryRange,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: active
                            ? const Color(0xFF0A4D48)
                            : const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        active
                            ? 'DEV ONLY: Clear Simulated <100m Delivery GPS'
                            : 'DEV ONLY: Simulate Within 100m Delivery Arrival',
                        textAlign: TextAlign.center,
                      ),
                    );
                  },
                ),
              ],
              if (onOpenScreen24Preview != null) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key(
                    'volunteer_preview_open_active_delivery_button',
                  ),
                  onPressed: () =>
                      onOpenScreen24Preview!('/volunteer-active-delivery'),
                  child: const Text('DEV: Screen 24A/B Active Delivery'),
                ),
                const SizedBox(height: 6),
                OutlinedButton(
                  key: const Key(
                    'volunteer_preview_open_confirm_delivery_button',
                  ),
                  onPressed: () =>
                      onOpenScreen24Preview!('/volunteer-confirm-delivery'),
                  child: const Text('DEV: Screen 24C Confirm Delivery'),
                ),
                const SizedBox(height: 6),
                OutlinedButton(
                  key: const Key(
                    'volunteer_preview_open_delivery_completed_button',
                  ),
                  onPressed: () =>
                      onOpenScreen24Preview!('/volunteer-delivery-completed'),
                  child: const Text('DEV: Screen 24D Delivered'),
                ),
              ],
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: onResetPreview,
                child: const Text('Reset Preview Flow'),
              ),
            ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
