import 'package:aran/l10n/nearfix_localizations.dart';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../../../shared/widgets/app_button.dart';
import '../models/customer_demo_profile.dart';

enum _PhotoAction { camera, gallery, remove }

class CustomerPersonalInformationScreen extends StatefulWidget {
  const CustomerPersonalInformationScreen({
    super.key,
    required this.profile,
    this.viewOnly = false,
  });

  final CustomerDemoProfile profile;

  /// Shows the details read-only. Editing opens only from "Edit Profile".
  final bool viewOnly;

  @override
  State<CustomerPersonalInformationScreen> createState() =>
      _CustomerPersonalInformationScreenState();
}

class _CustomerPersonalInformationScreenState
    extends State<CustomerPersonalInformationScreen> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _phone = TextEditingController(text: widget.profile.phoneNumber);
  late final _email = TextEditingController(text: widget.profile.email);
  late Uint8List? _photo = widget.profile.photoBytes;
  late bool _photoRemoved = widget.profile.photoRemoved;
  late final bool _signedIn = _isSignedIn();
  bool _pickingPhoto = false;

  bool _isSignedIn() {
    if (BookingRepository.isDemoMode) return false;
    try {
      return ProviderScope.containerOf(context, listen: false)
          .read(authSessionServiceProvider)
          .state
          .isAuthenticated;
    } catch (_) {
      return false;
    }
  }
  bool _confirmingDiscard = false;

  String? get _nameError =>
      _name.text.trim().isEmpty ? 'Enter your full name.' : null;

  String? get _phoneError {
    final raw = _phone.text.trim();
    if (raw.isEmpty) return 'Enter your phone number.';
    final number = raw.replaceAll(RegExp(r'[\s()-]'), '');
    return RegExp(r'^(?:\+94|0094|94|0)7\d{8}$').hasMatch(number)
        ? null
        : 'Enter a valid Sri Lankan mobile number.';
  }

  String? get _emailError {
    final email = _email.text.trim();
    if (email.isEmpty) return 'Enter your email address.';
    return RegExp(r'^[^\s@.]+(?:\.[^\s@.]+)*@(?:[a-zA-Z0-9-]+\.)+[a-zA-Z]{2,}$')
            .hasMatch(email)
        ? null
        : 'Enter a valid email address.';
  }

  bool get _canSave =>
      !_pickingPhoto &&
      _nameError == null &&
      _phoneError == null &&
      _emailError == null;

  bool get _hasChanges =>
      _name.text.trim() != widget.profile.name ||
      _phone.text.trim() != widget.profile.phoneNumber ||
      _email.text.trim() != widget.profile.email ||
      _photoRemoved != widget.profile.photoRemoved ||
      !listEquals(_photo, widget.profile.photoBytes);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_canSave) return;
    if (!BookingRepository.isDemoMode) {
      try {
        final container = ProviderScope.containerOf(context, listen: false);
        final session = container.read(authSessionServiceProvider);
        if (session.state.isAuthenticated) {
          await container
              .read(authRepositoryProvider)
              .updateMyProfile(
                displayName: _name.text.trim(),
                mobileNumber: _phone.text
                    .trim()
                    .replaceAll(RegExp(r'[\s()-]'), '')
                    .replaceFirst(RegExp(r'^0094'), '+94'),
              );
          await session.refreshProfile();
        }
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: NearFixCustomerText(
              'Unable to update profile on backend. Please try again.',
            ),
          ),
        );
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(
      widget.profile.copyWith(
        name: _name.text.trim(),
        phoneNumber: _phone.text.trim(),
        email: _email.text.trim(),
        photoBytes: _photo,
        photoRemoved: _photoRemoved,
      ),
    );
  }

  Future<void> _goBack() async {
    if (!_hasChanges) {
      Navigator.of(context).pop();
      return;
    }
    if (_confirmingDiscard) return;
    _confirmingDiscard = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const NearFixCustomerText('Discard unsaved changes?'),
        content: const NearFixCustomerText(
          'Your changes to this preview profile will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const NearFixCustomerText('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const NearFixCustomerText('Discard changes'),
          ),
        ],
      ),
    );
    _confirmingDiscard = false;
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _changePhoto() async {
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 480),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const NearFixCustomerText(
                'Change Profile Photo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              _photoOption(
                icon: Icons.photo_camera_outlined,
                title: 'Take Photo',
                subtitle: 'Capture a new photo using camera.',
                onTap: () => Navigator.pop(sheetContext, _PhotoAction.camera),
              ),
              _photoOption(
                icon: Icons.photo_library_outlined,
                title: 'Choose from Gallery',
                subtitle: 'Select an existing photo.',
                onTap: () => Navigator.pop(sheetContext, _PhotoAction.gallery),
              ),
              _photoOption(
                icon: Icons.delete_outline_rounded,
                title: 'Remove Photo',
                subtitle: 'Remove current profile picture.',
                onTap: _photoRemoved
                    ? null
                    : () => Navigator.pop(sheetContext, _PhotoAction.remove),
                destructive: true,
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const NearFixCustomerText('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == _PhotoAction.remove) {
      await _removePhoto();
      return;
    }
    // The web picker uses a file input with a camera hint where supported.
    final canCapture =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    await _pickPhoto(
      action == _PhotoAction.camera && canCapture
          ? ImageSource.camera
          : ImageSource.gallery,
    );
  }

  Widget _photoOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    bool destructive = false,
  }) {
    final iconColor = destructive
        ? const Color(0xFFB42318)
        : AppTheme.primaryOrange;
    return Card(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x180F172A),
      child: ListTile(
        enabled: onTap != null,
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: destructive
              ? const Color(0xFFFFEAE7)
              : const Color(0xFFFFF1E7),
          foregroundColor: iconColor,
          child: Icon(icon),
        ),
        title: NearFixCustomerText(
          title,
          style: TextStyle(
            color: destructive ? iconColor : AppTheme.darkNavy,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: NearFixCustomerText(subtitle),
      ),
    );
  }

  Future<void> _removePhoto() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const NearFixCustomerText('Remove Profile Photo?'),
        content: const NearFixCustomerText(
          'Are you sure you want to remove your profile photo?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const NearFixCustomerText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFB42318),
            ),
            child: const NearFixCustomerText('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _photo = null;
      _photoRemoved = true;
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_pickingPhoto) return;
    setState(() => _pickingPhoto = true);
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        requestFullMetadata: false,
      );
      if (image == null || !mounted) return;
      const maxBytes = 10 * 1024 * 1024;
      if (await image.length() > maxBytes) {
        _showPhotoNotice('Choose a photo no larger than 10 MB.');
        return;
      }
      final bytes = await image.readAsBytes();
      if (bytes.length > maxBytes) {
        _showPhotoNotice('Choose a photo no larger than 10 MB.');
        return;
      }
      if (!_isSupportedPhoto(bytes)) {
        _showPhotoNotice('Choose a JPG, JPEG or PNG photo.');
        return;
      }
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoRemoved = false;
      });
    } on PlatformException catch (error) {
      final denied =
          error.code.endsWith('_denied') || error.code.endsWith('_restricted');
      _showPhotoNotice(
        source == ImageSource.camera
            ? (denied
                  ? 'Camera access was denied. Choose a photo from the gallery or allow camera access in Settings.'
                  : 'Camera is unavailable. Choose a photo from the gallery.')
            : (denied
                  ? 'Photo access was denied. Check your device settings.'
                  : 'Unable to open the photo picker.'),
      );
    } catch (_) {
      _showPhotoNotice(
        'Unable to load the photo. Choose a valid JPG or PNG image.',
      );
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  bool _isSupportedPhoto(Uint8List bytes) {
    const pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    final isPng =
        bytes.length >= pngSignature.length &&
        listEquals(bytes.sublist(0, pngSignature.length), pngSignature);
    final isJpeg =
        bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;
    return isPng || isJpeg;
  }

  void _showPhotoNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: NearFixCustomerText(message)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<CustomerDemoProfile>(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  SizedBox(
                    height: kToolbarHeight,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 52),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: NearFixCustomerText(
                              'Personal Information',
                              style: TextStyle(
                                color: AppTheme.darkNavy,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            tooltip: context.customerLabel('Back'),
                            onPressed: _goBack,
                            icon: const Icon(Icons.arrow_back_rounded),
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildPhotoCard(),
                          const SizedBox(height: 20),
                          _field(
                            key: const ValueKey('customer_edit_name'),
                            controller: _name,
                            label: 'Full Name',
                            icon: Icons.person_outline_rounded,
                            error: _nameError,
                            readOnly: widget.viewOnly,
                          ),
                          const SizedBox(height: 14),
                          _field(
                            key: const ValueKey('customer_edit_phone'),
                            controller: _phone,
                            label: 'Phone Number',
                            icon: Icons.phone_outlined,
                            error: _phoneError,
                            keyboardType: TextInputType.phone,
                            readOnly: widget.viewOnly,
                          ),
                          const SizedBox(height: 14),
                          _field(
                            key: const ValueKey('customer_edit_email'),
                            controller: _email,
                            label: 'Email Address',
                            icon: Icons.mail_outline_rounded,
                            error: _emailError,
                            keyboardType: TextInputType.emailAddress,
                            // The sign-in email is the login identity and is
                            // not changed from this screen.
                            readOnly: widget.viewOnly || _signedIn,
                            helper: !widget.viewOnly && _signedIn
                                ? 'Your sign-in email cannot be changed here.'
                                : null,
                          ),
                          if (!widget.viewOnly) ...[
                          const SizedBox(height: 24),
                          AppButton.gradient(
                            key: const ValueKey('customer_edit_save'),
                            text: context.customerLabel('Save Changes'),
                            fitText: true,
                            onPressed: _canSave ? _save : null,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.darkNavy,
                            ),
                            child: const NearFixCustomerText('Cancel'),
                          ),
                          ],
                        ],
                      ),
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

  Widget _buildPhotoCard() {
    final photo = _photo;
    const fallback = ColoredBox(
      key: ValueKey('customer_edit_photo_fallback'),
      color: Color(0xFFFFF1E7),
      child: SizedBox.square(
        dimension: 108,
        child: Icon(
          Icons.person_rounded,
          size: 54,
          color: AppTheme.primaryOrange,
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1E7DF)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.primaryOrange, width: 2),
                  ),
                  child: ClipOval(
                    child: _photoRemoved
                        ? fallback
                        : Image(
                            key: const ValueKey('customer_edit_photo'),
                            image: photo == null
                                ? const AssetImage(
                                    CustomerDemoProfile.photoAssetPath,
                                  )
                                : MemoryImage(photo),
                            width: 108,
                            height: 108,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => fallback,
                          ),
                  ),
                ),
                if (!widget.viewOnly)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: IconButton.filled(
                    tooltip: context.customerLabel('Choose profile photo'),
                    onPressed: _pickingPhoto ? null : _changePhoto,
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.primaryOrange,
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white, width: 2),
                    ),
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                  ),
                ),
              ],
            ),
            if (!widget.viewOnly) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _pickingPhoto ? null : _changePhoto,
                child: const NearFixCustomerText('Change Photo'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? error,
    TextInputType? keyboardType,
    bool readOnly = false,
    String? helper,
  }) {
    final radius = BorderRadius.circular(14);
    return TextField(
      key: key,
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(color: AppTheme.darkNavy),
      decoration: InputDecoration(
        labelText: context.customerLabel(label),
        prefixIcon: Icon(icon, color: AppTheme.darkNavy),
        filled: true,
        fillColor: Colors.white,
        errorText: error == null ? null : context.customerLabel(error),
        errorMaxLines: 2,
        helperText: helper == null ? null : context.customerLabel(helper),
        border: OutlineInputBorder(borderRadius: radius),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: Color(0xFFE7E1DA)),
        ),
      ),
    );
  }
}
