import 'package:flutter/material.dart';

import '../models/rescue_user_profile_model.dart';
import '../repositories/rescue_profile_repository.dart';
import 'edit_rescue_profile_screen.dart';
import 'rescuelink_home_screen.dart' show RescueLinkColors, RescueLinkAssets;

/// Full implementation of My Profile screen matching the reference design.
/// Binds to [RescueProfileRepository] and adheres to all color and styling tokens.
class MyProfileScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const MyProfileScreen({
    super.key,
    this.onBack,
  });

  static const Color redLogout = Color(0xFFDC2626);

  void _showLanguageSelector(BuildContext context) {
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
                const Text(
                  'Select Preferred Language',
                  style: TextStyle(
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
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w500,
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
                          .instance.currentProfile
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

  void _handleLogout(BuildContext context) {
    // Authenticated session is currently unmanaged/not connected.
    // Do not simulate successful logout. Inform user cleanly.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Authentication session is not connected yet.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: 12),
              _buildTitle(),
              const SizedBox(height: 20),
              _buildAvatarSection(),
              const SizedBox(height: 20),
              _buildPersonalDetailsCard(context, profile),
              const SizedBox(height: 20),
              _buildEditProfileButton(context),
              const SizedBox(height: 12),
              _buildLogoutButton(context),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================================
  // HEADER
  // ==========================================================================

  Widget _buildHeader(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          // Back button on the left
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                if (onBack != null) {
                  onBack!();
                } else if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E9F0)),
                  boxShadow: [
                    BoxShadow(
                      color: RescueLinkColors.navy.withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: RescueLinkColors.darkTeal,
                  size: 22,
                ),
              ),
            ),
          ),

          // Centered RescueLink LK branding
          Expanded(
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
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                          TextSpan(
                            text: 'LK',
                            style: TextStyle(
                              fontSize: 20,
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

          // Right spacer to balance back button
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  // ==========================================================================
  // TITLE AND SUBTITLE
  // ==========================================================================

  Widget _buildTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: const [
        Text(
          'My Profile',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: RescueLinkColors.navy,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Manage your details and preferences.',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF334A64),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // PROFILE AVATAR SECTION
  // ==========================================================================

  Widget _buildAvatarSection() {
    return Column(
      children: [
        Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            color: const Color(0xFFD5F3EE),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFBCEBE3), width: 1.5),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 86,
            height: 86,
            decoration: const BoxDecoration(
              color: RescueLinkColors.darkTeal,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 48,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Your Profile',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: RescueLinkColors.navy,
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // PERSONAL DETAILS CARD
  // ==========================================================================

  Widget _buildPersonalDetailsCard(
    BuildContext context,
    RescueUserProfileModel profile,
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
            children: const [
              Icon(
                Icons.layers_outlined,
                size: 22,
                color: RescueLinkColors.darkTeal,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Personal Details',
                  style: TextStyle(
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
            label: 'Name',
            value: profile.displayName,
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 2: Contact Number
          _buildDetailRow(
            icon: Icons.phone_outlined,
            label: 'Contact Number',
            value: profile.displayContactNumber,
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Row 3: Preferred Language (clickable)
          InkWell(
            onTap: () => _showLanguageSelector(context),
            child: _buildDetailRow(
              icon: Icons.translate_rounded,
              label: 'Preferred Language',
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
          Container(
            width: 1.2,
            height: 22,
            color: const Color(0xFFE2E9F0),
          ),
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
          if (trailing != null) ...[
            const SizedBox(width: 4),
            trailing,
          ],
        ],
      ),
    );
  }

  // ==========================================================================
  // EDIT PROFILE BUTTON
  // ==========================================================================

  Widget _buildEditProfileButton(BuildContext context) {
    return SizedBox(
      height: 52,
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
        label: const Text(
          'Edit Profile',
          style: TextStyle(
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

  // ==========================================================================
  // RED LOG OUT BUTTON
  // ==========================================================================

  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _handleLogout(context),
        icon: const Icon(Icons.logout_rounded, size: 20, color: redLogout),
        label: const Text(
          'Log Out',
          style: TextStyle(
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
