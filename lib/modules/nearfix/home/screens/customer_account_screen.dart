import '../../provider_application/provider_application_screen.dart';
import '../../provider_application/provider_application_repository.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../notifications/screens/customer_notifications_screen.dart';
import '../models/customer_demo_profile.dart';
import 'customer_change_password_screen.dart';
import 'customer_personal_information_screen.dart';
import 'customer_language_settings_screen.dart';
import 'customer_saved_addresses_screen.dart';

class CustomerAccountScreen extends StatefulWidget {
  const CustomerAccountScreen({
    super.key,
    required this.initialProfile,
    required this.isDebugPreview,
    required this.onProfileChanged,
    required this.onLogoutRequested,
  });

  final CustomerDemoProfile initialProfile;
  final bool isDebugPreview;
  final ValueChanged<CustomerDemoProfile> onProfileChanged;
  final VoidCallback onLogoutRequested;

  @override
  State<CustomerAccountScreen> createState() => _CustomerAccountScreenState();
}

class _CustomerAccountScreenState extends State<CustomerAccountScreen> {
  late CustomerDemoProfile _profile;

  /// A real user is signed in, so the phone is their registered number.
  late final bool _signedIn = () {
    if (BookingRepository.isDemoMode) return false;
    try {
      return ProviderScope.containerOf(context, listen: false)
          .read(authSessionServiceProvider)
          .state
          .isAuthenticated;
    } catch (_) {
      return false;
    }
  }();

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    ProviderApplicationRepository.instance.load().ignore();
  }

  void _updateProfile(CustomerDemoProfile profile) {
    setState(() => _profile = profile);
    widget.onProfileChanged(profile);
  }

  Future<void> _editProfile() async {
    final updated = await Navigator.of(context).push<CustomerDemoProfile>(
      MaterialPageRoute<CustomerDemoProfile>(
        builder: (_) => CustomerPersonalInformationScreen(profile: _profile),
      ),
    );
    if (updated == null || !mounted) return;
    _updateProfile(updated);
    _showNotice('Changes saved locally for this preview.');
  }

  /// Shows the personal details read-only; editing is only via "Edit Profile".
  Future<void> _viewPersonalInformation() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CustomerPersonalInformationScreen(
          profile: _profile,
          viewOnly: true,
        ),
      ),
    );
  }

  Future<void> _openSavedAddresses() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const CustomerSavedAddressesScreen(),
      ),
    );
  }

  Future<void> _openLanguageSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const CustomerLanguageSettingsScreen()),
    );
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: NearFixCustomerText(message),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Widget _settingRow({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      elevation: 1.2,
      shadowColor: const Color(0x140F172A),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1E7),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: AppTheme.darkNavy, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NearFixCustomerText(
                      title,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.primaryOrange,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode || !widget.isDebugPreview) {
      return Scaffold(
        backgroundColor: AppTheme.scaffoldBg,
        appBar: AppBar(
          leading: IconButton(
            tooltip: context.customerLabel('Back'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: const NearFixCustomerText('My Account'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: NearFixCustomerText(
              'Customer account details are unavailable outside the local debug preview.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      key: const ValueKey('customer_my_account_screen'),
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const NearFixCustomerText(
                        'My Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.darkNavy,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          key: const ValueKey('customer_account_back'),
                          tooltip: context.customerLabel('Back'),
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildProfileCard(),
                        const SizedBox(height: 24),
                        const Padding(
                          padding: EdgeInsets.only(left: 4, bottom: 10),
                          child: NearFixCustomerText(
                            'ACCOUNT SETTINGS',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        _settingRow(
                          key: const ValueKey('customer_account_personal_info'),
                          icon: Icons.person_outline_rounded,
                          title: 'Personal Information',
                          subtitle:
                              _profile.phoneNumber.isEmpty
                                  ? '${_profile.name}\n${_profile.email}'
                                  : '${_profile.name} · ${_profile.phoneNumber}\n${_profile.email}',
                          onTap: _viewPersonalInformation,
                        ),
                        const SizedBox(height: 8),
                        _settingRow(
                          key: const ValueKey(
                            'customer_account_change_password',
                          ),
                          icon: Icons.lock_outline_rounded,
                          title: 'Change Password',
                          subtitle: context.customerLabel('Password updates require connected authentication.'),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const CustomerChangePasswordScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _settingRow(
                          key: const ValueKey('customer_account_language'),
                          icon: Icons.translate_rounded,
                          title: 'Language',
                          subtitle: NearFixLocalizations.customerOf(context).customerLanguageName,
                          onTap: _openLanguageSettings,
                        ),
                        const SizedBox(height: 8),
                        _settingRow(
                          key: const ValueKey(
                            'customer_account_saved_addresses',
                          ),
                          icon: Icons.location_on_outlined,
                          title: 'Saved Addresses',
                          subtitle: context.customerLabel(
                            'Manage your locally saved addresses.',
                          ),
                          onTap: _openSavedAddresses,
                        ),
                        const SizedBox(height: 8),
                        _settingRow(
                          key: const ValueKey('customer_account_notifications'),
                          icon: Icons.notifications_none_rounded,
                          title: 'Notifications',
                          subtitle: context.customerLabel('Updates'),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const CustomerNotificationsScreen(),
                            ),
                          ),
                        ),
                        ProviderApplicationAccountCard(profile: _profile),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const NearFixCustomerText(
                            'Local demo profile · changes stay in this preview',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF8A5A10),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        _logoutButton(),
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

  Widget _buildProfileCard() {
    return Container(
      key: const ValueKey('customer_account_profile_card'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                key: const ValueKey('customer_account_avatar_border'),
                width: 86,
                height: 86,
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFFE5800), Color(0xFFFFB52E)],
                  ),
                ),
                child: ClipOval(child: _buildProfileImage()),
              ),
              Positioned(
                right: -2,
                bottom: 0,
                child: Material(
                  color: AppTheme.primaryOrange,
                  shape: const CircleBorder(),
                  child: IconButton(
                    key: const ValueKey('customer_account_change_photo'),
                    tooltip: context.customerLabel('Choose profile picture'),
                    onPressed: _editProfile,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _profile.name,
                  key: const ValueKey('customer_account_name'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                ListenableBuilder(
                  listenable: ProviderApplicationRepository.instance,
                  builder: (context, _) =>
                      ProviderApplicationRepository.instance.current?.status ==
                              ProviderApplicationStatus.approved
                          ? const NearFixCustomerText('Approved Provider')
                          : const SizedBox.shrink(),
                ),
                Text(
                  _profile.email,
                  key: const ValueKey('customer_account_email'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                if (_profile.phoneNumber.isNotEmpty) const SizedBox(height: 3),
                if (_profile.phoneNumber.isNotEmpty)
                Text(
                  _signedIn
                      ? _profile.phoneNumber
                      : '${_profile.phoneNumber} (demo number)',
                  key: const ValueKey('customer_account_phone'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 7),
                SizedBox(
                  height: 32,
                  child: OutlinedButton.icon(
                    key: const ValueKey('customer_account_edit_profile'),
                    onPressed: _editProfile,
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    label: const NearFixCustomerText('Edit Profile'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryOrange,
                      side: const BorderSide(color: Color(0xFFFFC58A)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      visualDensity: VisualDensity.compact,
                      textStyle: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileImage() {
    if (_profile.photoRemoved) return _buildAvatarFallback();
    final bytes = _profile.photoBytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        key: const ValueKey('customer_account_profile_image'),
        width: 98,
        height: 98,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildAvatarFallback(),
      );
    }
    return Image.asset(
      CustomerDemoProfile.photoAssetPath,
      key: const ValueKey('customer_account_profile_image'),
      width: 98,
      height: 98,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => _buildAvatarFallback(),
    );
  }

  Widget _buildAvatarFallback() {
    return Container(
      key: const ValueKey('customer_account_profile_fallback'),
      color: const Color(0xFFFFF1E7),
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_rounded,
        color: AppTheme.primaryOrange,
        size: 42,
      ),
    );
  }

  Widget _logoutButton() {
    return SizedBox(
      key: const ValueKey('customer_account_logout'),
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFE5800), Color(0xFFFFA52A)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26FE5800),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onLogoutRequested,
            borderRadius: BorderRadius.circular(14),
            child: const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.logout_rounded, color: Colors.white, size: 19),
                  SizedBox(width: 8),
                  NearFixCustomerText(
                    'Log Out',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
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
