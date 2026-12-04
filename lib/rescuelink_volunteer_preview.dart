import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/theme/app_theme.dart';
import 'modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_approved_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_correction_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_submitted_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_identity_verification_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_registration_screen.dart';
import 'modules/rescuelink/volunteers/widgets/volunteer_email_otp_dialog.dart';
import 'modules/rescuelink/volunteers/widgets/volunteer_registration_chrome.dart';

/// Standalone development preview entry point for RescueLink LK
/// Volunteer Registration (VOL-01..VOL-07).
///
/// Launch directly with:
/// `flutter run -d edge -t lib/rescuelink_volunteer_preview.dart`
///
/// NOTE: Simulated email OTP (`123456`), simulated application submission,
/// and simulated admin approval/withdrawal in this file are strictly isolated
/// to the development preview. Document & face capture use the live camera.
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

class RescueLinkVolunteerPreviewApp extends StatefulWidget {
  final int resendCooldownSeconds;
  final Duration otpValidityDuration;
  final DateTime Function()? nowProvider;
  final VolunteerDocumentPickerCallback? onPickDocumentImage;
  final VolunteerFaceCaptureCallback? onCaptureFacePhoto;

  const RescueLinkVolunteerPreviewApp({
    super.key,
    this.resendCooldownSeconds = 60,
    this.otpValidityDuration = const Duration(minutes: 5),
    this.nowProvider,
    this.onPickDocumentImage,
    this.onCaptureFacePhoto,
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
  late final _PreviewSimulatedOtpController _previewOtpController;
  VolunteerApplicationRecord? _submittedRecord;

  @override
  void initState() {
    super.initState();
    _previewOtpController = _PreviewSimulatedOtpController(
      otpValidity: widget.otpValidityDuration,
      nowProvider: widget.nowProvider,
    );
  }

  @override
  void dispose() {
    _submittedRecordNotifier.dispose();
    _simulatedPickupLocationNotifier.dispose();
    super.dispose();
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
    }
    return record;
  }

  Future<bool> _withdrawApplicationInPreview(
    VolunteerApplicationRecord record,
  ) async {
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
                requiredSkills: const ['First Aid'],
                requiredVehicleLabel: 'van or three-wheeler',
                completionWindow: const Duration(hours: 2),
                pickupWindowLabel: 'Today, 10 AM – 12 PM',
                protectedDonorName: 'DEV PREVIEW · R. Thivakaran',
                protectedPickupAddress:
                    'DEV PREVIEW · Collection Point A, $areaLabel',
                protectedDropoffAddress: '$areaLabel area',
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
                protectedContactPhone: 'DEV PREVIEW · +94 77 000 0001',
                pickupLatitude: 9.6650,
                pickupLongitude: 80.0300,
                isSimulatedPreviewData: true,
              ),
            ],
            unreadNotificationCount: 1,
          ),
          nowProvider: widget.nowProvider,
          simulatedPickupLocationListenable: _simulatedPickupLocationNotifier,
          onDetectPickupLocation: () async =>
              _simulatedPickupLocationNotifier.value ??
              VolunteerPickupLocationSample(
                latitude: 9.6710,
                longitude: 80.0350,
                accuracyMeters: 15,
                recordedAt: widget.nowProvider?.call() ?? DateTime.now(),
                isSimulated: true,
              ),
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
          onAvailabilityChangeRequested: (_) async {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            return true;
          },
          onRequestLiveLocationSharing: () async => true,
          onAcceptTask: (task) async {
            await Future<void>.delayed(const Duration(milliseconds: 180));
            return task.copyWith(
              isAssigned: true,
              status: VolunteerTaskStatus.assigned,
            );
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
    return MaterialApp(
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      title: 'RescueLink LK - Volunteer Registration Preview',
      theme: AppTheme.lightTheme,
      routes: {
        '/rescuelink-home': (_) => const RescueLinkHomeScreen(),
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
            final showDesktopDevPanel =
                currentRecord != null && screenWidth >= 760;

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
                                    _simulatedPickupLocationNotifier.value =
                                        isSimulating
                                            ? null
                                            : VolunteerPickupLocationSample(
                                                latitude: 9.6615,
                                                longitude: 80.0255,
                                                accuracyMeters: 10,
                                                recordedAt: widget.nowProvider
                                                        ?.call() ??
                                                    DateTime.now(),
                                                isSimulated: true,
                                              );
                                  }
                                : null,
                            onResetPreview: () {
                              _simulatedPickupLocationNotifier.value = null;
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
    );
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
  final VoidCallback onResetPreview;

  const _PreviewDevStatusSidebar({
    required this.record,
    required this.onViewApplicationStatus,
    this.onSimulateCorrectionRequest,
    this.onSimulateAdminApproval,
    this.simulatedPickupLocationListenable,
    this.onToggleSimulateWithinPickupRange,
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
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: onResetPreview,
                child: const Text('Reset Preview Flow'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
