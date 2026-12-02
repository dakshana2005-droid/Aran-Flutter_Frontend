import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_registration_chrome.dart';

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

  const VolunteerApplicationSubmittedScreen({
    super.key,
    required this.applicationRecord,
    this.initialLanguage = VolunteerLanguage.en,
    this.onLanguageChanged,
    this.onGoToHome,
    this.onWithdrawApplication,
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

  void _handleExitToHome() {
    if (widget.onGoToHome != null) {
      widget.onGoToHome!();
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final yyyy = local.year.toString().padLeft(4, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd · $hh:$min';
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
    final l10n = _l10n;
    final localizedSkills = _record.selectedSkills
        .map(l10n.skillDisplayLabel)
        .join(', ');
    final localizedAvailability = [
      if (_record.availability != null && _record.availability!.isNotEmpty)
        l10n.availabilityDisplayLabel(_record.availability!),
      if (_record.travelDistance != null && _record.travelDistance!.isNotEmpty)
        l10n.travelDistanceDisplayLabel(_record.travelDistance!),
    ].join(' · ');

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
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: Container(
                    color: Colors.white,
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
                              width: 68,
                              height: 68,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: VolunteerRegPalette.completedStepBg,
                              ),
                              child: const Icon(
                                Icons.schedule_rounded,
                                size: 34,
                                color: VolunteerRegPalette.accentTeal,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_record.isSimulatedPreview) ...[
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
                            const SizedBox(height: 12),
                          ],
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
                          const SizedBox(height: 22),
                          _buildReviewTimelineCard(l10n),
                          const SizedBox(height: 16),
                          _buildSubmittedDetailsCard(
                            l10n: l10n,
                            localizedSkills: localizedSkills,
                            localizedAvailability: localizedAvailability,
                          ),
                          const SizedBox(height: 18),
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
                                    fontWeight: FontWeight.w700,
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VolunteerRegPalette.sheetBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
      ),
      child: Column(
        children: [
          _TimelineStageRow(
            l10n: l10n,
            icon: Icons.check_rounded,
            iconBgColor: VolunteerRegPalette.uploadedCardBorder,
            iconColor: Colors.white,
            title: l10n.timelineSubmittedTitle,
            subtitle: _formatTimestamp(_record.submittedAt),
            connectorColor: VolunteerRegPalette.accentTeal,
            isLast: false,
          ),
          _TimelineStageRow(
            l10n: l10n,
            icon: Icons.manage_search_rounded,
            iconBgColor: VolunteerRegPalette.accentTeal,
            iconColor: Colors.white,
            title: l10n.timelineAdminReviewTitle,
            subtitle: l10n.timelineAdminReviewSubtitle,
            connectorColor: VolunteerRegPalette.stepInactiveBorder,
            isLast: false,
          ),
          _TimelineStageRow(
            l10n: l10n,
            icon: Icons.lock_outline_rounded,
            iconBgColor: VolunteerRegPalette.disabledButtonBg,
            iconColor: VolunteerRegPalette.stepMuted,
            title: l10n.timelineDashboardTitle,
            subtitle: l10n.timelineDashboardLockedSubtitle,
            connectorColor: Colors.transparent,
            isLast: true,
            isMuted: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmittedDetailsCard({
    required VolunteerRegistrationL10n l10n,
    required String localizedSkills,
    required String localizedAvailability,
  }) {
    final isWithdrawn = _record.status == VolunteerApplicationStatus.withdrawn;
    final statusLabel = isWithdrawn
        ? l10n.statusWithdrawn
        : l10n.statusPendingAdminReview;

    return Container(
      key: const Key('volunteer_submitted_details_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: VolunteerRegPalette.sectionIconBadgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  size: 16,
                  color: VolunteerRegPalette.accentTeal,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                l10n.submittedDetailsCardTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          const SizedBox(height: 12),
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summaryApplicantLabel,
            value: _record.applicantName,
          ),
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summaryLocationLabel,
            value: '${_record.district} · ${_record.dsDivision}',
          ),
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summarySkillsLabel,
            value: localizedSkills,
          ),
          if (localizedAvailability.isNotEmpty)
            _DetailSummaryRow(
              l10n: l10n,
              label: l10n.summaryAvailabilityLabel,
              value: localizedAvailability,
            ),
          _DetailSummaryRow(
            l10n: l10n,
            label: l10n.summaryIdTypeLabel,
            value: l10n.idTypeDisplayName(_record.idType),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  l10n.summaryStatusLabel,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 12.5,
                      color: VolunteerRegPalette.mutedSlate,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isWithdrawn
                          ? const Color(0xFFFEE2E2)
                          : VolunteerRegPalette.completedStepBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      statusLabel,
                      style: l10n.applyStyle(
                        TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isWithdrawn
                              ? VolunteerRegPalette.requiredRed
                              : VolunteerRegPalette.accentTeal,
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
    );
  }
}

class _TimelineStageRow extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color connectorColor;
  final bool isLast;
  final bool isMuted;

  const _TimelineStageRow({
    required this.l10n,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.connectorColor,
    required this.isLast,
    this.isMuted = false,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconBgColor,
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: connectorColor,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: l10n.applyStyle(
                      TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isMuted
                            ? VolunteerRegPalette.mutedSlate
                            : VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 12,
                        color: VolunteerRegPalette.mutedSlate,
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
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12.5,
                  color: VolunteerRegPalette.mutedSlate,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13,
                  color: VolunteerRegPalette.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
