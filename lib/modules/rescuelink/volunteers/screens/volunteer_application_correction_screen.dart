import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_face_camera_screen.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_application_approved_screen.dart'
    show VolunteerRoleAuthorizationCheck;
import 'volunteer_application_submitted_screen.dart';

/// Optional custom capture callback (for example in widget tests) to capture
/// a replacement verification artifact for [itemType].
typedef VolunteerCorrectionCaptureCallback = Future<VolunteerPickedImage?>
    Function(VolunteerCorrectionItemType itemType);

/// Backend submission callback invoked when the volunteer taps
/// "Resubmit for review" after replacing all requested correction items.
///
/// Must return the updated pending [VolunteerApplicationRecord] returned by
/// the backend (or preview controller). Never auto-approves client-side.
typedef VolunteerCorrectionResubmitCallback =
    Future<VolunteerApplicationRecord?> Function(
  VolunteerApplicationRecord record,
  Map<VolunteerCorrectionItemType, VolunteerPickedImage> updatedFiles,
);

/// VOL-08: Volunteer Application Correction Required ("We need a little more").
///
/// Displays only the admin-requested items to fix, preserves accepted details,
/// opens the rear camera directly for document retakes or front camera for face
/// photo retakes (no gallery picker or simulated fallback), and transitions
/// back to VOL-06 Pending Admin Review only after submission succeeds.
class VolunteerApplicationCorrectionScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerLanguage initialLanguage;
  final VoidCallback? onCloseToHome;
  final VolunteerCorrectionCaptureCallback? onCaptureCorrectionItem;
  final VolunteerCorrectionResubmitCallback? onResubmitCorrections;
  final VoidCallback? onOpenVolunteerDashboard;
  final VolunteerRoleAuthorizationCheck? onVerifyVolunteerRole;
  final VolunteerWithdrawCallback? onWithdrawApplication;
  final VolunteerAvailableCamerasLoader? availableCamerasLoader;
  final VolunteerCameraControllerFactory? controllerFactory;

  const VolunteerApplicationCorrectionScreen({
    super.key,
    required this.applicationRecord,
    this.initialLanguage = VolunteerLanguage.en,
    this.onCloseToHome,
    this.onCaptureCorrectionItem,
    this.onResubmitCorrections,
    this.onOpenVolunteerDashboard,
    this.onVerifyVolunteerRole,
    this.onWithdrawApplication,
    this.availableCamerasLoader,
    this.controllerFactory,
  });

  @override
  State<VolunteerApplicationCorrectionScreen> createState() =>
      _VolunteerApplicationCorrectionScreenState();
}

class _VolunteerApplicationCorrectionScreenState
    extends State<VolunteerApplicationCorrectionScreen> {
  final Map<VolunteerCorrectionItemType, VolunteerPickedImage> _recaptured =
      <VolunteerCorrectionItemType, VolunteerPickedImage>{};
  bool _isCapturing = false;
  bool _isResubmitting = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  VolunteerApplicationReviewFeedback? get _feedback =>
      widget.applicationRecord.reviewFeedback;

  bool get _allCorrectionsCompleted {
    final feedback = _feedback;
    if (!widget.applicationRecord.requiresCorrection || feedback == null) {
      return false;
    }
    for (final requirement in feedback.requirementsToFix) {
      final captured = _recaptured[requirement.itemType];
      if (captured == null || captured.bytes.isEmpty) {
        return false;
      }
    }
    return true;
  }

  void _handleCloseToHome() {
    if (_isResubmitting) return;
    if (widget.onCloseToHome != null) {
      widget.onCloseToHome!();
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _handleRetakeItem(
    VolunteerCorrectionRequirement requirement,
  ) async {
    if (_isCapturing || _isResubmitting) return;
    final l10n = _l10n;
    final itemType = requirement.itemType;

    setState(() {
      _isCapturing = true;
    });

    VolunteerPickedImage? captured;
    try {
      if (widget.onCaptureCorrectionItem != null) {
        captured = await widget.onCaptureCorrectionItem!(itemType);
      } else {
        captured = await Navigator.of(context).push<VolunteerPickedImage>(
          MaterialPageRoute<VolunteerPickedImage>(
            builder: (_) {
              if (itemType == VolunteerCorrectionItemType.facePhoto) {
                return VolunteerFaceCameraScreen(
                  l10n: l10n,
                  availableCamerasLoader: widget.availableCamerasLoader,
                  controllerFactory: widget.controllerFactory,
                );
              }
              final docTitle = requirement.customTitle?.trim().isNotEmpty == true
                  ? requirement.customTitle!.trim()
                  : l10n.correctionItemTitle(
                      itemType,
                      widget.applicationRecord.idType,
                    );
              final prefix =
                  itemType == VolunteerCorrectionItemType.frontDocument
                      ? 'id_front'
                      : 'id_back';
              return VolunteerFaceCameraScreen.document(
                l10n: l10n,
                title: docTitle,
                fileNamePrefix: prefix,
                availableCamerasLoader: widget.availableCamerasLoader,
                controllerFactory: widget.controllerFactory,
              );
            },
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          if (captured != null && captured.bytes.isNotEmpty) {
            _recaptured[itemType] = captured;
          }
        });
      }
    }
  }

  Future<void> _handleResubmit() async {
    if (_isResubmitting || !_allCorrectionsCompleted) return;
    final l10n = _l10n;
    final callback = widget.onResubmitCorrections;

    if (callback == null) {
      _showSnackBar(l10n.correctionResubmitErrorMessage, isError: true);
      return;
    }

    setState(() {
      _isResubmitting = true;
    });

    try {
      final updatedRecord = await callback(
        widget.applicationRecord,
        Map<VolunteerCorrectionItemType, VolunteerPickedImage>.unmodifiable(
          _recaptured,
        ),
      );
      if (!mounted) return;
      if (updatedRecord == null) {
        setState(() {
          _isResubmitting = false;
        });
        _showSnackBar(l10n.correctionResubmitErrorMessage, isError: true);
        return;
      }

      // Defensive status guard: never treat a client resubmit as approved.
      final safePendingRecord = updatedRecord.status ==
              VolunteerApplicationStatus.pendingAdminReview
          ? updatedRecord
          : updatedRecord.copyWith(
              status: VolunteerApplicationStatus.pendingAdminReview,
              hasApprovedVolunteerRole: false,
              clearReviewFeedback: true,
            );

      setState(() {
        _isResubmitting = false;
      });

      _showSnackBar(l10n.correctionResubmitSuccessMessage);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/volunteer-application-submitted'),
          builder: (_) => VolunteerApplicationSubmittedScreen(
            applicationRecord: safePendingRecord,
            initialLanguage: widget.initialLanguage,
            onGoToHome: widget.onCloseToHome,
            onOpenVolunteerDashboard: widget.onOpenVolunteerDashboard,
            onVerifyVolunteerRole: widget.onVerifyVolunteerRole,
            onWithdrawApplication: widget.onWithdrawApplication,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isResubmitting = false;
      });
      _showSnackBar(l10n.correctionResubmitErrorMessage, isError: true);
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

  String _formatQuotedMessage(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if ((trimmed.startsWith('"') && trimmed.endsWith('"')) ||
        (trimmed.startsWith('“') && trimmed.endsWith('”'))) {
      return trimmed;
    }
    return '"$trimmed"';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final record = widget.applicationRecord;
    final feedback = _feedback;
    final hasCorrectionPayload = record.requiresCorrection && feedback != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleCloseToHome();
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
                onLeadingPressed: _handleCloseToHome,
                leadingIcon: Icons.close_rounded,
                leadingTooltip: l10n.closeTooltip,
                leadingButtonKey:
                    const Key('volunteer_correction_close_button'),
                showLanguageSelector: false,
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white,
                          VolunteerRegPalette.sheetBg,
                        ],
                        stops: [0.0, 0.25],
                      ),
                    ),
                    child: !hasCorrectionPayload
                        ? _buildNoCorrectionFallback(l10n)
                        : SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildWarningIcon(),
                                const SizedBox(height: 16),
                                Text(
                                  l10n.applicationCorrectionHeading,
                                  textAlign: TextAlign.center,
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 23.5,
                                      fontWeight: FontWeight.w800,
                                      color: VolunteerRegPalette.navy,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Text(
                                    l10n.applicationCorrectionSubtitle,
                                    textAlign: TextAlign.center,
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 13.5,
                                        color: VolunteerRegPalette.mutedSlate,
                                        height: 1.45,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                _buildReviewMessageCard(l10n, feedback),
                                const SizedBox(height: 16),
                                _buildToFixAndAcceptedCard(
                                  l10n,
                                  record,
                                  feedback,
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
        bottomNavigationBar: !hasCorrectionPayload
            ? null
            : _buildResubmitFooter(l10n),
      ),
    );
  }

  Widget _buildNoCorrectionFallback(VolunteerRegistrationL10n l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: VolunteerRegPalette.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 36,
                color: VolunteerRegPalette.mutedSlate,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.correctionNoFeedbackFallback,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14,
                    color: VolunteerRegPalette.navy,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _handleCloseToHome,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VolunteerRegPalette.accentTeal,
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.goToHomeButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWarningIcon() {
    return Center(
      child: Container(
        key: const Key('volunteer_correction_warning_badge'),
        width: 72,
        height: 72,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFFFDEBD3),
        ),
        child: const Center(
          child: Icon(
            Icons.warning_amber_rounded,
            size: 34,
            color: Color(0xFFB45309),
          ),
        ),
      ),
    );
  }

  Widget _buildReviewMessageCard(
    VolunteerRegistrationL10n l10n,
    VolunteerApplicationReviewFeedback feedback,
  ) {
    final quoted = _formatQuotedMessage(feedback.adminMessage);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0A2248),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.messageFromReviewTeamHeading,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              quoted,
              key: const Key('volunteer_correction_admin_message'),
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13.5,
                  color: VolunteerRegPalette.fieldLabel,
                  height: 1.48,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.reviewedOnDateText(feedback.reviewedAt),
            key: const Key('volunteer_correction_reviewed_date'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToFixAndAcceptedCard(
    VolunteerRegistrationL10n l10n,
    VolunteerApplicationRecord record,
    VolunteerApplicationReviewFeedback feedback,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0A2248),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.toFixHeading,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < feedback.requirementsToFix.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildCorrectionItemTile(
              l10n,
              record,
              feedback.requirementsToFix[i],
            ),
          ],
          if (feedback.acceptedItems.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              l10n.alreadyAcceptedHeading,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: VolunteerRegPalette.navy,
                ),
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < feedback.acceptedItems.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.check_rounded,
                    size: 17,
                    color: Color(0xFF16A34A),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.acceptedItemLabel(
                        feedback.acceptedItems[i],
                        record.idType,
                      ),
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 13.5,
                          color: VolunteerRegPalette.navy,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildCorrectionItemTile(
    VolunteerRegistrationL10n l10n,
    VolunteerApplicationRecord record,
    VolunteerCorrectionRequirement requirement,
  ) {
    final isFixed = _recaptured.containsKey(requirement.itemType);
    final title = requirement.customTitle?.trim().isNotEmpty == true
        ? requirement.customTitle!.trim()
        : l10n.correctionItemTitle(requirement.itemType, record.idType);
    final itemIcon = requirement.itemType == VolunteerCorrectionItemType.facePhoto
        ? Icons.photo_camera_outlined
        : Icons.badge_outlined;

    return Container(
      key: Key('volunteer_correction_item_${requirement.itemType.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: isFixed
            ? VolunteerRegPalette.uploadedCardBg
            : const Color(0xFFFFF6ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFixed
              ? VolunteerRegPalette.uploadedCardBorder
              : const Color(0xFFF2C69B),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isFixed ? Icons.check_circle_outline_rounded : itemIcon,
            size: 21,
            color: isFixed
                ? VolunteerRegPalette.uploadedCardBorder
                : const Color(0xFFB45309),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isFixed ? l10n.retakenReadyStatus : requirement.reason,
                  style: l10n.applyStyle(
                    TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: isFixed
                          ? const Color(0xFF15803D)
                          : const Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            key: Key('volunteer_correction_retake_${requirement.itemType.name}'),
            onPressed: _isResubmitting || _isCapturing
                ? null
                : () => _handleRetakeItem(requirement),
            style: OutlinedButton.styleFrom(
              foregroundColor: VolunteerRegPalette.accentTeal,
              backgroundColor: Colors.white,
              side: const BorderSide(
                color: VolunteerRegPalette.accentTeal,
                width: 1.25,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              minimumSize: const Size(74, 38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              l10n.retakeButton,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResubmitFooter(VolunteerRegistrationL10n l10n) {
    final enabled = _allCorrectionsCompleted && !_isResubmitting;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: VolunteerRegPalette.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: SizedBox(
            height: 50,
            child: ElevatedButton(
              key: const Key('volunteer_correction_resubmit_button'),
              onPressed: enabled ? _handleResubmit : null,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: enabled
                    ? VolunteerRegPalette.accentTeal
                    : VolunteerRegPalette.disabledButtonBg,
                disabledBackgroundColor: VolunteerRegPalette.disabledButtonBg,
                foregroundColor: Colors.white,
                disabledForegroundColor: VolunteerRegPalette.disabledButtonFg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isResubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      l10n.resubmitForReviewButton,
                      style: l10n.applyStyle(
                        TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: enabled
                              ? Colors.white
                              : VolunteerRegPalette.disabledButtonFg,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
