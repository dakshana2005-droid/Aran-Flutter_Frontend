import 'package:flutter/material.dart';

import 'app/theme/app_theme.dart';
import 'modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_approved_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_submitted_screen.dart';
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
      setState(() {
        _submittedRecord = record;
      });
    }
    return record;
  }

  Future<bool> _withdrawApplicationInPreview(
    VolunteerApplicationRecord record,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (mounted) {
      setState(() {
        _submittedRecord = null;
      });
    }
    _navKey.currentState?.popUntil((route) => route.isFirst);
    return true;
  }

  void _handlePreviewGoToHome() {
    _navKey.currentState?.popUntil((route) => route.isFirst);
  }

  void _simulateAdminApprovalInPreview(VolunteerApplicationRecord pending) {
    final approvedAt = widget.nowProvider?.call() ?? DateTime.now();
    final approvedRecord = pending.copyWith(
      status: VolunteerApplicationStatus.approved,
      approvedAt: approvedAt,
      volunteerId: 'RL-SIM-0482',
      hasApprovedVolunteerRole: true,
    );
    setState(() {
      _submittedRecord = approvedRecord;
    });
    _openApprovedPreviewScreen(approvedRecord);
  }

  void _openApprovedPreviewScreen(VolunteerApplicationRecord approvedRecord) {
    final activeLanguage = VolunteerLanguage.fromProfileName(
      RescueProfileRepository.instance.currentProfile.preferredLanguage,
    );
    _navKey.currentState?.push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-application-approved'),
        builder: (screenContext) => VolunteerApplicationApprovedScreen(
          applicationRecord: approvedRecord,
          initialLanguage: activeLanguage,
          onCloseToHome: _handlePreviewGoToHome,
          onOpenVolunteerDashboard: () {
            ScaffoldMessenger.of(screenContext)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text(
                    'DEV PREVIEW: Volunteer Dashboard screen is not built in this task (simulated approved role active).',
                  ),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 3),
                ),
              );
          },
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
      home: Builder(
        builder: (homeContext) {
          final currentRecord = _submittedRecord;
          if (currentRecord != null) {
            final activeLanguage = VolunteerLanguage.fromProfileName(
              RescueProfileRepository
                  .instance.currentProfile.preferredLanguage,
            );
            return _PreviewPendingHomeScreen(
              record: currentRecord,
              onViewApplicationStatus: () {
                if (currentRecord.canOpenApprovedScreen) {
                  _openApprovedPreviewScreen(currentRecord);
                  return;
                }
                _navKey.currentState?.push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => VolunteerApplicationSubmittedScreen(
                      applicationRecord: currentRecord,
                      initialLanguage: activeLanguage,
                      onGoToHome: _handlePreviewGoToHome,
                      onWithdrawApplication: _withdrawApplicationInPreview,
                    ),
                  ),
                );
              },
              onSimulateAdminApproval: currentRecord.status ==
                      VolunteerApplicationStatus.pendingAdminReview
                  ? () => _simulateAdminApprovalInPreview(currentRecord)
                  : null,
              onResetPreview: () {
                setState(() {
                  _submittedRecord = null;
                });
              },
            );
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

            return ColoredBox(
              color: const Color(0xFF06152B),
              child: Center(
                child: SizedBox(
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
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _PreviewPendingHomeScreen extends StatelessWidget {
  final VolunteerApplicationRecord record;
  final VoidCallback onViewApplicationStatus;
  final VoidCallback? onSimulateAdminApproval;
  final VoidCallback onResetPreview;

  const _PreviewPendingHomeScreen({
    required this.record,
    required this.onViewApplicationStatus,
    this.onSimulateAdminApproval,
    required this.onResetPreview,
  });

  @override
  Widget build(BuildContext context) {
    final isApproved = record.canOpenApprovedScreen;
    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(20),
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
                        : Icons.verified_user_outlined,
                    size: 42,
                    color: isApproved
                        ? const Color(0xFF16A34A)
                        : VolunteerRegPalette.accentTeal,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'RescueLink Home (DEV PREVIEW)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isApproved
                        ? 'DEV PREVIEW: Application ${record.applicationId} is Simulated Approved (ID: ${record.volunteerId}).\n'
                            'Approved Volunteer role check: ${record.canAccessVolunteerDashboard ? "GRANTED (PREVIEW)" : "LOCKED"}.'
                        : 'Application ${record.applicationId} is Pending Admin Review.\n'
                            'Volunteer Dashboard access remains locked: ${!record.canAccessVolunteerDashboard ? "LOCKED" : "OPEN"}.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: VolunteerRegPalette.mutedSlate,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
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
                          : 'View Application Status (VOL-06)',
                    ),
                  ),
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
                      ),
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
