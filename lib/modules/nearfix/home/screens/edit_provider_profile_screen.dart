import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../bookings/repositories/booking_repository.dart';

import '../../../../l10n/nearfix_localizations.dart';
import '../widgets/nearfix_assets.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import '../widgets/web_photo_picker.dart';

/// In-memory store for provider profile preview state.
///
/// Keeps provider name, bio, and avatar state local to the NearFix preview session,
/// allowing edits to persist across screen transitions and editor reopenings.
class DemoProfileStore {
  static String name = 'Rahul Kumar';
  static String bio = '';
  static bool isVerified = true;
  static Uint8List? avatarBytes;

  /// Update the provider name, bio, and optional avatar.
  static void update({
    required String newName,
    required String newBio,
    Uint8List? newAvatarBytes,
    bool clearAvatar = false,
  }) {
    name = newName.trim();
    bio = newBio.trim();
    if (clearAvatar) {
      avatarBytes = null;
    } else if (newAvatarBytes != null) {
      avatarBytes = newAvatarBytes;
    }
  }

  /// Reset the profile state to initial preview defaults.
  static void reset() {
    name = 'Rahul Kumar';
    bio = '';
    isVerified = true;
    avatarBytes = null;
  }
}

/// Screen: Edit Profile (Provider Preview)
///
/// Matches the NearFix target design:
/// - Standalone page with no bottom navigation bar
/// - Warm off-white background (#FAF7F2) and navy text
/// - Layered orange-to-gold wave in the top-right corner
/// - Circular outlined Back button with arrow back icon returning to Provider Profile
/// - Centered "Edit Profile" title
/// - Rounded white card containing:
///   - Provider avatar with orange ring and camera badge
///   - Outlined "Change Photo" button
///   - "Full Name" field prefilled from current profile state (rejects blank/whitespace)
///   - Optional multiline "About Me" field prefilled from current profile state
///   - Full-width orange-to-gold gradient "Save Changes" button
/// - Scrollable form protecting against keyboard obstruction
class EditProviderProfileScreen extends StatefulWidget {
  const EditProviderProfileScreen({super.key});

  @override
  State<EditProviderProfileScreen> createState() =>
      _EditProviderProfileScreenState();
}

class _EditProviderProfileScreenState extends State<EditProviderProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  String? _nameError;
  Uint8List? _draftAvatarBytes;
  bool _isPhotoRemoved = false;
  String _email = '';
  String _phone = '';
  final TextEditingController _phoneController = TextEditingController();
  String? _phoneError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: DemoProfileStore.name);
    _bioController = TextEditingController(text: DemoProfileStore.bio);
    _draftAvatarBytes = DemoProfileStore.avatarBytes;
    _loadRegisteredContact();
    _loadProviderDetails();
  }

  // Provider registration details (live mode): services, experience, about.
  static const List<String> _experienceChoices = [
    'Less than 1 year',
    '1 - 2 years',
    '3 - 5 years',
    '5 - 10 years',
    'More than 10 years',
  ];
  int? _experienceYears;
  String? _initialExperienceChoice;
  String? _selectedExperience;
  bool _isSaving = false;

  static String _experienceForYears(int years) {
    if (years < 1) return 'Less than 1 year';
    if (years <= 2) return '1 - 2 years';
    if (years <= 4) return '3 - 5 years';
    if (years <= 10) return '5 - 10 years';
    return 'More than 10 years';
  }

  static int _yearsForExperience(String choice) {
    switch (choice) {
      case 'Less than 1 year':
        return 0;
      case '1 - 2 years':
        return 1;
      case '3 - 5 years':
        return 3;
      case '5 - 10 years':
        return 5;
      default:
        return 11;
    }
  }

  Future<void> _loadProviderDetails() async {
    if (BookingRepository.isDemoMode) return;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final discovery = container.read(nearFixDiscoveryApiRepositoryProvider);
      final coverage = await container
          .read(nearFixProviderApiRepositoryProvider)
          .getMyServiceCoverage();
      final providerId = coverage['providerId']?.toString() ?? '';
      final provider = providerId.isEmpty
          ? const <String, dynamic>{}
          : await discovery.getProviderById(providerId);
      if (!mounted) return;
      final years = (provider['experienceYears'] as num?)?.toInt();
      final description = provider['description']?.toString().trim() ?? '';
      setState(() {
        _experienceYears = years;
        _initialExperienceChoice =
            years == null ? null : _experienceForYears(years);
        _selectedExperience = _initialExperienceChoice;
        _bioController.text = description;
      });
    } catch (_) {
      // Fields stay as they are if the provider details cannot be loaded.
    }
  }

  Widget _buildSectionLabel(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: NearFixPalette.navy,
        ),
      );

  Widget _buildServicesEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel('Years of Experience'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              key: const Key('edit_profile_experience'),
              value: _selectedExperience,
              isExpanded: true,
              hint: const Text('Select experience'),
              items: _experienceChoices
                  .map(
                    (choice) => DropdownMenuItem<String>(
                      value: choice,
                      child: Text(
                        choice,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: NearFixPalette.navy,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _selectedExperience = value),
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  /// Email and mobile number given at registration
  /// (GET /api/profiles/me/contact).
  Future<void> _loadRegisteredContact() async {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final response = await container
          .read(apiClientProvider)
          .get<Map<String, dynamic>>(
            '/profiles/me/contact',
            requiresAuth: true,
            decoder: (json) => json is Map
                ? Map<String, dynamic>.from(json)
                : const <String, dynamic>{},
          );
      if (!mounted) return;
      setState(() {
        _email = '${response.data?['email'] ?? ''}';
        _phone = '${response.data?['mobileNumber'] ?? ''}';
        final digits = _phone.replaceAll(RegExp(r'[^0-9]'), '');
        _phoneController.text =
            digits.startsWith('94') ? digits.substring(2) : digits;
      });
    } catch (_) {
      // Fields stay empty if the contact details cannot be loaded.
    }
  }

  Widget _buildPhoneField() {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel('Phone Number'),
        const SizedBox(height: 8),
        TextField(
          key: const Key('edit_profile_phone'),
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(9),
          ],
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: NearFixPalette.navy,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 16, right: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.phone_outlined,
                      size: 18, color: NearFixPalette.slate),
                  SizedBox(width: 10),
                  Text(
                    '+94',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                    ),
                  ),
                ],
              ),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            hintText: '77 123 4567',
            hintStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: NearFixPalette.slate,
            ),
            errorText: _phoneError,
            border: border,
            enabledBorder: border,
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide:
                  BorderSide(color: NearFixPalette.vividOrange, width: 1.5),
            ),
            errorBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: Colors.redAccent, width: 1.5),
            ),
            focusedErrorBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: Colors.redAccent, width: 1.5),
            ),
          ),
          onChanged: (_) {
            if (_phoneError != null) setState(() => _phoneError = null);
          },
        ),
      ],
    );
  }

  Widget _buildReadOnlyField({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: NearFixPalette.navy,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: NearFixPalette.slate),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value.isEmpty ? '-' : value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: NearFixPalette.navy,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: NearFixPalette.navy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleChangePhoto() {
    _openChangePhotoSheet();
  }

  void _openChangePhotoSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (bottomSheetContext) {
        return _buildChangePhotoBottomSheet(bottomSheetContext);
      },
    );
  }

  Future<void> _handleTakePhoto(BuildContext bottomSheetContext) async {
    Navigator.of(bottomSheetContext).pop();
    // Device camera capture is unsupported without the image_picker plugin and camera permissions.
    _showNotice('Camera capture is not supported in this preview.');
  }

  Future<void> _handleChooseFromGallery(BuildContext bottomSheetContext) async {
    Navigator.of(bottomSheetContext).pop();
    if (kIsWeb) {
      try {
        final bytes = await WebPhotoPicker.pickImage();
        if (bytes != null && bytes.isNotEmpty) {
          setState(() {
            _draftAvatarBytes = bytes;
            _isPhotoRemoved = false;
          });
        }
      } catch (e) {
        _showNotice('Unable to open image file.');
      }
    } else {
      // Mobile gallery selection requires image_picker
      _showNotice('Photo change is not available in this preview.');
    }
  }

  void _handleRemoveCurrentPhoto(BuildContext bottomSheetContext) {
    Navigator.of(bottomSheetContext).pop();
    final bool hasCustomPhoto =
        _draftAvatarBytes != null ||
        (!_isPhotoRemoved && DemoProfileStore.avatarBytes != null);
    if (hasCustomPhoto) {
      setState(() {
        _draftAvatarBytes = null;
        _isPhotoRemoved = true;
      });
      _showNotice('Photo removed. Save Changes to apply.');
    } else {
      _showNotice('Profile is already using the default photo.');
    }
  }

  void _handleCancelPhotoSheet(BuildContext bottomSheetContext) {
    Navigator.of(bottomSheetContext).pop();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() {
        _nameError = 'Full name cannot be blank';
      });
      return;
    }

    if (!BookingRepository.isDemoMode) {
      final phoneDigits = _phoneController.text.trim();
      if (phoneDigits.length != 9) {
        setState(() => _phoneError = 'Enter the 9 digits after +94.');
        return;
      }
      setState(() => _isSaving = true);
      try {
        final container = ProviderScope.containerOf(context, listen: false);
        final api = container.read(apiClientProvider);
        await api.put<Map<String, dynamic>>(
          '/profiles/me',
          requiresAuth: true,
          data: {
            'displayName': trimmedName,
            'mobileNumber': '+94$phoneDigits',
          },
          decoder: (json) => json is Map
              ? Map<String, dynamic>.from(json)
              : const <String, dynamic>{},
        );
        final choice = _selectedExperience;
        final years = choice == null
            ? _experienceYears
            : (choice == _initialExperienceChoice && _experienceYears != null
                ? _experienceYears!
                : _yearsForExperience(choice));
        await api.put<Map<String, dynamic>>(
          '/providers/me/profile',
          requiresAuth: true,
          data: {
            'experienceYears': ?years,
            'displayName': trimmedName,
          },
          decoder: (json) => json is Map
              ? Map<String, dynamic>.from(json)
              : const <String, dynamic>{},
        );
        // Keep the signed-in session's name in step with the saved profile.
        await container.read(authSessionServiceProvider).refreshProfile();
      } on AppException catch (e) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        _showNotice(e.message);
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        _showNotice('Unable to save changes. Please try again.');
        return;
      }
      if (!mounted) return;
      setState(() => _isSaving = false);
    }

    DemoProfileStore.update(
      newName: trimmedName,
      newBio: _bioController.text.trim(),
      newAvatarBytes: _draftAvatarBytes,
      clearAvatar: _isPhotoRemoved,
    );

    Navigator.of(context).pop(true);
  }

  Widget _buildChangePhotoBottomSheet(BuildContext bottomSheetContext) {
    final l10n = NearFixLocalizations.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          decoration: const BoxDecoration(
            color: NearFixPalette.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Small grey drag handle at top
                Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 18),

                // 2. Centered title: Change Profile Photo
                Text(
                  l10n.changeProfilePhoto,
                  style: const TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w900,
                    color: NearFixPalette.navy,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Four options in exact reference order:
                // 1. Take Photo — camera icon
                _buildPhotoActionRow(
                  icon: Icons.photo_camera_rounded,
                  label: l10n.takePhoto,
                  onTap: () => _handleTakePhoto(bottomSheetContext),
                ),

                // 2. Choose from Gallery — image icon
                _buildPhotoActionRow(
                  icon: Icons.image_rounded,
                  label: l10n.chooseFromGallery,
                  onTap: () => _handleChooseFromGallery(bottomSheetContext),
                ),

                // 3. Remove Current Photo — trash icon
                _buildPhotoActionRow(
                  icon: Icons.delete_outline_rounded,
                  label: l10n.removeCurrentPhoto,
                  onTap: () => _handleRemoveCurrentPhoto(bottomSheetContext),
                ),

                // 4. Cancel — close icon
                _buildPhotoActionRow(
                  icon: Icons.close_rounded,
                  label: l10n.cancel,
                  onTap: () => _handleCancelPhotoSheet(bottomSheetContext),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoActionRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: NearFixPalette.peachCream,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Icon(
                      icon,
                      color: NearFixPalette.vividOrange,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: NearFixPalette.navy,
                      letterSpacing: -0.2,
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

  Widget _buildFallbackAvatar() {
    return Container(
      width: 86,
      height: 86,
      decoration: BoxDecoration(
        color: NearFixPalette.peachCream,
        shape: BoxShape.circle,
        border: Border.all(color: NearFixPalette.vividOrange, width: 2),
      ),
      child: const Center(
        child: Icon(
          Icons.person_rounded,
          color: NearFixPalette.vividOrange,
          size: 46,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Layered orange-to-gold wave in the top-right corner
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 160,
                  height: 95,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _EditProfileCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // Top Bar: Circular Back Button & Centered Bold Title
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Semantics(
                              label: l10n.back,
                              button: true,
                              child: NearFixTapSpotlightTarget(
                                isCircle: true,
                                isNavigation: true,
                                onTap: () => Navigator.of(context).pop(),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: NearFixPalette.vividOrange
                                          .withValues(alpha: 0.6),
                                      width: 1.5,
                                    ),
                                    color: NearFixPalette.white,
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.arrow_back_rounded,
                                      color: NearFixPalette.navy,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  l10n.editProfile,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: NearFixPalette.navy,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 40), // Balance back button
                          ],
                        ),
                      ),

                      // Main Scrollable Form Content
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: NearFixPalette.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: NearFixPalette.cardShadow,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 24,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 1. Avatar with orange ring & camera badge
                                Center(
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        width: 90,
                                        height: 90,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: NearFixPalette.vividOrange,
                                            width: 2.0,
                                          ),
                                        ),
                                        child: ClipOval(
                                          child: _draftAvatarBytes != null
                                              ? Image.memory(
                                                  _draftAvatarBytes!,
                                                  width: 86,
                                                  height: 86,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (
                                                    context,
                                                    error,
                                                    stackTrace,
                                                  ) => _buildFallbackAvatar(),
                                                )
                                              : (!_isPhotoRemoved &&
                                                        DemoProfileStore
                                                                .avatarBytes !=
                                                            null
                                                    ? Image.memory(
                                                        DemoProfileStore
                                                            .avatarBytes!,
                                                        width: 86,
                                                        height: 86,
                                                        fit: BoxFit.cover,
                                                        errorBuilder: (
                                                          context,
                                                          error,
                                                          stackTrace,
                                                        ) => _buildFallbackAvatar(),
                                                      )
                                                    : Image.asset(
                                                        NearFixAssets
                                                            .providerAvatar,
                                                        width: 86,
                                                        height: 86,
                                                        fit: BoxFit.contain,
                                                        errorBuilder: (
                                                          context,
                                                          error,
                                                          stackTrace,
                                                        ) => _buildFallbackAvatar(),
                                                      )),
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 0,
                                        right: 0,
                                        child: Semantics(
                                          label: l10n.changePhoto,
                                          button: true,
                                          child: NearFixTapSpotlightTarget(
                                            isCircle: true,
                                            isNavigation: false,
                                            onTap: _handleChangePhoto,
                                            child: Container(
                                              width: 30,
                                              height: 30,
                                              decoration: BoxDecoration(
                                                color:
                                                    NearFixPalette.vividOrange,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: NearFixPalette.white,
                                                  width: 2.0,
                                                ),
                                              ),
                                              child: const Center(
                                                child: Icon(
                                                  Icons.camera_alt_rounded,
                                                  color: Colors.white,
                                                  size: 15,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // 2. Outlined "Change Photo" button
                                Center(
                                  child: NearFixTapSpotlightTarget(
                                    borderRadius: 12,
                                    isNavigation: false,
                                    onTap: _handleChangePhoto,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: NearFixPalette.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: NearFixPalette.vividOrange,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Text(
                                        l10n.changePhoto,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: NearFixPalette.vividOrange,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // 3. "Full Name" Field
                                Text(
                                  l10n.fullName,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: NearFixPalette.navy,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _nameController,
                                  textCapitalization: TextCapitalization.words,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: NearFixPalette.navy,
                                  ),
                                  decoration: InputDecoration(
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    hintText: l10n.fullNameHint,
                                    hintStyle: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: NearFixPalette.slate,
                                    ),
                                    errorText: _nameError,
                                    errorStyle: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.redAccent,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                        width: 1.2,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                        width: 1.2,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: NearFixPalette.vividOrange,
                                        width: 1.5,
                                      ),
                                    ),
                                    errorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Colors.redAccent,
                                        width: 1.5,
                                      ),
                                    ),
                                    focusedErrorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Colors.redAccent,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                  onChanged: (val) {
                                    if (_nameError != null) {
                                      setState(() {
                                        _nameError = null;
                                      });
                                    }
                                  },
                                ),
                                const SizedBox(height: 18),

                                // Phone number: editable in live mode with a
                                // fixed +94 prefix; email stays read-only.
                                if (BookingRepository.isDemoMode)
                                  _buildReadOnlyField(
                                    label: 'Phone Number',
                                    value: _phone,
                                    icon: Icons.phone_outlined,
                                  )
                                else
                                  _buildPhoneField(),
                                const SizedBox(height: 18),
                                _buildReadOnlyField(
                                  label: 'Email',
                                  value: _email,
                                  icon: Icons.email_outlined,
                                ),
                                const SizedBox(height: 18),

                                // 4. "About Me" Field (Optional)
                                Row(
                                  children: [
                                    Text(
                                      l10n.aboutMe,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: NearFixPalette.navy,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      '(Optional)',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: NearFixPalette.slate,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _bioController,
                                  readOnly: !BookingRepository.isDemoMode,
                                  minLines: 3,
                                  maxLines: 5,
                                  keyboardType: TextInputType.multiline,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: NearFixPalette.navy,
                                  ),
                                  decoration: InputDecoration(
                                    filled: true,
                                    fillColor: BookingRepository.isDemoMode
                                        ? const Color(0xFFF8FAFC)
                                        : const Color(0xFFF1F5F9),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    hintText: BookingRepository.isDemoMode
                                        ? l10n.aboutMeHint
                                        : null,
                                    hintStyle: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: NearFixPalette.slate,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                        width: 1.2,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                        width: 1.2,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: NearFixPalette.vividOrange,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Years of experience (editable here; My
                                // Services shows it read-only).
                                if (!BookingRepository.isDemoMode)
                                  _buildServicesEditor(),

                                // 5. Full-width orange-to-gold "Save Changes" Button
                                NearFixTapSpotlightTarget(
                                  borderRadius: 14,
                                  isNavigation: false,
                                  onTap: _handleSave,
                                  child: Container(
                                    width: double.infinity,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          NearFixPalette.vividOrange,
                                          NearFixPalette.gold,
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: NearFixPalette.vividOrange
                                              .withValues(alpha: 0.35),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        l10n.saveChanges,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: -0.2,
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
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _EditProfileCornerWavePainter extends CustomPainter {
  const _EditProfileCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Layer 1: Soft Gold Wave
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0x52FEBA35), Color(0x24FDD47E)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.22, 0)
      ..cubicTo(
        size.width * 0.45,
        size.height * 0.35,
        size.width * 0.58,
        size.height * 0.75,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    // Layer 2: Vivid Orange Wave
    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0x4AFE5800), Color(0x22FEBA35)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.38, 0)
      ..cubicTo(
        size.width * 0.55,
        size.height * 0.42,
        size.width * 0.68,
        size.height * 0.82,
        size.width,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(orangePath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
