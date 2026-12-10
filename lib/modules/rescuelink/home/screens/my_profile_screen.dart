import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../l10n/rescuelink_localizations.dart';
import '../models/rescue_user_profile_model.dart';
import '../repositories/rescue_profile_repository.dart';
import 'edit_rescue_profile_screen.dart';
import 'emergency_contacts_screen.dart';
import '../../volunteers/live/live_volunteer_dashboard.dart';
import 'rescuelink_home_screen.dart' show RescueLinkColors, RescueLinkAssets;

/// Full implementation of My Profile screen matching the simplified reference design.
/// Binds to [RescueProfileRepository] and adheres to all color and styling tokens.
class MyProfileScreen extends ConsumerWidget {
  final VoidCallback? onBack;

  const MyProfileScreen({super.key, this.onBack});

  static const Color redLogout = Color(0xFFDC2626);
  static const Color mintBackground = Color(0xFFD0F0F0);

  void _showLanguageSelector(
    BuildContext context,
    RescueLinkLocalizations l10n,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final current =
            RescueProfileRepository.instance.currentProfile.preferredLanguage;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.selectPreferredLanguage,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: RescueLinkColors.navy,
                  ),
                ),
                const SizedBox(height: 12),
                ...RescueUserProfileModel.supportedLanguages.map((lang) {
                  final isSelected = current == lang;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      lang,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isSelected
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: isSelected
                            ? RescueLinkColors.darkTeal
                            : RescueLinkColors.navy,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: RescueLinkColors.darkTeal,
                          )
                        : null,
                    onTap: () {
                      final updated = RescueProfileRepository
                          .instance
                          .currentProfile
                          .copyWith(preferredLanguage: lang);
                      RescueProfileRepository.instance.updateProfile(updated);
                      Navigator.of(context).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleLogout(
    BuildContext context,
    WidgetRef ref,
    RescueLinkLocalizations l10n,
  ) async {
    final session = ref.read(authSessionServiceProvider);
    if (session.state.isAuthenticated) {
      await session.logout();
    } else {
      ref.read(guestSessionCoordinatorProvider).clear();
    }
    if (!context.mounted) return;
    context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n = RescueLinkLocalizations.fromLanguage(
          profile.preferredLanguage,
        );

        return Scaffold(
          backgroundColor: RescueLinkColors.background,
          body: SafeArea(
            top: true,
            bottom: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 10),
                  _buildTitle(l10n),
                  const SizedBox(height: 16),
                  _buildAvatar(),
                  const SizedBox(height: 10),
                  _buildYourProfileLabel(l10n),
                  const SizedBox(height: 16),
                  _buildPersonalDetailsCard(context, profile, l10n),
                  const SizedBox(height: 18),
                  _buildEditProfileButton(context, l10n),
                  const SizedBox(height: 12),
                  if (ref
                      .read(authSessionServiceProvider)
                      .state
                      .isAuthenticated) ...[
                    _buildEmergencyContactsButton(context, l10n),
                    const SizedBox(height: 12),
                    // Only approved volunteers see the mode switch.
                    if (ref
                        .read(rolePermissionServiceProvider)
                        .canAccessRescueLinkVolunteer(
                          ref.read(authSessionServiceProvider).state,
                        )) ...[
                      _buildSwitchToVolunteerButton(context),
                      const SizedBox(height: 12),
                    ],
                  ],
                  _buildLogoutButton(context, ref, l10n),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================================================
  // HEADER (Centered logo & branding, no back button, no notification bell)
  // ==========================================================================

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              RescueLinkAssets.logo,
              width: 36,
              height: 36,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.health_and_safety_rounded,
                  size: 32,
                  color: RescueLinkColors.darkTeal,
                );
              },
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'RescueLink ',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          color: RescueLinkColors.navy,
                        ),
                      ),
                      TextSpan(
                        text: 'LK',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          color: RescueLinkColors.brightTeal,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================================
  // TITLE AND SUBTITLE
  // ==========================================================================

  Widget _buildTitle(RescueLinkLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          l10n.myProfileTitle,
          textAlign: TextAlign.center,
          style: l10n.applyLocalizedStyle(
            const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: RescueLinkColors.navy,
              letterSpacing: -0.4,
            ),
            englishLetterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.myProfileSubtitle,
          textAlign: TextAlign.center,
          style: l10n.applyLocalizedStyle(
            const TextStyle(
              fontSize: 13,
              color: Color(0xFF526579),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // SIMPLIFIED PROFILE AVATAR (Centered, no camera button, no banner)
  // ==========================================================================

  Widget _buildAvatar() {
    const avatarDiameter = 96.0;
    return Center(
      child: Container(
        width: avatarDiameter,
        height: avatarDiameter,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: RescueLinkColors.navy.withValues(alpha: 0.10),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Container(
          width: avatarDiameter - 8,
          height: avatarDiameter - 8,
          decoration: const BoxDecoration(
            color: RescueLinkColors.darkTeal,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person_rounded,
            color: Colors.white,
            size: 52,
          ),
        ),
      ),
    );
  }

  Widget _buildYourProfileLabel(RescueLinkLocalizations l10n) {
    return Text(
      l10n.yourProfile,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: RescueLinkColors.navy,
        letterSpacing: -0.2,
      ),
    );
  }

  // ==========================================================================
  // PERSONAL DETAILS CARD
  // ==========================================================================

  Widget _buildPersonalDetailsCard(
    BuildContext context,
    RescueUserProfileModel profile,
    RescueLinkLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E9F0)),
        boxShadow: [
          BoxShadow(
            color: RescueLinkColors.navy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header: Personal Details
          Row(
            children: [
              const Icon(
                Icons.layers_outlined,
                size: 22,
                color: RescueLinkColors.darkTeal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.personalDetails,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: RescueLinkColors.navy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 1: Name
          _buildDetailRow(
            icon: Icons.person_outline_rounded,
            label: l10n.nameLabel,
            value: profile.hasName ? profile.name.trim() : l10n.notAdded,
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 2: Contact Number
          _buildDetailRow(
            icon: Icons.phone_outlined,
            label: l10n.contactNumberLabel,
            value: profile.hasContactNumber
                ? profile.contactNumber.trim()
                : l10n.notAdded,
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 3: Preferred Language (clickable)
          InkWell(
            onTap: () => _showLanguageSelector(context, l10n),
            child: _buildDetailRow(
              icon: Icons.translate_rounded,
              label: l10n.preferredLanguageLabel,
              value: profile.preferredLanguage,
              trailing: const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: Color(0xFF66758D),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: RescueLinkColors.darkTeal),
          const SizedBox(width: 8),
          Flexible(
            flex: 3,
            fit: FlexFit.tight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF66758D),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(width: 1.2, height: 22, color: const Color(0xFFE2E9F0)),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 4), trailing],
        ],
      ),
    );
  }

  // ==========================================================================
  // EDIT PROFILE BUTTON
  // ==========================================================================

  Widget _buildEditProfileButton(
    BuildContext context,
    RescueLinkLocalizations l10n,
  ) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => const EditRescueProfileScreen(),
            ),
          );
        },
        icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.white),
        label: Text(
          l10n.editProfileButton,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: RescueLinkColors.darkTeal,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 2,
        ),
      ),
    );
  }

  Widget _buildEmergencyContactsButton(
    BuildContext context,
    RescueLinkLocalizations l10n,
  ) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const EmergencyContactsScreen(),
            ),
          );
        },
        icon: const Icon(
          Icons.contact_phone_outlined,
          size: 20,
          color: RescueLinkColors.darkTeal,
        ),
        label: Text(
          l10n.emergencyContacts,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: RescueLinkColors.navy,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: RescueLinkColors.darkTeal),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSwitchToVolunteerButton(BuildContext context) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          final navigator = Navigator.of(context);
          final base = ModalRoute.of(context);
          navigator.push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/volunteer-live'),
              builder: (_) => LiveVolunteerDashboard(
                onSwitchedToUserMode: () =>
                    navigator.popUntil((route) => route == base),
              ),
            ),
          );
        },
        icon: const Icon(
          Icons.volunteer_activism_outlined,
          size: 20,
          color: RescueLinkColors.darkTeal,
        ),
        label: const Text(
          'Switch to Volunteer',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: RescueLinkColors.navy,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: RescueLinkColors.darkTeal),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor: Colors.white,
        ),
      ),
    );
  }

  // ==========================================================================
  // RED LOG OUT BUTTON
  // ==========================================================================

  Widget _buildLogoutButton(
    BuildContext context,
    WidgetRef ref,
    RescueLinkLocalizations l10n,
  ) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _handleLogout(context, ref, l10n),
        icon: const Icon(Icons.logout_rounded, size: 20, color: redLogout),
        label: Text(
          l10n.logOutButton,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: redLogout,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: redLogout, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
