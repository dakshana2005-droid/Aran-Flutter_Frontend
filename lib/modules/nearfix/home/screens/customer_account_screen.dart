import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../models/customer_demo_profile.dart';
import '../widgets/web_photo_picker.dart';
import 'language_settings_screen.dart';

class CustomerAccountScreen extends StatefulWidget {
  const CustomerAccountScreen({
    super.key,
    required this.initialProfile,
    required this.initialAddress,
    required this.isDebugPreview,
    required this.onProfileChanged,
    required this.onSelectAddress,
    required this.onLogoutRequested,
  });

  final CustomerDemoProfile initialProfile;
  final String initialAddress;
  final bool isDebugPreview;
  final ValueChanged<CustomerDemoProfile> onProfileChanged;
  final Future<String?> Function(String initialAddress) onSelectAddress;
  final VoidCallback onLogoutRequested;

  @override
  State<CustomerAccountScreen> createState() => _CustomerAccountScreenState();
}

class _CustomerAccountScreenState extends State<CustomerAccountScreen> {
  late CustomerDemoProfile _profile;
  late String _address;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _address = widget.initialAddress;
  }

  void _updateProfile(CustomerDemoProfile profile) {
    setState(() => _profile = profile);
    widget.onProfileChanged(profile);
  }

  Future<void> _editProfile() async {
    final updated = await showModalBottomSheet<CustomerDemoProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditCustomerProfileSheet(profile: _profile),
    );
    if (updated != null && mounted) _updateProfile(updated);
  }

  Future<void> _chooseProfilePhoto() async {
    if (!kIsWeb) {
      _showNotice(
        'Photo selection is unavailable on this device in the current preview.',
      );
      return;
    }
    try {
      final bytes = await WebPhotoPicker.pickImage();
      if (bytes == null || bytes.isEmpty || !mounted) return;
      _updateProfile(_profile.copyWith(photoBytes: bytes));
      _showNotice('Profile photo updated locally for this preview.');
    } catch (_) {
      _showNotice('Unable to open a local image in this browser.');
    }
  }

  Future<void> _openSavedAddresses() async {
    final selectedAddress = await widget.onSelectAddress(_address);
    if (!mounted || selectedAddress == null) return;
    setState(() => _address = selectedAddress);
  }

  Future<void> _openLanguageSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const LanguageSettingsScreen()),
    );
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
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
                    Text(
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
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: const Text('My Account'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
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
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('customer_account_back'),
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        color: AppTheme.darkNavy,
                      ),
                      const Expanded(
                        child: Text(
                          'My Account',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('customer_account_help'),
                        tooltip: 'Help & Support',
                        onPressed: () => _showNotice(
                          'Help & Support is not available in this preview.',
                        ),
                        icon: const Icon(Icons.help_outline_rounded),
                        color: AppTheme.darkNavy,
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
                          child: Text(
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
                              '${_profile.name} · ${_profile.phoneNumber}\n${_profile.email}',
                          onTap: _editProfile,
                        ),
                        const SizedBox(height: 8),
                        _settingRow(
                          key: const ValueKey(
                            'customer_account_change_password',
                          ),
                          icon: Icons.lock_outline_rounded,
                          title: 'Change Password',
                          subtitle: 'Password updates require connected authentication.',
                          onTap: () => _showNotice(
                            'Password changes are unavailable until authentication is connected.',
                          ),
                        ),
                        const SizedBox(height: 8),
                        _settingRow(
                          key: const ValueKey('customer_account_language'),
                          icon: Icons.translate_rounded,
                          title: 'Language',
                          subtitle: 'English, Tamil and Sinhala',
                          onTap: _openLanguageSettings,
                        ),
                        const SizedBox(height: 8),
                        _settingRow(
                          key: const ValueKey(
                            'customer_account_saved_addresses',
                          ),
                          icon: Icons.location_on_outlined,
                          title: 'Saved Addresses',
                          subtitle: _address,
                          onTap: _openSavedAddresses,
                        ),
                        const SizedBox(height: 8),
                        _settingRow(
                          key: const ValueKey('customer_account_notifications'),
                          icon: Icons.notifications_none_rounded,
                          title: 'Notifications',
                          subtitle: 'Customer notification preferences are not available yet.',
                          onTap: () => _showNotice(
                            'Customer notification preferences are not available in this preview.',
                          ),
                        ),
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
                          child: const Text(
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
                    tooltip: 'Choose profile picture',
                    onPressed: _chooseProfilePhoto,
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
                const SizedBox(height: 3),
                Text(
                  '${_profile.phoneNumber} (demo number)',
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
                    label: const Text('Edit Profile'),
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
                  Text(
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

class _EditCustomerProfileSheet extends StatefulWidget {
  const _EditCustomerProfileSheet({required this.profile});

  final CustomerDemoProfile profile;

  @override
  State<_EditCustomerProfileSheet> createState() =>
      _EditCustomerProfileSheetState();
}

class _EditCustomerProfileSheetState extends State<_EditCustomerProfileSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _emailController = TextEditingController(text: widget.profile.email);
    _phoneController = TextEditingController(text: widget.profile.phoneNumber);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    if (name.isEmpty || !email.contains('@') || phone.isEmpty) {
      setState(() => _error = 'Enter a name, valid email and phone number.');
      return;
    }
    Navigator.of(context).pop(
      widget.profile.copyWith(name: name, email: email, phoneNumber: phone),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        decoration: const BoxDecoration(
          color: Color(0xFFFAF8F5),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Edit Profile',
                      style: TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              _editField(
                controller: _nameController,
                label: 'Name',
                key: const ValueKey('customer_edit_name'),
              ),
              const SizedBox(height: 10),
              _editField(
                controller: _emailController,
                label: 'Email',
                key: const ValueKey('customer_edit_email'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 10),
              _editField(
                controller: _phoneController,
                label: 'Phone Number',
                key: const ValueKey('customer_edit_phone'),
                keyboardType: TextInputType.phone,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Color(0xFFB42318),
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  key: const ValueKey('customer_edit_save'),
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _editField({
    required Key key,
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
  }) {
    return TextField(
      key: key,
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
