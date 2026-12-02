import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'app/theme/app_theme.dart';
import 'modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_application_submitted_screen.dart';
import 'modules/rescuelink/volunteers/screens/volunteer_registration_screen.dart';
import 'modules/rescuelink/volunteers/widgets/volunteer_email_otp_dialog.dart';
import 'modules/rescuelink/volunteers/widgets/volunteer_face_camera_screen.dart';
import 'modules/rescuelink/volunteers/widgets/volunteer_registration_chrome.dart';

/// Standalone development preview entry point for RescueLink LK
/// Volunteer Registration (VOL-01..VOL-06).
///
/// Launch directly with:
/// `flutter run -d edge -t lib/rescuelink_volunteer_preview.dart`
///
/// NOTE: Simulated email OTP (`123456`), optional browser preview image fallback,
/// simulated application submission, and simulated withdrawal/reporting in this
/// file are strictly isolated to the development preview and do not hit live APIs.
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

  const RescueLinkVolunteerPreviewApp({
    super.key,
    this.resendCooldownSeconds = 60,
    this.otpValidityDuration = const Duration(minutes: 5),
    this.nowProvider,
  });

  @override
  State<RescueLinkVolunteerPreviewApp> createState() =>
      _RescueLinkVolunteerPreviewAppState();
}

class _RescueLinkVolunteerPreviewAppState
    extends State<RescueLinkVolunteerPreviewApp> {
  static final Uint8List _previewSamplePngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final ImagePicker _previewImagePicker = ImagePicker();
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

  Future<VolunteerPickedImage?> _pickDocumentInPreview(
    BuildContext context,
    VolunteerDocumentSide side,
    ImageSource source,
  ) async {
    try {
      final picked = await _previewImagePicker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (bytes.isNotEmpty) {
          return VolunteerPickedImage(
            bytes: bytes,
            fileName: picked.name.isNotEmpty ? picked.name : '${side.name}_id.jpg',
            mimeType: picked.mimeType ?? 'image/jpeg',
          );
        }
      }
    } catch (_) {
      // Fall through to explicit preview fallback prompt on unsupported desktop browsers.
    }

    if (!context.mounted) return null;
    final useSimulated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('DEV PREVIEW · Document Selection'),
        content: Text(
          'No file selected via system picker. Use a simulated ${side.name} document fixture for preview testing?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Use preview image'),
          ),
        ],
      ),
    );
    if (useSimulated != true) return null;
    return VolunteerPickedImage(
      bytes: _previewSamplePngBytes,
      fileName: 'preview_${side.name}_nic.png',
      mimeType: 'image/png',
      isSimulated: true,
    );
  }

  Future<VolunteerPickedImage?> _captureFaceInPreview(
    BuildContext context,
  ) async {
    final activeLanguage = VolunteerLanguage.fromProfileName(
      RescueProfileRepository.instance.currentProfile.preferredLanguage,
    );
    final l10n = VolunteerRegistrationL10n(activeLanguage);

    final captured = await _navKey.currentState?.push<VolunteerPickedImage>(
      MaterialPageRoute<VolunteerPickedImage>(
        builder: (_) => VolunteerFaceCameraScreen(l10n: l10n),
      ),
    );
    if (captured != null) return captured;

    final navContext = _navKey.currentContext;
    if (navContext == null || !navContext.mounted) return null;

    final useSimulated = await showDialog<bool>(
      context: navContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('DEV PREVIEW · Simulated Face Photo'),
        content: const Text(
          'No live front camera capture was returned. Use a simulated live face photo for preview testing?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Use preview photo'),
          ),
        ],
      ),
    );
    if (useSimulated != true) return null;
    return VolunteerPickedImage(
      bytes: _previewSamplePngBytes,
      fileName: 'preview_live_face.png',
      mimeType: 'image/png',
      isSimulated: true,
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
      district: personal.district,
      dsDivision: personal.dsDivision,
      selectedSkills: skills.selectedSkills.toList(growable: false),
      availability: skills.availability,
      travelDistance: skills.travelDistance,
      idType: identity.idType,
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

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      title: 'RescueLink LK - Volunteer Registration Preview',
      theme: AppTheme.lightTheme,
      home: Builder(
        builder: (homeContext) {
          final pendingRecord = _submittedRecord;
          if (pendingRecord != null) {
            return _PreviewPendingHomeScreen(
              record: pendingRecord,
              onViewApplicationStatus: () {
                _navKey.currentState?.push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => VolunteerApplicationSubmittedScreen(
                      applicationRecord: pendingRecord,
                      onGoToHome: _handlePreviewGoToHome,
                      onWithdrawApplication: _withdrawApplicationInPreview,
                    ),
                  ),
                );
              },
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
            onPickDocumentImage: (side, source) =>
                _pickDocumentInPreview(homeContext, side, source),
            onCaptureFacePhoto: () => _captureFaceInPreview(homeContext),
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
  final VoidCallback onResetPreview;

  const _PreviewPendingHomeScreen({
    required this.record,
    required this.onViewApplicationStatus,
    required this.onResetPreview,
  });

  @override
  Widget build(BuildContext context) {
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
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 42,
                    color: VolunteerRegPalette.accentTeal,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'RescueLink Home (Preview)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Application ${record.applicationId} is Pending Admin Review.\n'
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
                    onPressed: onViewApplicationStatus,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VolunteerRegPalette.accentTeal,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('View Application Status (VOL-06)'),
                  ),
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
