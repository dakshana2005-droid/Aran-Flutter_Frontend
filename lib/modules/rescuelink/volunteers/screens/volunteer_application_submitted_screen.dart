import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart' show AppRoutes;
import '../../home/screens/rescuelink_home_screen.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_application_approved_screen.dart';
import 'volunteer_application_correction_screen.dart';

/// Optional callback invoked when the user confirms "Withdraw & report".
/// Should return `true` only if withdrawal succeeded (or was intentionally simulated in preview).
typedef VolunteerWithdrawCallback = Future<bool> Function(
  VolunteerApplicationRecord record,
);

/// VOL-06: Volunteer Application Submitted screen.
class VolunteerApplicationSubmittedScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerLanguage initialLanguage;
  final ValueChanged<VolunteerLanguage>? onLanguageChanged;
  final VoidCallback? onGoToHome;
  final VolunteerWithdrawCallback? onWithdrawApplication;
  final VoidCallback? onOpenVolunteerDashboard;
  final VolunteerRoleAuthorizationCheck? onVerifyVolunteerRole;
  final VolunteerCorrectionCaptureCallback? onCaptureCorrectionItem;
  final VolunteerCorrectionResubmitCallback? onResubmitCorrections;
  final bool hasApprovedReviewTimeframe;
  final String? reviewTimeframeText;

  const VolunteerApplicationSubmittedScreen({
    super.key,
    required this.applicationRecord,
    this.initialLanguage = VolunteerLanguage.en,
    this.onLanguageChanged,
    this.onGoToHome,
    this.onWithdrawApplication,
    this.onOpenVolunteerDashboard,
    this.onVerifyVolunteerRole,
    this.onCaptureCorrectionItem,
    this.onResubmitCorrections,
    this.hasApprovedReviewTimeframe = false,
    this.reviewTimeframeText,
  });

  @override
  State<VolunteerApplicationSubmittedScreen> createState() =>
      _VolunteerApplicationSubmittedScreenState();
}

class _VolunteerApplicationSubmittedScreenState
    extends State<VolunteerApplicationSubmittedScreen> {
  late VolunteerLanguage _activeLanguage;
  late VolunteerApplicationRecord _record;
  bool _isProcessingWithdraw = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(_activeLanguage);

  @override
  void initState() {
    super.initState();
    _activeLanguage = widget.initialLanguage;
    _record = widget.applicationRecord;
  }

  @override
  void didUpdateWidget(covariant VolunteerApplicationSubmittedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.applicationRecord != widget.applicationRecord) {
      _record = widget.applicationRecord;
    }
    if (oldWidget.initialLanguage != widget.initialLanguage) {
      _activeLanguage = widget.initialLanguage;
    }
  }

  void _handleExitToHome() {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    RescueLinkHomeScreen.selectTab(0);
    if (widget.onGoToHome != null) {
      widget.onGoToHome!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.rescueLinkHome);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/rescuelink-home'),
        builder: (_) => const RescueLinkHomeScreen(),
      ),
      (route) => false,
    );
  }

  Future<void> _handleWithdrawTap() async {
    if (_isProcessingWithdraw) return;
    final l10n = _l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          l10n.withdrawConfirmTitle,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: VolunteerRegPalette.navy,
            ),
          ),
        ),
        content: Text(
          l10n.withdrawConfirmBody,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 14,
              color: VolunteerRegPalette.mutedSlate,
              height: 1.45,
            ),
          ),
        ),
        actions: [
          TextButton(
            key: const Key('volunteer_withdraw_dialog_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              l10n.withdrawCancelButton,
              style: l10n.applyStyle(
                const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: VolunteerRegPalette.mutedSlate,
                ),
              ),
            ),
          ),
          TextButton(
            key: const Key('volunteer_withdraw_dialog_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.withdrawConfirmButton,
              style: l10n.applyStyle(
                const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: VolunteerRegPalette.requiredRed,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final withdrawCallback = widget.onWithdrawApplication;
    if (withdrawCallback == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_l10n.withdrawBackendPendingMessage),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() {
      _isProcessingWithdraw = true;
    });

    try {
      final ok = await withdrawCallback(_record);
      if (!mounted) return;
      if (ok) {
        setState(() {
          _record = _record.copyWith(status: VolunteerApplicationStatus.withdrawn);
          _isProcessingWithdraw = false;
        });
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_l10n.withdrawSimulatedCompletedMessage),
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        setState(() {
          _isProcessingWithdraw = false;
        });
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_l10n.withdrawBackendPendingMessage),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isProcessingWithdraw = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_record.requiresCorrection) {
      return VolunteerApplicationCorrectionScreen(
        applicationRecord: _record,
        initialLanguage: _activeLanguage,
        onCloseToHome: widget.onGoToHome,
        onCaptureCorrectionItem: widget.onCaptureCorrectionItem,
        onResubmitCorrections: widget.onResubmitCorrections,
        onOpenVolunteerDashboard: widget.onOpenVolunteerDashboard,
        onVerifyVolunteerRole: widget.onVerifyVolunteerRole,
        onWithdrawApplication: widget.onWithdrawApplication,
      );
    }

    if (_record.canOpenApprovedScreen) {
      return VolunteerApplicationApprovedScreen(
        applicationRecord: _record,
        initialLanguage: _activeLanguage,
        onCloseToHome: widget.onGoToHome,
        onOpenVolunteerDashboard: widget.onOpenVolunteerDashboard,
        onVerifyVolunteerRole: widget.onVerifyVolunteerRole,
      );
    }

    final l10n = _l10n;
    final localizedSkills = _record.selectedSkills
        .map(l10n.skillDisplayLabel)
        .join(', ');
    final maskedPhone = _record.maskedPhoneNumber ?? '••••••••';
    final maskedIdValue =
        '${l10n.idShortLabel(_record.idType)} · ${_record.maskedDocumentNumber ?? '••••••••'}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleExitToHome();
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
                activeLanguage: _activeLanguage,
                onLanguageChanged: (lang) {
                  setState(() {
                    _activeLanguage = lang;
                  });
                  widget.onLanguageChanged?.call(lang);
                },
                onLeadingPressed: _handleExitToHome,
                leadingIcon: Icons.close_rounded,
                leadingTooltip: l10n.closeTooltip,
                leadingButtonKey:
                    const Key('volunteer_submitted_close_button'),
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
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        28,
                        20,
                        28 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              key: const Key('volunteer_submitted_clock_icon'),
                              width: 66,
                              height: 66,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: VolunteerRegPalette.completedStepBg,
                              ),
                              child: const Icon(
                                Icons.schedule_rounded,
                                size: 32,
                                color: VolunteerRegPalette.accentTeal,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            l10n.applicationSubmittedHeading,
                            textAlign: TextAlign.center,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: VolunteerRegPalette.navy,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.applicationSubmittedSubtitle,
                            textAlign: TextAlign.center,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 13.5,
                                color: VolunteerRegPalette.mutedSlate,
                                height: 1.45,
                              ),
                            ),
                          ),
                          if (_record.isSimulatedPreview) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: Container(
                                key: const Key(
                                  'volunteer_simulated_preview_badge',
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B),
                                  ),
                                ),
                                child: Text(
                                  l10n.simulatedPreviewStatusBadge,
                                  textAlign: TextAlign.center,
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          _buildReviewTimelineCard(l10n),
                          const SizedBox(height: 16),
                          _buildSubmittedDetailsCard(
                            l10n: l10n,
                            maskedPhone: maskedPhone,
                            localizedSkills: localizedSkills,
                            maskedIdValue: maskedIdValue,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            l10n.keepUsingRescueLinkMessage,
                            textAlign: TextAlign.center,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 13,
                                color: VolunteerRegPalette.mutedSlate,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              key: const Key(
                                'volunteer_submitted_go_home_button',
                              ),
                              onPressed: _handleExitToHome,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: VolunteerRegPalette.accentTeal,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                l10n.goToHomeButton,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: InkWell(
                              key: const Key('volunteer_withdraw_report_link'),
                              onTap: _isProcessingWithdraw
                                  ? null
                                  : _handleWithdrawTap,
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: Text(
                                  l10n.withdrawAndReportLink,
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: VolunteerRegPalette.requiredRed,
                                      decoration: TextDecoration.underline,
                                      decorationColor:
                                          VolunteerRegPalette.requiredRed,
                                    ),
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
      ),
    );
  }

  Widget _buildReviewTimelineCard(VolunteerRegistrationL10n l10n) {
    final timeframe = widget.reviewTimeframeText?.trim();
    final reviewStatusText = widget.hasApprovedReviewTimeframe &&
            timeframe != null &&
            timeframe.isNotEmpty
        ? '${l10n.timelineAdminReviewSubtitle} · $timeframe'
        : l10n.timelineAdminReviewSubtitle;

    return Container(
      key: const Key('volunteer_submitted_timeline_card'),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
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
        children: [
          _TimelineStageRow(
            l10n: l10n,
            indicator: Container(
              key: const Key('volunteer_timeline_check_indicator'),
              width: 26,
              height: 26,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF16A34A),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
            title: l10n.timelineSubmittedTitle,
            titleColor: VolunteerRegPalette.navy,
            titleWeight: FontWeight.w600,
            subtitle: l10n.formatSubmittedDateTime(_record.submittedAt),
            subtitleColor: VolunteerRegPalette.mutedSlate,
            subtitleWeight: FontWeight.w400,
            connectorColor: VolunteerRegPalette.accentTeal,
            isLast: false,
          ),
          _TimelineStageRow(
            l10n: l10n,
            indicator: Container(
              key: const Key('volunteer_timeline_review_indicator'),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(
                  color: VolunteerRegPalette.accentTeal,
                  width: 2,
                ),
              ),
              child: Center(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: VolunteerRegPalette.accentTeal,
                  ),
                ),
              ),
            ),
            title: l10n.timelineAdminReviewTitle,
            titleColor: VolunteerRegPalette.navy,
            titleWeight: FontWeight.w600,
            subtitle: reviewStatusText,
            subtitleColor: VolunteerRegPalette.accentTeal,
            subtitleWeight: FontWeight.w600,
            connectorColor: VolunteerRegPalette.stepInactiveBorder,
            isLast: false,
          ),
          _TimelineStageRow(
            l10n: l10n,
            indicator: Container(
              key: const Key('volunteer_timeline_locked_indicator'),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(
                  color: const Color(0xFFCBD5E1),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: Color(0xFF64748B),
              ),
            ),
            title: l10n.timelineDashboardTitle,
            titleColor: const Color(0xFF64748B),
            titleWeight: FontWeight.w600,
            subtitle: l10n.timelineDashboardLockedSubtitle,
            subtitleColor: VolunteerRegPalette.mutedSlate,
            subtitleWeight: FontWeight.w400,
            connectorColor: Colors.transparent,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmittedDetailsCard({
    required VolunteerRegistrationL10n l10n,
    required String maskedPhone,
    required String localizedSkills,
    required String maskedIdValue,
  }) {
    const rowDivider = Divider(height: 1, color: Color(0xFFEDF2F7));

    return Container(
      key: const Key('volunteer_submitted_details_card'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: VolunteerRegPalette.sectionIconBadgeBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  size: 17,
                  color: VolunteerRegPalette.accentTeal,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                l10n.submittedDetailsCardTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summaryNameLabel,
            value: _record.applicantName,
          ),
          rowDivider,
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summaryPhoneLabel,
            value: maskedPhone,
          ),
          rowDivider,
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summaryLocationLabel,
            value:
                '${l10n.districtDisplayName(_record.district)} · ${l10n.dsDivisionDisplayName(_record.dsDivision, district: _record.district)}',
          ),
          rowDivider,
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summarySkillsLabel,
            value: localizedSkills,
          ),
          rowDivider,
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summaryIdLabel,
            value: maskedIdValue,
          ),
        ],
      ),
    );
  }
}

class _TimelineStageRow extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final Widget indicator;
  final String title;
  final Color titleColor;
  final FontWeight titleWeight;
  final String subtitle;
  final Color subtitleColor;
  final FontWeight subtitleWeight;
  final Color connectorColor;
  final bool isLast;

  const _TimelineStageRow({
    required this.l10n,
    required this.indicator,
    required this.title,
    required this.titleColor,
    required this.titleWeight,
    required this.subtitle,
    required this.subtitleColor,
    required this.subtitleWeight,
    required this.connectorColor,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              indicator,
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.8,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: connectorColor,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: l10n.applyStyle(
                      TextStyle(
                        fontSize: 13.5,
                        fontWeight: titleWeight,
                        color: titleColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: l10n.applyStyle(
                      TextStyle(
                        fontSize: 12.5,
                        fontWeight: subtitleWeight,
                        color: subtitleColor,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSummaryRow extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final String label;
  final String value;

  const _DetailSummaryRow({
    required this.l10n,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13.5,
                  color: VolunteerRegPalette.navy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
