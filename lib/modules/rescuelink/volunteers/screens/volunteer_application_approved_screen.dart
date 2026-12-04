import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_home_dashboard_screen.dart';

/// Optional async verifier invoked before opening the production Volunteer Dashboard
/// so permissions are checked server-side / authoritatively rather than trusted
/// from client UI navigation alone.
typedef VolunteerRoleAuthorizationCheck = Future<bool> Function(
  VolunteerApplicationRecord record,
);

/// VOL-07: Volunteer Application Approved screen.
///
/// Only renders approved content when [applicationRecord.canOpenApprovedScreen]
/// is true. Pending, rejected, withdrawn, or unsubmitted states cannot view
/// volunteer approval details or access the Volunteer Dashboard.
class VolunteerApplicationApprovedScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerLanguage initialLanguage;
  final VoidCallback? onCloseToHome;
  final VoidCallback? onOpenVolunteerDashboard;
  final VolunteerRoleAuthorizationCheck? onVerifyVolunteerRole;

  const VolunteerApplicationApprovedScreen({
    super.key,
    required this.applicationRecord,
    this.initialLanguage = VolunteerLanguage.en,
    this.onCloseToHome,
    this.onOpenVolunteerDashboard,
    this.onVerifyVolunteerRole,
  });

  @override
  State<VolunteerApplicationApprovedScreen> createState() =>
      _VolunteerApplicationApprovedScreenState();
}

class _VolunteerApplicationApprovedScreenState
    extends State<VolunteerApplicationApprovedScreen> {
  bool _isCheckingDashboardAccess = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  void _handleCloseToHome() {
    if (widget.onCloseToHome != null) {
      widget.onCloseToHome!();
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _handleOpenDashboard() async {
    if (_isCheckingDashboardAccess) return;
    final l10n = _l10n;
    final record = widget.applicationRecord;

    if (!record.canAccessVolunteerDashboard) {
      _showSnackBar(l10n.volunteerApprovalRequiredError, isError: true);
      return;
    }

    if (widget.onVerifyVolunteerRole != null) {
      setState(() {
        _isCheckingDashboardAccess = true;
      });
      bool isAuthorized = false;
      try {
        isAuthorized = await widget.onVerifyVolunteerRole!(record);
      } catch (_) {
        isAuthorized = false;
      }
      if (!mounted) return;
      setState(() {
        _isCheckingDashboardAccess = false;
      });
      if (!isAuthorized) {
        _showSnackBar(l10n.volunteerApprovalRequiredError, isError: true);
        return;
      }
    }

    if (widget.onOpenVolunteerDashboard != null) {
      widget.onOpenVolunteerDashboard!();
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-home-dashboard'),
        builder: (_) => VolunteerHomeDashboardScreen(
          applicationRecord: record,
          initialLanguage: widget.initialLanguage,
          onVerifyVolunteerRole: widget.onVerifyVolunteerRole,
          onExitUnauthorized: _handleCloseToHome,
        ),
      ),
    );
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

  List<String> _buildProfileChips(VolunteerRegistrationL10n l10n) {
    final record = widget.applicationRecord;
    final chips = <String>[
      ...record.selectedSkills.map(l10n.skillDisplayLabel),
    ];

    final locationParts = [
      if (record.district.trim().isNotEmpty)
        l10n.districtDisplayName(record.district.trim()),
      if (record.dsDivision.trim().isNotEmpty)
        l10n.dsDivisionDisplayName(
          record.dsDivision.trim(),
          district: record.district.trim(),
        ),
    ];
    if (locationParts.isNotEmpty) {
      chips.add(locationParts.join(' · '));
    }

    final distance = record.travelDistance?.trim();
    if (distance != null && distance.isNotEmpty) {
      chips.add(l10n.travelDistanceDisplayLabel(distance));
    }
    return chips;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final record = widget.applicationRecord;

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
                    const Key('volunteer_approved_close_button'),
                showLanguageSelector: false,
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: Container(
                    color: VolunteerRegPalette.sheetBg,
                    child: !record.canOpenApprovedScreen
                        ? _buildUnapprovedGateView(l10n)
                        : SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildApprovedCheckmark(),
                                const SizedBox(height: 18),
                                Text(
                                  l10n.applicationApprovedHeading,
                                  textAlign: TextAlign.center,
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 25,
                                      fontWeight: FontWeight.w800,
                                      color: VolunteerRegPalette.navy,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: Text(
                                    l10n.applicationApprovedSubtitle(
                                      record.applicantName,
                                    ),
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
                                const SizedBox(height: 24),
                                _buildVolunteerProfileCard(l10n),
                                const SizedBox(height: 16),
                                _buildWhatHappensNextCard(l10n),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: !record.canOpenApprovedScreen
            ? null
            : _buildOpenDashboardFooter(l10n),
      ),
    );
  }

  Widget _buildUnapprovedGateView(VolunteerRegistrationL10n l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          key: const Key('volunteer_approved_access_denied_card'),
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
                Icons.lock_outline_rounded,
                size: 38,
                color: VolunteerRegPalette.mutedSlate,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.volunteerApprovalRequiredError,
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

  Widget _buildApprovedCheckmark() {
    return Center(
      child: Container(
        key: const Key('volunteer_approved_checkmark'),
        width: 78,
        height: 78,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFFE3F5EC),
        ),
        child: Center(
          child: Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF16A34A),
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVolunteerProfileCard(VolunteerRegistrationL10n l10n) {
    final record = widget.applicationRecord;
    final chips = _buildProfileChips(l10n);
    final approvedDateText = l10n.formatApprovedDate(record.approvedAt!);
    final volunteerIdText = record.volunteerId!.trim();

    return Container(
      key: const Key('volunteer_approved_profile_card'),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.yourVolunteerProfileHeading,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: chips.map((chipLabel) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F7F5),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFFB5E5DF),
                  ),
                ),
                child: Text(
                  chipLabel,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: VolunteerRegPalette.accentTeal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.approvedOnAndVolunteerId(approvedDateText, volunteerIdText),
            key: const Key('volunteer_approved_meta_text'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: VolunteerRegPalette.mutedSlate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhatHappensNextCard(VolunteerRegistrationL10n l10n) {
    return Container(
      key: const Key('volunteer_approved_next_card'),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.whatHappensNextHeading,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _NumberedInstructionRow(
            number: '1',
            l10n: l10n,
            text: l10n.whatHappensNextStep1,
          ),
          const SizedBox(height: 14),
          _NumberedInstructionRow(
            number: '2',
            l10n: l10n,
            text: l10n.whatHappensNextStep2,
          ),
        ],
      ),
    );
  }

  Widget _buildOpenDashboardFooter(VolunteerRegistrationL10n l10n) {
    return Container(
      color: VolunteerRegPalette.sheetBg,
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        18 + MediaQuery.paddingOf(context).bottom,
      ),
      child: SizedBox(
        height: 50,
        child: Material(
          color: VolunteerRegPalette.accentTeal,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: const Key('volunteer_open_dashboard_button'),
            onTap: _isCheckingDashboardAccess ? null : _handleOpenDashboard,
            borderRadius: BorderRadius.circular(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isCheckingDashboardAccess) ...[
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    l10n.openVolunteerDashboardButton,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberedInstructionRow extends StatelessWidget {
  final String number;
  final VolunteerRegistrationL10n l10n;
  final String text;

  const _NumberedInstructionRow({
    required this.number,
    required this.l10n,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: VolunteerRegPalette.headerTeal,
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: VolunteerRegPalette.accentTeal,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.fieldLabel,
                height: 1.45,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
