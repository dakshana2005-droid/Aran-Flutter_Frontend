import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../home/repositories/rescue_profile_repository.dart';
import '../../home/screens/rescuelink_home_screen.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_emergency_sos_popup.dart';
import '../widgets/volunteer_registration_chrome.dart';
import '../widgets/volunteer_switch_mode_sheet.dart';
import 'volunteer_delivery_completed_screen.dart'
    show VolunteerDeliveryConnectivityPill;
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell;

typedef VolunteerCheckModeSwitchCallback
    = Future<VolunteerModeSwitchCheckResult> Function();
typedef VolunteerConfirmModeSwitchCallback = Future<bool> Function();

/// Screen 43: Volunteer Profile screen.
///
/// Displays authorized volunteer identity summary with the standard
/// horizontal gradient, confirmed task statistics, 6 profile menu items,
/// language switching (EN/TA/SI), and Screens 44–45 mode-switching bottom
/// sheets.
class VolunteerProfileScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerProfileStats stats;
  final int emergencyContactsCount;
  final List<VolunteerTaskItem> activeTasks;
  final Uint8List? volunteerPhotoBytes;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final VolunteerCheckModeSwitchCallback? onCheckModeSwitchEligibility;
  final VolunteerConfirmModeSwitchCallback? onConfirmSwitchToUser;
  final VoidCallback? onSwitchedToUserMode;
  final VoidCallback? onGoToMyTasks;
  final VoidCallback? onOpenEmergencyContacts;
  final VoidCallback? onOpenSkillsAvailability;
  final VoidCallback? onOpenDigitalVolunteerId;
  final ValueChanged<VolunteerLanguage>? onLanguageChanged;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final Future<void> Function()? onSosTriggered;

  const VolunteerProfileScreen({
    super.key,
    required this.applicationRecord,
    required this.stats,
    this.emergencyContactsCount = 0,
    this.activeTasks = const [],
    this.volunteerPhotoBytes,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.onCheckModeSwitchEligibility,
    this.onConfirmSwitchToUser,
    this.onSwitchedToUserMode,
    this.onGoToMyTasks,
    this.onOpenEmergencyContacts,
    this.onOpenSkillsAvailability,
    this.onOpenDigitalVolunteerId,
    this.onLanguageChanged,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
  });

  @override
  State<VolunteerProfileScreen> createState() => _VolunteerProfileScreenState();
}

class _VolunteerProfileScreenState extends State<VolunteerProfileScreen> {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late VolunteerLanguage _language;
  bool _isOpeningSos = false;

  VolunteerRegistrationL10n get _l10n => VolunteerRegistrationL10n(_language);

  bool get _isAuthorized => widget.applicationRecord.canAccessVolunteerDashboard;

  @override
  void initState() {
    super.initState();
    _language = widget.initialLanguage;
  }

  String _formatMonthYear(DateTime dt) =>
      '${_months[dt.month - 1]} ${dt.year}';

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final list = parts.toList();
    if (list.isEmpty) return 'V';
    if (list.length == 1) return list.first[0].toUpperCase();
    return '${list.first[0]}${list.last[0]}'.toUpperCase();
  }

  String _skillsSummary() {
    final rec = widget.applicationRecord;
    final skills = rec.selectedSkills.join(', ');
    final availability = (rec.availability ?? '').trim();
    final parts = <String>[
      if (skills.isNotEmpty) skills,
      if (availability.isNotEmpty) availability,
    ];
    return parts.join(' · ');
  }

  void _showPersonalInfoSheet() {
    final l10n = _l10n;
    final rec = widget.applicationRecord;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            22,
            22,
            20 + MediaQuery.paddingOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.profilePersonalInfoTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.profilePersonalInfoSubtitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13,
                    color: VolunteerRegPalette.mutedSlate,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _InfoRow(label: l10n.profileNameField, value: rec.applicantName),
              _InfoRow(
                label: l10n.profilePhoneField,
                value: rec.maskedPhoneNumber ?? '—',
              ),
              _InfoRow(
                label: l10n.profileIdField,
                value: rec.maskedDocumentNumber ?? '—',
              ),
              _InfoRow(
                label: l10n.locationFieldLabel,
                value: [
                  if (rec.dsDivision.trim().isNotEmpty) rec.dsDivision.trim(),
                  if (rec.district.trim().isNotEmpty) rec.district.trim(),
                ].join(', '),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(l10n.closeTooltip),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLanguageSheet() {
    final l10n = _l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            22,
            22,
            20 + MediaQuery.paddingOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.profileLanguageTitle,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (final lang in VolunteerLanguage.values)
                ListTile(
                  key: Key('volunteer_profile_lang_${lang.name}'),
                  title: Text(lang.selectorDisplayLabel),
                  trailing: _language == lang
                      ? const Icon(
                          Icons.check_rounded,
                          color: VolunteerRegPalette.accentTeal,
                        )
                      : null,
                  onTap: () {
                    setState(() => _language = lang);
                    final current =
                        RescueProfileRepository.instance.currentProfile;
                    RescueProfileRepository.instance.updateProfile(
                      current.copyWith(
                        preferredLanguage: lang.profileLanguageName,
                      ),
                    );
                    widget.onLanguageChanged?.call(lang);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleSwitchToUserMode() async {
    final l10n = _l10n;
    VolunteerModeSwitchCheckResult checkResult;
    if (widget.onCheckModeSwitchEligibility != null) {
      try {
        checkResult = await widget.onCheckModeSwitchEligibility!();
      } catch (_) {
        checkResult = VolunteerModeSwitchCheckResult(
          canSwitch: false,
          errorMessage: l10n.modeSwitchServiceUnavailableError,
        );
      }
    } else if (!widget.hasInternetConnection && widget.activeTasks.isEmpty) {
      checkResult = VolunteerModeSwitchCheckResult(
        canSwitch: false,
        errorMessage: l10n.modeSwitchServiceUnavailableError,
      );
    } else {
      final blockingRefs = widget.activeTasks
          .map((t) => (t.referenceCode ?? t.id).replaceFirst('Task ', ''))
          .toList();
      checkResult = VolunteerModeSwitchCheckResult(
        canSwitch: blockingRefs.isEmpty,
        blockingTaskRefs: blockingRefs,
      );
    }

    if (!mounted) return;
    final outcome = await showVolunteerSwitchModeBottomSheet(
      context: context,
      l10n: l10n,
      checkResult: checkResult,
      onConfirmSwitchToUser: widget.onConfirmSwitchToUser ??
          () async {
            if (!widget.hasInternetConnection) return false;
            return true;
          },
    );

    if (!mounted || outcome == null) return;
    switch (outcome) {
      case VolunteerSwitchModeSheetOutcome.switchedToUser:
        if (widget.onSwitchedToUserMode != null) {
          widget.onSwitchedToUserMode!();
          return;
        }
        RescueLinkHomeScreen.selectTab(0);
        await Navigator.of(context).pushAndRemoveUntil<void>(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/rescuelink-home'),
            builder: (_) => const RescueLinkHomeScreen(),
          ),
          (route) => false,
        );
        return;
      case VolunteerSwitchModeSheetOutcome.goToMyTasks:
        if (widget.onGoToMyTasks != null) {
          widget.onGoToMyTasks!();
          return;
        }
        widget.onTabSelected?.call(VolunteerNavTab.myTasks);
        return;
      case VolunteerSwitchModeSheetOutcome.stayAsVolunteer:
      case VolunteerSwitchModeSheetOutcome.closed:
        return;
    }
  }

  Future<void> _handleSos() async {
    if (_isOpeningSos) return;
    _isOpeningSos = true;
    try {
      if (widget.onSosTriggered != null) {
        await widget.onSosTriggered!();
        return;
      }
      await showVolunteerEmergencySosPopup(
        context: context,
        applicationRecord: widget.applicationRecord,
        l10n: _l10n,
        hasInternetConnection: widget.hasInternetConnection,
      );
    } finally {
      _isOpeningSos = false;
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final rec = widget.applicationRecord;
    final sinceDate = rec.approvedAt ?? rec.submittedAt;

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: _language,
              onLanguageChanged: (_) {},
              onLeadingPressed: () => Navigator.of(context).maybePop(),
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey: const Key('volunteer_profile_back_button'),
              showLeadingButton: false,
              alignLeadingInTitleRow: false,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey: const Key('volunteer_profile_notification_button'),
                unreadCount: widget.unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: widget.onNotificationsPressed ?? () {},
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: Container(
                  color: VolunteerRegPalette.sheetBg,
                  child: !_isAuthorized
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              l10n.donorPickupUnauthorizedBody,
                              textAlign: TextAlign.center,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 14,
                                  color: VolunteerRegPalette.mutedSlate,
                                ),
                              ),
                            ),
                          ),
                        )
                      : SingleChildScrollView(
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.profileTitle,
                                          key: const Key(
                                            'volunteer_profile_title',
                                          ),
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
                                          l10n.volunteerSinceLabel(
                                            _formatMonthYear(sinceDate),
                                          ),
                                          key: const Key(
                                            'volunteer_profile_since_label',
                                          ),
                                          style: l10n.applyStyle(
                                            const TextStyle(
                                              fontSize: 13.5,
                                              color: VolunteerRegPalette
                                                  .mutedSlate,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  VolunteerDeliveryConnectivityPill(
                                    isOnline: widget.hasInternetConnection,
                                    l10n: l10n,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              _buildIdentitySummaryCard(l10n),
                              const SizedBox(height: 16),
                              _buildMenuCard(l10n),
                            ],
                          ),
                        ),
                ),
              ),
            ),
            VolunteerBottomNavBar(
              l10n: l10n,
              activeTab: VolunteerNavTab.profile,
              onTabSelected: (tab) {
                if (tab == VolunteerNavTab.profile) return;
                widget.onTabSelected?.call(tab);
              },
              onSosTriggered: _handleSos,
              onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIdentitySummaryCard(VolunteerRegistrationL10n l10n) {
    final rec = widget.applicationRecord;
    final volunteerId = rec.volunteerId ?? 'VOL-0000';
    final hoursText =
        widget.stats.volunteeredHoursLabel ?? l10n.statsUnavailableLabel;

    return Container(
      key: const Key('volunteer_profile_identity_card'),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF00566F),
            Color(0xFF007E8A),
            Color(0xFF009FA0),
          ],
          stops: [0.0, 0.5, 1.0],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2800566F),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                backgroundImage: widget.volunteerPhotoBytes != null
                    ? MemoryImage(widget.volunteerPhotoBytes!)
                    : null,
                child: widget.volunteerPhotoBytes == null
                    ? Text(
                        _initials(rec.applicantName),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rec.applicantName,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$volunteerId · ${rec.dsDivision}, ${rec.district}',
                      style: l10n.applyStyle(
                        TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Color(0xFF065F46),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              l10n.verifiedVolunteerBadge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF065F46),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  value: '${widget.stats.completedCount}',
                  label: l10n.statsCompletedLabel,
                  l10n: l10n,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  value: '${widget.stats.activeCount}',
                  label: l10n.statsActiveLabel,
                  l10n: l10n,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  value: hoursText,
                  label: l10n.statsVolunteeredLabel,
                  l10n: l10n,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(VolunteerRegistrationL10n l10n) {
    final volunteerId = widget.applicationRecord.volunteerId ?? 'VOL-0000';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
          _MenuRow(
            key: const Key('volunteer_profile_menu_personal_info'),
            icon: Icons.person_outline_rounded,
            title: l10n.profilePersonalInfoTitle,
            subtitle: l10n.profilePersonalInfoSubtitle,
            l10n: l10n,
            onTap: _showPersonalInfoSheet,
          ),
          const Divider(height: 1, color: Color(0xFFEFF3F6)),
          _MenuRow(
            key: const Key('volunteer_profile_menu_emergency_contacts'),
            icon: Icons.phone_outlined,
            title: l10n.profileEmergencyContactsTitle,
            subtitle: l10n.profileContactsCount(widget.emergencyContactsCount),
            l10n: l10n,
            onTap: widget.onOpenEmergencyContacts ??
                () => _showSnackBar(l10n.profileEmergencyContactsTitle),
          ),
          const Divider(height: 1, color: Color(0xFFEFF3F6)),
          _MenuRow(
            key: const Key('volunteer_profile_menu_skills'),
            icon: Icons.check_rounded,
            title: l10n.profileSkillsTitle,
            subtitle: _skillsSummary(),
            l10n: l10n,
            onTap: widget.onOpenSkillsAvailability ??
                () => _showSnackBar(_skillsSummary()),
          ),
          const Divider(height: 1, color: Color(0xFFEFF3F6)),
          _MenuRow(
            key: const Key('volunteer_profile_menu_digital_id'),
            icon: Icons.badge_outlined,
            title: l10n.profileDigitalIdTitle,
            subtitle: l10n.profileDigitalIdActive(volunteerId),
            l10n: l10n,
            onTap: widget.onOpenDigitalVolunteerId ??
                () => _showSnackBar(l10n.profileDigitalIdActive(volunteerId)),
          ),
          const Divider(height: 1, color: Color(0xFFEFF3F6)),
          _MenuRow(
            key: const Key('volunteer_profile_menu_language'),
            icon: Icons.translate_rounded,
            title: l10n.profileLanguageTitle,
            subtitle: _language.profileLanguageName,
            l10n: l10n,
            onTap: _showLanguageSheet,
          ),
          const Divider(height: 1, color: Color(0xFFEFF3F6)),
          _MenuRow(
            key: const Key('volunteer_profile_menu_switch_mode'),
            icon: Icons.swap_horiz_rounded,
            title: l10n.switchToUserModeTitle,
            subtitle: null,
            l10n: l10n,
            onTap: _handleSwitchToUserMode,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final VolunteerRegistrationL10n l10n;

  const _StatTile({
    required this.value,
    required this.label,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 11.5,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VolunteerRegistrationL10n l10n;
  final VoidCallback onTap;

  const _MenuRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.l10n,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFE5F6F4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: VolunteerRegPalette.accentTeal,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: VolunteerRegPalette.navy,
                      ),
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          color: VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: VolunteerRegPalette.mutedSlate,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.mutedSlate,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
