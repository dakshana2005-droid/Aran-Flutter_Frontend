import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../widgets/aran_logo.dart';

/// Draft Terms & Privacy Policy screen accessible from ARAN Registration.
///
/// All policy sections are marked "Draft — Pending Approval" and omit
/// unconfirmed support emails, retention periods, encryption claims, or
/// third-party partnerships.
class TermsPrivacyScreen extends StatefulWidget {
  final int initialTabIndex;
  final VoidCallback? onBackPressed;

  const TermsPrivacyScreen({
    super.key,
    this.initialTabIndex = 0,
    this.onBackPressed,
  });

  @override
  State<TermsPrivacyScreen> createState() => _TermsPrivacyScreenState();
}

class _TermsPrivacyScreenState extends State<TermsPrivacyScreen> {
  late int _selectedTabIndex;

  static const List<({String title, String body})> _termsSections = [
    (
      title: '1. Introduction to ARAN',
      body:
          'ARAN connects users to NearFix everyday home services and RescueLink LK disaster preparedness, relief, and emergency reporting.',
    ),
    (
      title: '2. User Responsibilities',
      body:
          'Users must provide accurate information, act respectfully, and use platform tools responsibly.',
    ),
    (
      title: '3. Account Registration and Security',
      body:
          'You are responsible for safeguarding your login credentials and notifying ARAN if you suspect unauthorized account activity.',
    ),
    (
      title: '4. Service Provider Verification and Admin Approval',
      body:
          'Service Provider accounts require identity (NIC) and credential review and admin approval before accessing protected provider features.',
    ),
    (
      title: '5. NearFix Bookings and Quotations',
      body:
          'NearFix bookings, schedules, and job quotations are agreed between customers and verified service providers within the NearFix workflow.',
    ),
    (
      title: '6. Payments and Commission',
      body:
          'NearFix platform commission applies only to eligible labour charges of completed, paid jobs: 10% on the first LKR 10,000, 15% on the next LKR 40,000, and 20% on the portion above LKR 50,000. Separately itemized materials and parts are excluded from commission.',
    ),
    (
      title: '7. RescueLink LK Emergency Reporting',
      body:
          'SOS emergency reporting is always free. Server acknowledgment of an emergency request confirms receipt only; it does not mean rescue dispatch, and rescue is not guaranteed.',
    ),
    (
      title: '8. Donations and Humanitarian Assistance',
      body:
          'Donated relief and humanitarian coordination through RescueLink LK are always free and carry no platform commission.',
    ),
    (
      title: '9. Prohibited Activities',
      body:
          'False emergency reports, harassment, impersonation, unauthorized data scraping, and bypassing verification or payment safeguards are prohibited.',
    ),
    (
      title: '10. Support and Policy Updates',
      body:
          'This document is a draft pending official legal approval. Official support channels and effective dates will be published upon approval.',
    ),
  ];

  static const List<({String title, String body})> _privacySections = [
    (
      title: '1. Information Collected',
      body:
          'ARAN collects only the details you provide during registration, service bookings, donations, or emergency requests.',
    ),
    (
      title: '2. Purpose of Data Collection',
      body:
          'Collected data is used to operate authentication, NearFix service coordination, provider verification, and RescueLink LK emergency or relief workflows.',
    ),
    (
      title: '3. Personal and Contact Information',
      body:
          'Names, email addresses, and phone numbers are used for account verification, booking communication, and emergency contact where submitted.',
    ),
    (
      title: '4. GPS and Location Information',
      body:
          'Location data is requested only with user permission for service discovery or emergency assistance and may also be entered manually.',
    ),
    (
      title: '5. Provider NIC and Verification Documents',
      body:
          'Service Provider NIC photos and qualification details are collected solely for identity verification and admin approval.',
    ),
    (
      title: '6. Camera and Photo Permissions',
      body:
          'Camera and photo access is requested only when you choose to attach NIC documents, service photos, or emergency request photos.',
    ),
    (
      title: '7. Data Sharing and Authorized Access',
      body:
          'NearFix commercial service data and RescueLink LK emergency/humanitarian data and access permissions are kept separate. Sensitive details are shared only with authorized personnel for the selected workflow.',
    ),
    (
      title: '8. Data Security',
      body:
          'Access controls and role-based safeguards are applied to protect sensitive account, location, and verification records.',
    ),
    (
      title: '9. Data Retention and Deletion',
      body:
          'Official data retention schedules and account deletion procedures are pending final approval and backend integration.',
    ),
    (
      title: '10. User Privacy Rights',
      body:
          'Users may review and update their profile details and manage optional permissions such as location and camera access in device settings.',
    ),
    (
      title: '11. Privacy Policy Updates',
      body:
          'This Privacy Policy is a draft pending official approval and will be updated with finalized operational details before production release.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialTabIndex.clamp(0, 1);
  }

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && context.canPop()) {
      context.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections =
        _selectedTabIndex == 0 ? _termsSections : _privacySections;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: Image.asset(
                    AppAssets.loginBackground,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    excludeFromSemantics: true,
                  ),
                ),
                SafeArea(
                  child: SingleChildScrollView(
                    key: const Key('terms_privacy_scroll'),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Circular Back button
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.border.withValues(alpha: 0.8),
                                width: 1.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0C173B60),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: IconButton(
                              key: const Key('terms_privacy_back_button'),
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: AppColors.darkNavy,
                              ),
                              tooltip: 'Back',
                              padding: EdgeInsets.zero,
                              onPressed: _handleBack,
                            ),
                          ),
                        ),

                        const SizedBox(height: 2),

                        const AranLogo(
                          height: 64.0,
                          fit: BoxFit.contain,
                          semanticLabel: 'ARAN Logo',
                        ),
                        const SizedBox(height: 3),
                        Image.asset(
                          AppAssets.aranTamilWordmark,
                          width: 120.0,
                          fit: BoxFit.contain,
                          semanticLabel: 'அரண்',
                        ),

                        const SizedBox(height: AppSpacing.md),

                        // Shield icon
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF2FA),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFD0E2F4),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.shield_outlined,
                            color: AppColors.actionBlue,
                            size: 30,
                          ),
                        ),

                        const SizedBox(height: AppSpacing.sm),

                        const Text(
                          'Terms & Privacy Policy',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.darkNavy,
                            fontSize: 24.0,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Your trust, safety and privacy matter to us.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 14.0,
                          ),
                        ),

                        const SizedBox(height: AppSpacing.sm),

                        // Draft notice pill
                        Container(
                          key: const Key('terms_privacy_draft_banner'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF8EB),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFE7C78C),
                            ),
                          ),
                          child: const Text(
                            'Draft — Pending Approval',
                            style: TextStyle(
                              color: Color(0xFF7A5100),
                              fontSize: 12.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        const SizedBox(height: AppSpacing.md),

                        // Rounded white content card with two tabs + sections
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16.0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20.0),
                            border: Border.all(
                              color: AppColors.border.withValues(alpha: 0.9),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0D173B60),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTabSwitcher(),
                              const SizedBox(height: 16),
                              for (var i = 0; i < sections.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 20,
                                    color: Color(0xFFEEF2F6),
                                  ),
                                Text(
                                  sections[i].title,
                                  style: const TextStyle(
                                    color: AppColors.darkNavy,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  sections[i].body,
                                  style: const TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 13.0,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        // Full-width "Back to Registration" button
                        Semantics(
                          button: true,
                          label: 'Back to Registration',
                          child: Container(
                            width: double.infinity,
                            height: 52.0,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14.0),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF397DBD),
                                  Color(0xFF28669E),
                                ],
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x3028669E),
                                  blurRadius: 12,
                                  offset: Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: const Key(
                                  'terms_privacy_back_to_registration_button',
                                ),
                                onTap: _handleBack,
                                borderRadius: BorderRadius.circular(14.0),
                                child: const Center(
                                  child: Text(
                                    'Back to Registration',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16.0,
                                      fontWeight: FontWeight.w700,
                                    ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildTabButton(
            key: const Key('terms_privacy_tab_terms'),
            label: 'Terms of Service',
            isSelected: _selectedTabIndex == 0,
            onTap: () => setState(() => _selectedTabIndex = 0),
          ),
          const SizedBox(width: 4),
          _buildTabButton(
            key: const Key('terms_privacy_tab_privacy'),
            label: 'Privacy Policy',
            isSelected: _selectedTabIndex == 1,
            onTap: () => setState(() => _selectedTabIndex = 1),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required Key key,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: Material(
          color: isSelected ? AppColors.actionBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            key: key,
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.darkNavy,
                  fontSize: 13.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
