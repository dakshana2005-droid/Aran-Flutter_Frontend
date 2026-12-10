import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_emergency_sos_popup.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_delivery_completed_screen.dart'
    show VolunteerDeliveryConnectivityPill;
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell;

/// Screen 37: Ground Incident Report Sent confirmation.
///
/// Opened strictly after server acknowledgement of a ground incident report.
/// Supports returning to the Volunteer Dashboard ("Back to home") or opening a
/// brand-new unpopulated report ("Report another").
class VolunteerIncidentReportSentScreen extends StatelessWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerIncidentReportRecord reportRecord;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final VoidCallback? onBackToHome;
  final ValueChanged<BuildContext>? onReportAnother;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final Future<void> Function()? onSosTriggered;

  const VolunteerIncidentReportSentScreen({
    super.key,
    required this.applicationRecord,
    required this.reportRecord,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.onBackToHome,
    this.onReportAnother,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
  });

  String _incidentTypeLabel(
    VolunteerRegistrationL10n l10n,
    VolunteerIncidentType type,
  ) {
    return switch (type) {
      VolunteerIncidentType.flood => l10n.incidentTypeFlood,
      VolunteerIncidentType.landslide => l10n.incidentTypeLandslide,
      VolunteerIncidentType.fire => l10n.incidentTypeFire,
      VolunteerIncidentType.roadBlocked => l10n.incidentTypeRoadBlocked,
      VolunteerIncidentType.other => l10n.incidentTypeOther,
    };
  }

  String _severityLabel(
    VolunteerRegistrationL10n l10n,
    VolunteerIncidentSeverity severity,
  ) {
    return switch (severity) {
      VolunteerIncidentSeverity.low => l10n.severityLowTitle,
      VolunteerIncidentSeverity.medium => l10n.severityMediumTitle,
      VolunteerIncidentSeverity.high => l10n.severityHighTitle,
    };
  }

  void _navigateBackHome(BuildContext context) {
    if (onBackToHome != null) {
      onBackToHome!();
      return;
    }
    Navigator.of(context).popUntil(
      (route) =>
          route.settings.name == '/volunteer-home-dashboard' || route.isFirst,
    );
  }

  Future<void> _handleSos(
    BuildContext context,
    VolunteerRegistrationL10n l10n,
  ) async {
    if (onSosTriggered != null) {
      await onSosTriggered!();
      return;
    }
    await showVolunteerEmergencySosPopup(
      context: context,
      applicationRecord: applicationRecord,
      l10n: l10n,
      hasInternetConnection: hasInternetConnection,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = VolunteerRegistrationL10n(initialLanguage);
    final isHighSeverity =
        reportRecord.severity == VolunteerIncidentSeverity.high;
    final statusText =
        reportRecord.status == VolunteerIncidentReportStatus.sentUnderReview &&
                reportRecord.supportsAdminReview
            ? l10n.statusSentUnderReview
            : l10n.statusAcknowledged;

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: initialLanguage,
              onLanguageChanged: (_) {},
              onLeadingPressed: () => _navigateBackHome(context),
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey:
                  const Key('volunteer_incident_sent_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_incident_sent_notification_button'),
                unreadCount: unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: onNotificationsPressed ?? () {},
              ),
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
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.reportSentTitle,
                              key: const Key('volunteer_incident_sent_title'),
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: VolunteerRegPalette.navy,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.reportReferenceSubtitle(
                                reportRecord.referenceCode,
                              ),
                              key: const Key(
                                'volunteer_incident_sent_reference_subtitle',
                              ),
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 13.5,
                                  color: VolunteerRegPalette.mutedSlate,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      VolunteerDeliveryConnectivityPill(
                        isOnline: hasInternetConnection,
                        l10n: l10n,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    key: const Key('volunteer_incident_sent_success_card'),
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF7EF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: const BoxDecoration(
                            color: Color(0xFF15803D),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l10n.reportSentTitle,
                          textAlign: TextAlign.center,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF14532D),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          reportRecord.supportsAdminReview
                              ? l10n.reportSentAdminReviewBody
                              : l10n.reportSentAcknowledgedBody,
                          key: const Key('volunteer_incident_sent_review_body'),
                          textAlign: TextAlign.center,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF166534),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    key: const Key('volunteer_incident_sent_summary_card'),
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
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
                      children: [
                        _SummaryRow(
                          label: l10n.referenceFieldLabel,
                          value: reportRecord.referenceCode,
                          l10n: l10n,
                        ),
                        const Divider(height: 18, color: Color(0xFFEFF3F6)),
                        _SummaryRow(
                          label: l10n.typeFieldLabel,
                          value: _incidentTypeLabel(l10n, reportRecord.type),
                          l10n: l10n,
                        ),
                        const Divider(height: 18, color: Color(0xFFEFF3F6)),
                        _SummaryRow(
                          label: l10n.severityFieldLabel,
                          value: _severityLabel(l10n, reportRecord.severity),
                          valueColor: isHighSeverity
                              ? VolunteerRegPalette.requiredRed
                              : VolunteerRegPalette.navy,
                          l10n: l10n,
                        ),
                        const Divider(height: 18, color: Color(0xFFEFF3F6)),
                        _SummaryRow(
                          label: l10n.locationFieldLabel,
                          value: reportRecord.location.displayName,
                          l10n: l10n,
                        ),
                        const Divider(height: 18, color: Color(0xFFEFF3F6)),
                        _SummaryRow(
                          label: l10n.statusFieldLabel,
                          value: statusText,
                          l10n: l10n,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    key: const Key('volunteer_incident_sent_back_home_button'),
                    onPressed: () => _navigateBackHome(context),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: VolunteerRegPalette.accentTeal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Text(
                      l10n.backToHomeButton,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: InkWell(
                      key: const Key(
                        'volunteer_incident_sent_report_another_link',
                      ),
                      borderRadius: BorderRadius.circular(8),
                      onTap: onReportAnother != null
                          ? () => onReportAnother!(context)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Text(
                          l10n.reportAnotherLink,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: VolunteerRegPalette.navy,
                              decoration: TextDecoration.underline,
                              decorationColor: VolunteerRegPalette.navy,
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
          VolunteerBottomNavBar(
            l10n: l10n,
            activeTab: VolunteerNavTab.home,
            onTabSelected: (tab) {
              if (tab == VolunteerNavTab.home) {
                _navigateBackHome(context);
                return;
              }
              onTabSelected?.call(tab);
            },
            onSosTriggered: () => _handleSos(context, l10n),
            onSosShortTap: () {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(l10n.sosHoldHintMessage),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                  ),
                );
            },
          ),
        ],
      ),
    ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final VolunteerRegistrationL10n l10n;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.mutedSlate,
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
              TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: valueColor ?? VolunteerRegPalette.navy,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
