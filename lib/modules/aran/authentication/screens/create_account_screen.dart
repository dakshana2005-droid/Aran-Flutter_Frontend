import 'dart:ui' as ui;
import 'package:camera/camera.dart' as camera;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/validators.dart';
import '../../onboarding/models/provider_profile_draft.dart';
import '../controllers/registration_controller.dart';
import '../controllers/registration_state.dart';
import '../models/registration_draft.dart';
import '../services/provider_registration_flow.dart';
import '../widgets/aran_logo.dart';
import '../widgets/field_error_text.dart';
import 'registration_otp_screen.dart';
import 'terms_privacy_screen.dart';

enum _NicSide { front, back }

enum _NicImageAction { camera, gallery, remove }

class _NicCameraPreview extends StatefulWidget {
  const _NicCameraPreview();

  @override
  State<_NicCameraPreview> createState() => _NicCameraPreviewState();
}

class _NicCameraPreviewState extends State<_NicCameraPreview> {
  camera.CameraController? _controller;
  bool _capturing = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _openCamera();
  }

  Future<void> _openCamera() async {
    camera.CameraController? controller;
    try {
      final cameras = await camera.availableCameras();
      if (cameras.isEmpty) throw StateError('No camera available');
      final selected = cameras.firstWhere(
        (item) => item.lensDirection == camera.CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = camera.CameraController(
        selected,
        camera.ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (_) {
      await controller?.dispose();
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      final image = await controller.takePicture();
      final bytes = await image.readAsBytes();
      if (mounted) Navigator.of(context).pop(bytes);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: _failed
                    ? const Text('Unable to open camera or image picker.')
                    : controller == null
                    ? const CircularProgressIndicator()
                    : AspectRatio(
                        aspectRatio: controller.value.aspectRatio,
                        child: camera.CameraPreview(controller),
                      ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: controller == null || _capturing || _failed
                      ? null
                      : _capture,
                  child: const Text('Capture'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Screen 05: Create Your Account Screen (Combined Registration)
///
/// Implements unified user registration for ARAN with integrated role selection.
/// Allows the user to select their role (Customer or Service Provider) on this screen
/// and dynamically displays customer or provider-specific fields below without any
/// screen or route navigation.
///
/// Features:
/// - Official ARAN branding (Emblem and Tamil wordmark; no English wordmark).
/// - "Create Your Account" main heading and subtitle.
/// - 2-step progress indicator: Details (Active) -> Verify (Inactive).
/// - Role Selection cards positioned prominently above the form:
///   - Customer (default)
///   - Service Provider
/// - Common form fields: Full Name, Phone (+94 Sri Lanka prefix), Optional Email,
///   Password, and Confirm Password.
/// - Dynamic Service Provider-specific fields (when Service Provider is selected):
///   - Offered Services (multi-select grid from ProviderServiceCatalog)
///   - Years of Experience (dropdown from ProviderServiceCatalog)
///   - Service Area (Optional district dropdown)
///   - About You (multiline with 300 character limit)
///   - NIC Verification (required Front and Back photo uploads with preview, replacement, removal)
/// - Single-border styling on all inputs.
/// - Preserves common field values when switching roles.
/// - Terms & Privacy Policy checkbox.
/// - Next action button and Log In footer link.
class CreateAccountScreen extends StatefulWidget {
  final VoidCallback? onBackPressed;
  final VoidCallback? onLoginPressed;
  final void Function(RegistrationDraft draft)? onNext;
  final RegistrationDraft? initialDraft;
  final ImagePicker? imagePicker;
  final RegistrationController? controller;

  const CreateAccountScreen({
    super.key,
    this.onBackPressed,
    this.onLoginPressed,
    this.onNext,
    this.initialDraft,
    this.imagePicker,
    this.controller,
  });

  /// Normalizes a Sri Lankan phone number to +947XXXXXXXX format.
  static String normalizePhoneNumber(String raw) {
    String cleaned = raw.replaceAll(RegExp(r'[\s\-]'), '').trim();
    if (cleaned.startsWith('+94')) {
      cleaned = cleaned.substring(3);
    } else if (cleaned.startsWith('0094')) {
      cleaned = cleaned.substring(4);
    } else if (cleaned.startsWith('94')) {
      cleaned = cleaned.substring(2);
    } else if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    return '+94$cleaned';
  }

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();

  // Selected Role (defaults to customer or restored from initialDraft)
  late RegistrationRole _selectedRole;

  // Common form field controllers
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms = false;
  String? _termsError;
  String _selectedCountryCode = '+94';

  bool _hasNameError = false;
  bool _hasPhoneError = false;
  bool _hasEmailError = false;
  bool _hasPasswordError = false;
  bool _hasConfirmPasswordError = false;

  // Service Provider-specific fields
  String? _selectedSpecialization;
  Set<String> get _selectedServices =>
      _selectedSpecialization != null ? {_selectedSpecialization!} : const <String>{};
  String? _selectedExperience;
  String? _selectedServiceArea;
  late final TextEditingController _aboutController;
  late final FocusNode _aboutFocusNode;

  // NIC Verification photos (in-memory bytes)
  Uint8List? _nicFrontBytes;
  Uint8List? _nicBackBytes;
  bool _pickingImage = false;
  bool _isSubmitting = false;
  ProviderSubscription<RegistrationController>? _controllerSub;

  String? _servicesError;
  String? _experienceError;
  String? _serviceAreaError;
  String? _aboutError;
  String? _nicFrontError;
  String? _nicBackError;
  String? _nicDuplicateError;

  late final ImagePicker _picker;

  @override
  void initState() {
    super.initState();
    _picker = widget.imagePicker ?? ImagePicker();

    final initial = widget.initialDraft;
    _selectedRole = initial?.role ?? RegistrationRole.customer;

    _nameController = TextEditingController(text: initial?.fullName ?? '');

    String phoneText = initial?.phoneNumber ?? '';
    if (phoneText.startsWith('+94')) {
      phoneText = phoneText.substring(3);
    }
    _phoneController = TextEditingController(text: phoneText);
    _emailController = TextEditingController(text: initial?.email ?? '');
    _passwordController = TextEditingController(text: initial?.password ?? '');
    _confirmPasswordController =
        TextEditingController(text: initial?.password ?? '');
    _agreedToTerms = initial?.agreedToTerms ?? false;

    // Provider fields
    if (initial?.selectedServices != null &&
        initial!.selectedServices.isNotEmpty) {
      _selectedSpecialization = initial.selectedServices.first;
    } else {
      _selectedSpecialization = null;
    }
    _selectedExperience = initial?.experienceYears;
    _selectedServiceArea = initial?.serviceArea;
    _aboutController = TextEditingController(text: initial?.aboutYou ?? '')
      ..addListener(_onFocusChange);
    _aboutFocusNode = FocusNode()..addListener(_onFocusChange);

    _nicFrontBytes = initial?.nicFrontPhoto;
    _nicBackBytes = initial?.nicBackPhoto;

    _nameFocus.addListener(_onFocusChange);
    _phoneFocus.addListener(_onFocusChange);
    _emailFocus.addListener(_onFocusChange);
    _passwordFocus.addListener(_onFocusChange);
    _confirmPasswordFocus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controllerSub?.close();
    _nameFocus.removeListener(_onFocusChange);
    _phoneFocus.removeListener(_onFocusChange);
    _emailFocus.removeListener(_onFocusChange);
    _passwordFocus.removeListener(_onFocusChange);
    _confirmPasswordFocus.removeListener(_onFocusChange);
    _aboutFocusNode.removeListener(_onFocusChange);

    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _aboutController.dispose();

    _nameFocus.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    _aboutFocusNode.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.login);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleLogin() {
    if (widget.onLoginPressed != null) {
      widget.onLoginPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.login);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleTermsLink() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.termsPrivacy);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const TermsPrivacyScreen(),
        ),
      );
    }
  }

  void _handleRoleSelect(RegistrationRole role) {
    if (_selectedRole == role) return;
    setState(() {
      _selectedRole = role;
      // Clear validation errors when toggling role
      _hasEmailError = false;
      _servicesError = null;
      _experienceError = null;
      _serviceAreaError = null;
      _aboutError = null;
      _nicFrontError = null;
      _nicBackError = null;
      _nicDuplicateError = null;
    });
  }

  IconData _getServiceIcon(String id) {
    switch (id) {
      case 'electrical':
        return Icons.bolt_rounded;
      case 'plumbing':
        return Icons.plumbing_rounded;
      case 'vehicle_service':
        return Icons.directions_car_outlined;
      case 'ac_repair':
        return Icons.ac_unit_rounded;
      case 'painting':
        return Icons.format_paint_rounded;
      case 'appliance_repair':
        return Icons.local_laundry_service_outlined;
      case 'cleaning_service':
        return Icons.cleaning_services_rounded;
      case 'pest_control':
        return Icons.pest_control_outlined;
      case 'locksmith':
        return Icons.lock_outline_rounded;
      default:
        return Icons.build_rounded;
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

  Future<void> _handleNicImagePick(_NicSide side) async {
    if (_pickingImage) return;
    final currentBytes = side == _NicSide.front ? _nicFrontBytes : _nicBackBytes;
    final hasImage = currentBytes != null && currentBytes.isNotEmpty;
    final sideTitle = side == _NicSide.front ? 'NIC Front Side' : 'NIC Back Side';

    final action = await showModalBottomSheet<_NicImageAction>(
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
              Text(
                hasImage ? 'Replace $sideTitle Photo' : 'Upload $sideTitle Photo',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.darkNavy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8F1FA),
                  foregroundColor: AppColors.actionBlue,
                  child: Icon(Icons.photo_camera_outlined),
                ),
                title: const Text(
                  'Take Photo',
                  style: TextStyle(
                    color: AppColors.darkNavy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text('Capture photo using camera.'),
                onTap: () => Navigator.pop(sheetContext, _NicImageAction.camera),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8F1FA),
                  foregroundColor: AppColors.actionBlue,
                  child: Icon(Icons.photo_library_outlined),
                ),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(
                    color: AppColors.darkNavy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text('Select an existing photo from device.'),
                onTap: () => Navigator.pop(sheetContext, _NicImageAction.gallery),
              ),
              if (hasImage)
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFEAE7),
                    foregroundColor: AppColors.error,
                    child: Icon(Icons.delete_outline_rounded),
                  ),
                  title: const Text(
                    'Remove Photo',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text('Remove currently selected photo.'),
                  onTap: () => Navigator.pop(sheetContext, _NicImageAction.remove),
                ),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || action == null) return;

    if (_pickingImage) return;

    if (action == _NicImageAction.remove) {
      setState(() {
        if (side == _NicSide.front) {
          _nicFrontBytes = null;
        } else {
          _nicBackBytes = null;
        }
        _nicDuplicateError = null;
      });
      return;
    }

    setState(() => _pickingImage = true);

    try {
      final canCapture =
          kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS;
      if (action == _NicImageAction.camera && !canCapture) {
        _showNotice('Unable to open camera or image picker.');
        return;
      }
      final source = action == _NicImageAction.camera
          ? ImageSource.camera
          : ImageSource.gallery;

      const maxBytes = 10 * 1024 * 1024; // 10 MB upload limit
      Uint8List? bytes;
      if (kIsWeb && action == _NicImageAction.camera) {
        bytes = await Navigator.of(context).push<Uint8List>(
          MaterialPageRoute(builder: (_) => const _NicCameraPreview()),
        );
      } else {
        final file = await _picker.pickImage(
          source: source,
          requestFullMetadata: false,
        );
        if (file == null || !mounted) return;
        if (await file.length() > maxBytes) {
          _showNotice('Please select an image smaller than 10 MB.');
          return;
        }
        bytes = await file.readAsBytes();
      }
      if (bytes == null || !mounted) return;
      if (bytes.length > maxBytes) {
        _showNotice('Please select an image smaller than 10 MB.');
        return;
      }

      if (!_isSupportedPhoto(bytes)) {
        _showNotice('Supported formats are JPG, JPEG, or PNG.');
        return;
      }

      // Verify image readability via Flutter engine codec
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }

      if (!mounted) return;

      // Check duplicate image selection between Front and Back
      final otherBytes =
          side == _NicSide.front ? _nicBackBytes : _nicFrontBytes;
      if (otherBytes != null && listEquals(bytes, otherBytes)) {
        setState(() {
          _nicDuplicateError =
              'Front and back images cannot be identical. Please upload distinct photos.';
        });
        _showNotice(
          'Front and back images cannot be identical. Please upload distinct photos.',
        );
        return;
      }

      setState(() {
        if (side == _NicSide.front) {
          _nicFrontBytes = bytes;
          _nicFrontError = null;
        } else {
          _nicBackBytes = bytes;
          _nicBackError = null;
        }
        _nicDuplicateError = null;
      });
    } on PlatformException catch (error) {
      final denied =
          error.code.endsWith('_denied') || error.code.endsWith('_restricted');
      _showNotice(
        denied
            ? 'Permission was denied. Please grant access in your device settings.'
            : 'Unable to open camera or image picker.',
      );
    } catch (_) {
      _showNotice('Unable to load image. Please select a valid JPG or PNG file.');
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  void _showNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  RegistrationController? _resolveController() {
    if (widget.controller != null) {
      return widget.controller;
    }
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      _controllerSub ??= container.listen(
        registrationControllerProvider,
        (_, _) {},
      );
      return _controllerSub!.read();
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleNext() async {
    if (_isSubmitting) return;
    // Field errors are shown below each box, so validate directly instead of
    // through the Form (which would draw the message inside the box).
    final isFormValid =
        AppValidators.name(_nameController.text) == null &&
        AppValidators.phone(_phoneController.text) == null &&
        AppValidators.email(_emailController.text) == null &&
        AppValidators.registrationPassword(_passwordController.text) == null &&
        AppValidators.confirmPassword(
              _confirmPasswordController.text,
              _passwordController.text,
            ) ==
            null;

    // Validate provider-specific fields if Service Provider is selected
    bool isProviderValid = true;
    if (_selectedRole == RegistrationRole.serviceProvider) {
      setState(() {
        if (_selectedSpecialization == null ||
            _selectedSpecialization!.trim().isEmpty) {
          _servicesError = 'Please select a service specialization.';
          isProviderValid = false;
        } else {
          _servicesError = null;
        }

        if (_selectedExperience == null || _selectedExperience!.trim().isEmpty) {
          _experienceError = 'Please select your years of experience.';
          isProviderValid = false;
        } else {
          _experienceError = null;
        }

        if (_selectedServiceArea == null ||
            _selectedServiceArea!.trim().isEmpty) {
          _serviceAreaError = 'Please select your service area.';
          isProviderValid = false;
        } else {
          _serviceAreaError = null;
        }

        final aboutText = _aboutController.text.trim();
        if (aboutText.isEmpty) {
          _aboutError = 'Please provide a brief description about yourself.';
          isProviderValid = false;
        } else if (aboutText.characters.length > 300) {
          _aboutError = 'About description cannot exceed 300 characters.';
          isProviderValid = false;
        } else {
          _aboutError = null;
        }

        // NIC photos are optional: the application reaches the admin
        // with or without them.
        _nicFrontError = null;
        _nicBackError = null;

        // NIC Duplicate check
        if (_nicFrontBytes != null &&
            _nicBackBytes != null &&
            listEquals(_nicFrontBytes, _nicBackBytes)) {
          _nicDuplicateError =
              'Front and back images cannot be identical. Please upload distinct photos.';
          isProviderValid = false;
        } else {
          _nicDuplicateError = null;
        }
      });
    }

    setState(() {
      _hasNameError = AppValidators.name(_nameController.text) != null;
      _hasPhoneError = AppValidators.phone(_phoneController.text) != null;
      _hasEmailError = AppValidators.email(_emailController.text) != null;
      _hasPasswordError =
          AppValidators.registrationPassword(_passwordController.text) != null;
      _hasConfirmPasswordError = AppValidators.confirmPassword(
            _confirmPasswordController.text,
            _passwordController.text,
          ) !=
          null;

      if (!_agreedToTerms) {
        _termsError = 'Please agree to the Terms & Privacy Policy to continue.';
      } else {
        _termsError = null;
      }
    });

    if (!isFormValid || !_agreedToTerms || !isProviderValid) {
      return;
    }

    final normalizedPhone =
        CreateAccountScreen.normalizePhoneNumber(_phoneController.text);
    final emailText = _emailController.text.trim();

    final draft = RegistrationDraft(
      fullName: _nameController.text.trim(),
      phoneNumber: normalizedPhone,
      email: emailText.isNotEmpty ? emailText : null,
      password: _passwordController.text,
      agreedToTerms: _agreedToTerms,
      selectedRole: _selectedRole.id,
      selectedServices: _selectedRole == RegistrationRole.serviceProvider
          ? Set<String>.from(_selectedServices)
          : const {},
      experienceYears: _selectedRole == RegistrationRole.serviceProvider
          ? _selectedExperience
          : null,
      serviceArea: _selectedRole == RegistrationRole.serviceProvider
          ? _selectedServiceArea
          : null,
      aboutYou: _selectedRole == RegistrationRole.serviceProvider
          ? _aboutController.text.trim()
          : null,
      nicFrontPhoto: _selectedRole == RegistrationRole.serviceProvider
          ? _nicFrontBytes
          : null,
      nicBackPhoto: _selectedRole == RegistrationRole.serviceProvider
          ? _nicBackBytes
          : null,
    );

    if (widget.onNext != null) {
      widget.onNext!(draft);
      return;
    }

    final controller = _resolveController();
    if (controller == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration service is currently unavailable.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final isProvider = _selectedRole == RegistrationRole.serviceProvider;
    final regContext = await controller.submitCustomerRegistration(
      email: emailText,
      password: _passwordController.text,
      displayName: _nameController.text.trim(),
      mobileNumber: normalizedPhone,
      acceptTerms: _agreedToTerms,
      acceptPrivacy: _agreedToTerms,
      // Provider details go with the account so the backend creates the
      // pending application for admin review right away.
      providerSpecialization: isProvider ? draft.selectedServices.join(', ') : null,
      providerExperienceYears: isProvider
          ? ProviderRegistrationFlow.experienceLowerBound(draft.experienceYears)
          : null,
      providerServiceArea: isProvider ? draft.serviceArea : null,
      providerDescription: isProvider ? draft.aboutYou : null,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (regContext != null &&
        controller.state.status == RegistrationStatus.verificationRequired) {
      if (_selectedRole == RegistrationRole.serviceProvider) {
        ProviderScope.containerOf(context, listen: false)
            .read(providerRegistrationFlowProvider)
            .begin(draft);
      }
      _passwordController.clear();
      _confirmPasswordController.clear();

      final router = GoRouter.maybeOf(context);
      if (router != null) {
        context.push(AppRoutes.registrationOtp, extra: regContext);
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                RegistrationOtpScreen(registrationContext: regContext),
          ),
        );
      }
      return;
    }

    final errorMessage =
        controller.state.errorMessage ??
        'Registration could not be completed. Please try again.';
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(errorMessage),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                // 1. Unified Background Asset with Curves & Gear Accent
                Positioned.fill(
                  child: Image.asset(
                    AppAssets.loginBackground,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    excludeFromSemantics: true,
                  ),
                ),

                // 2. Foreground Scrollable Form Content
                SafeArea(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: AppSpacing.xs),

                          // Top-left circular Back button
                          Align(
                            alignment: Alignment.topLeft,
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      AppColors.border.withValues(alpha: 0.8),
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

                          const SizedBox(height: 2.0),

                          // Official ARAN Emblem (No English ARAN wordmark)
                          const AranLogo(
                            height: 72.0,
                            fit: BoxFit.contain,
                            semanticLabel: 'ARAN Logo',
                          ),

                          const SizedBox(height: 4.0),

                          // Official Tamil Calligraphy Wordmark
                          Image.asset(
                            AppAssets.aranTamilWordmark,
                            width: 130.0,
                            fit: BoxFit.contain,
                            semanticLabel: 'அரண்',
                          ),

                          const SizedBox(height: AppSpacing.md),

                          // Heading
                          const Text(
                            'Create Your Account',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.darkNavy,
                              fontSize: 27.0,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                              letterSpacing: -0.4,
                            ),
                          ),

                          const SizedBox(height: 4.0),

                          // Subtitle
                          const Text(
                            'Fill in your details to create an account.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          // Progress Indicator (2 steps: Details -> Verify)
                          _buildProgressIndicator(),

                          const SizedBox(height: AppSpacing.lg),

                          // Role Selection Cards (Customer vs Service Provider)
                          _buildRoleSelectionSection(),

                          const SizedBox(height: AppSpacing.lg),

                          // Form Field 1: Full Name
                          _buildNameField(),

                          const SizedBox(height: AppSpacing.md),

                          // Form Field 2: Phone Number with Sri Lanka +94
                          _buildPhoneField(),

                          const SizedBox(height: AppSpacing.md),

                          // Form Field 3: Email Address (Optional)
                          _buildEmailField(),

                          const SizedBox(height: AppSpacing.md),

                          // Form Field 4: Password
                          _buildPasswordField(),

                          const SizedBox(height: AppSpacing.md),

                          // Form Field 5: Confirm Password
                          _buildConfirmPasswordField(),

                          // Dynamic Service Provider Sections
                          if (_selectedRole ==
                              RegistrationRole.serviceProvider) ...[
                            const SizedBox(height: AppSpacing.lg),
                            _buildOfferedServicesSection(),
                            const SizedBox(height: AppSpacing.lg),
                            _buildExperienceSection(),
                            const SizedBox(height: AppSpacing.lg),
                            _buildServiceAreaSection(),
                            const SizedBox(height: AppSpacing.lg),
                            _buildAboutYouSection(),
                            const SizedBox(height: AppSpacing.lg),
                            _buildNicVerificationSection(),
                          ],

                          const SizedBox(height: AppSpacing.md),

                          // Terms and Privacy Policy Checkbox
                          _buildTermsCheckbox(),

                          if (_termsError != null) ...[
                            const SizedBox(height: 4.0),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 36.0),
                                child: Text(
                                  _termsError!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: AppSpacing.lg),

                          // Primary Action: Next Button
                          _buildNextButton(),

                          const SizedBox(height: AppSpacing.xl),

                          // Login Footer: Already have an account? Log In
                          _buildLoginFooter(),

                          const SizedBox(height: AppSpacing.xl),
                        ],
                      ),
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

  /// Horizontal 2-Step Progress Indicator (Details -> Verify)
  /// Step 1: Details (Active)
  /// Step 2: Verify (Inactive)
  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Step 1: Details (Active)
          _buildStepItem(
            stepNumber: '1',
            label: 'Details',
            isActive: true,
          ),

          // Connector line
          Expanded(
            child: Container(
              height: 2.0,
              margin: const EdgeInsets.only(bottom: 18.0),
              color: const Color(0xFFD4DFEB),
            ),
          ),

          // Step 2: Verify (Inactive)
          _buildStepItem(
            stepNumber: '2',
            label: 'Verify',
            isActive: false,
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem({
    required String stepNumber,
    required String label,
    required bool isActive,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30.0,
          height: 30.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: isActive
                ? const LinearGradient(
                    colors: [
                      Color(0xFF397DBD),
                      Color(0xFF28669E),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  )
                : null,
            color: isActive ? null : Colors.white,
            border: Border.all(
              color: isActive ? Colors.transparent : const Color(0xFFC4D5E5),
              width: 1.5,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: const Color(0xFF28669E).withValues(alpha: 0.25),
                      blurRadius: 6.0,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            stepNumber,
            style: TextStyle(
              color: isActive ? Colors.white : AppColors.secondaryText,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          label,
          style: TextStyle(
            color: isActive ? AppColors.actionBlue : AppColors.secondaryText,
            fontSize: 12.0,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  /// Role selection section placed above the registration form.
  Widget _buildRoleSelectionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Select Account Type',
            style: TextStyle(
              color: AppColors.darkNavy,
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4.0),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Choose how you want to use ARAN.',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13.0,
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        Row(
          children: [
            Expanded(
              child: _buildRoleCard(
                role: RegistrationRole.customer,
                title: 'Customer',
                subtitle: 'Seek help & services',
                icon: Icons.person_outline_rounded,
              ),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: _buildRoleCard(
                role: RegistrationRole.serviceProvider,
                title: 'Service Provider',
                subtitle: 'Offer help & skills',
                icon: Icons.handyman_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Compact Selectable Role Card with single border and accessible semantics.
  Widget _buildRoleCard({
    required RegistrationRole role,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == role;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$title role. $subtitle',
      child: Container(
        key: Key('role_card_container_${role.id}'),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFFBF5) : Colors.white,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: isSelected ? AppColors.orange : const Color(0xFFD4DFEB),
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.orange.withValues(alpha: 0.12)
                  : const Color(0x0A173B60),
              blurRadius: isSelected ? 8.0 : 4.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('role_card_${role.id}'),
            onTap: () => _handleRoleSelect(role),
            borderRadius: BorderRadius.circular(14.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 12.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 36.0,
                        height: 36.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: isSelected
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFF397DBD),
                                    Color(0xFF28669E),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                )
                              : null,
                          color: isSelected ? null : const Color(0xFFE8F1FA),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          icon,
                          size: 20.0,
                          color: isSelected ? Colors.white : AppColors.actionBlue,
                        ),
                      ),
                      Container(
                        width: 20.0,
                        height: 20.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.actionBlue
                              : Colors.transparent,
                          border: isSelected
                              ? null
                              : Border.all(
                                  color: const Color(0xFFC4D5E5),
                                  width: 1.5,
                                ),
                        ),
                        alignment: Alignment.center,
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 14.0,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10.0),
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.darkNavy,
                      fontSize: 15.0,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12.0,
                      fontWeight: FontWeight.w400,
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

  Widget _buildSectionIcon(IconData icon) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F1FA),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        size: 16,
        color: AppColors.actionBlue,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Provider Section 1: Service Specialization *
  // ---------------------------------------------------------------------------
  Widget _buildOfferedServicesSection() {
    final hasError = _servicesError != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionIcon(Icons.build_rounded),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  text: 'Service Specialization ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                  children: [
                    TextSpan(
                      text: '*',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Select your primary area of expertise.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.secondaryText,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasError ? AppColors.error : AppColors.border,
              width: hasError ? 1.5 : 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08173B60),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0;
                  i < ProviderServiceCatalog.specializationOptions.length;
                  i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0xFFE2EAF2),
                  ),
                _buildServiceSpecializationRow(
                  ProviderServiceCatalog.specializationOptions[i],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'You can select only one service category.',
            style: TextStyle(
              fontSize: 12.0,
              color: AppColors.secondaryText,
            ),
          ),
        ),
        if (_servicesError != null) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _servicesError!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildServiceSpecializationRow(ProviderServiceOption option) {
    final isSelected = _selectedSpecialization == option.id;

    return Semantics(
      selected: isSelected,
      button: true,
      label: option.title,
      child: Material(
        color: isSelected ? const Color(0xFFFFF9F0) : Colors.white,
        child: InkWell(
          key: Key('service_specialization_${option.id}'),
          onTap: () {
            setState(() {
              _selectedSpecialization = option.id;
              _servicesError = null;
            });
          },
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
            child: Row(
              children: [
                // Relevant blue service icon inside subtle light-blue rounded background on left
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F1FA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    _getServiceIcon(option.id),
                    size: 20,
                    color: AppColors.actionBlue,
                  ),
                ),
                const SizedBox(width: 12),
                // Professionally aligned service name using dark navy typography
                Expanded(
                  child: Text(
                    option.title,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: AppColors.darkNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Radio selection indicator on the right
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.orange
                          : const Color(0xFFC4D5E5),
                      width: isSelected ? 2.0 : 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isSelected
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.orange,
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Provider Section 2: Years of Experience *
  // ---------------------------------------------------------------------------
  Widget _buildExperienceSection() {
    final hasError = _experienceError != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionIcon(Icons.work_outline_rounded),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  text: 'Years of Experience ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                  children: [
                    TextSpan(
                      text: '*',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError ? AppColors.error : AppColors.border,
              width: hasError ? 1.5 : 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08173B60),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              key: const Key('provider_profile_experience_dropdown'),
              isExpanded: true,
              value: _selectedExperience,
              hint: const Text(
                'Select experience',
                style: TextStyle(
                  color: AppColors.disabledText,
                  fontSize: 14,
                ),
              ),
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.secondaryText,
              ),
              items: ProviderServiceCatalog.experienceRanges.map((range) {
                return DropdownMenuItem<String>(
                  value: range,
                  child: Text(
                    range,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.darkNavy,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                setState(() {
                  _selectedExperience = val;
                  _experienceError = null;
                });
              },
            ),
          ),
        ),
        if (_experienceError != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _experienceError!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Provider Section 3: Service Area *
  // ---------------------------------------------------------------------------
  Widget _buildServiceAreaSection() {
    final hasError = _serviceAreaError != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionIcon(Icons.location_on_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  text: 'Service Area ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                  children: [
                    TextSpan(
                      text: '*',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError ? AppColors.error : AppColors.border,
              width: hasError ? 1.5 : 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08173B60),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              key: const Key('provider_profile_area_dropdown'),
              isExpanded: true,
              value: _selectedServiceArea,
              hint: const Text(
                'Select service area',
                style: TextStyle(
                  color: AppColors.disabledText,
                  fontSize: 14,
                ),
              ),
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.secondaryText,
              ),
              items: [
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text(
                    'None (Clear selection)',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.disabledText,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                ...ProviderServiceCatalog.sriLankaDistricts.map((district) {
                  return DropdownMenuItem<String>(
                    value: district,
                    child: Text(
                      district,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.darkNavy,
                      ),
                    ),
                  );
                }),
              ],
              onChanged: (val) {
                setState(() {
                  _selectedServiceArea =
                      (val == null || val.isEmpty) ? null : val;
                  _serviceAreaError = null;
                });
              },
            ),
          ),
        ),
        if (_serviceAreaError != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _serviceAreaError!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Provider Section 4: About You *
  // ---------------------------------------------------------------------------
  Widget _buildAboutYouSection() {
    final hasError = _aboutError != null;
    final isFocused = _aboutFocusNode.hasFocus;
    final characterCount = _aboutController.text.characters.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionIcon(Icons.person_outline_rounded),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  text: 'About You ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                  children: [
                    TextSpan(
                      text: '*',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError
                  ? AppColors.error
                  : (isFocused ? AppColors.borderFocused : AppColors.border),
              width: hasError || isFocused ? 1.5 : 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08173B60),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('provider_profile_about_field'),
                controller: _aboutController,
                focusNode: _aboutFocusNode,
                maxLines: 4,
                minLines: 3,
                maxLength: 300,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.darkNavy,
                  height: 1.4,
                ),
                decoration: const InputDecoration(
                  hintText: 'Briefly describe your services and experience...',
                  hintStyle: TextStyle(
                    color: AppColors.disabledText,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  filled: false,
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (_) {
                  if (_aboutError != null) {
                    setState(() {
                      _aboutError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  '$characterCount/300',
                  style: TextStyle(
                    fontSize: 12,
                    color: characterCount > 300
                        ? AppColors.error
                        : AppColors.secondaryText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_aboutError != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _aboutError!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Provider Section 5: NIC Verification *
  // ---------------------------------------------------------------------------
  Widget _buildNicVerificationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionIcon(Icons.badge_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  text: 'NIC Verification ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                  children: [
                    TextSpan(
                      text: '*',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Upload clear photos of both sides of your National Identity Card. Your ID remains confidential and is reviewed for verification.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.secondaryText,
              height: 1.3,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildNicUploadField(
          side: _NicSide.front,
          title: 'NIC Front Side *',
          imageBytes: _nicFrontBytes,
          errorText: _nicFrontError,
          keyPrefix: 'nic_front',
        ),
        const SizedBox(height: 12),
        _buildNicUploadField(
          side: _NicSide.back,
          title: 'NIC Back Side *',
          imageBytes: _nicBackBytes,
          errorText: _nicBackError,
          keyPrefix: 'nic_back',
        ),
        if (_nicDuplicateError != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _nicDuplicateError!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNicUploadField({
    required _NicSide side,
    required String title,
    required Uint8List? imageBytes,
    required String? errorText,
    required String keyPrefix,
  }) {
    final hasImage = imageBytes != null && imageBytes.isNotEmpty;
    final hasError = errorText != null;

    return Semantics(
      button: true,
      label: hasImage ? '$title uploaded. Tap to change.' : '$title upload field.',
      child: Container(
        decoration: BoxDecoration(
          color: hasImage ? const Color(0xFFF8FAFC) : Colors.white,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(
            color: hasError
                ? AppColors.error
                : (hasImage ? AppColors.actionBlue : AppColors.border),
            width: hasError || hasImage ? 1.5 : 1.0,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08173B60),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('${keyPrefix}_upload_card'),
            onTap: () => _handleNicImagePick(side),
            borderRadius: BorderRadius.circular(14.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        hasImage
                            ? Icons.check_circle_rounded
                            : Icons.credit_card_rounded,
                        color: hasImage ? AppColors.success : AppColors.actionBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w700,
                            color: hasImage ? AppColors.darkNavy : AppColors.darkNavy,
                          ),
                        ),
                      ),
                      if (hasImage)
                        TextButton.icon(
                          key: Key('${keyPrefix}_change_button'),
                          onPressed: () => _handleNicImagePick(side),
                          icon: const Icon(Icons.edit_outlined, size: 14),
                          label: const Text('Change', style: TextStyle(fontSize: 12)),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.actionBlue,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (hasImage) ...[
                    // Image Preview Container
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10.0),
                      child: Container(
                        height: 120,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2EAF2),
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        child: Image.memory(
                          imageBytes,
                          key: Key('${keyPrefix}_preview_image'),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Empty placeholder container
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 18.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FBFC),
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(
                          color: const Color(0xFFE2EAF2),
                          style: BorderStyle.solid,
                          width: 1.0,
                        ),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 28,
                            color: AppColors.actionBlue,
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Tap to upload or take a photo',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.actionBlue,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'JPG, JPEG, or PNG (up to 10 MB)',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (errorText != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      errorText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldContainer({
    required Widget child,
    bool isFocused = false,
    bool hasError = false,
    String? errorText,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 14.0, vertical: 2.0),
  }) {
    Color borderColor = AppColors.border;
    double borderWidth = 1.2;

    if (hasError) {
      borderColor = AppColors.error;
      borderWidth = isFocused ? 1.8 : 1.2;
    } else if (isFocused) {
      borderColor = AppColors.actionBlue;
      borderWidth = 1.8;
    }

    final box = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A173B60),
            blurRadius: 10.0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );

    // The message sits below the box (the field's own inline text is hidden).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [box, FieldErrorText(errorText)],
    );
  }

  /// Full Name field with person icon and separator.
  Widget _buildNameField() {
    return _buildFieldContainer(
      isFocused: _nameFocus.hasFocus,
      hasError: _hasNameError,
      errorText:
          _hasNameError ? AppValidators.name(_nameController.text) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.person_outline_rounded,
            color: AppColors.actionBlue,
            size: 22.0,
          ),
          const SizedBox(width: 10.0),
          Container(
            width: 1.0,
            height: 24.0,
            color: AppColors.border,
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: TextFormField(
              key: const Key('create_account_name_field'),
              controller: _nameController,
              focusNode: _nameFocus,
              textCapitalization: TextCapitalization.words,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 15.0,
                fontWeight: FontWeight.w500,
              ),
              decoration: const InputDecoration(
                hintText: 'Full Name',
                hintStyle: TextStyle(
                  color: AppColors.disabledText,
                  fontSize: 14.5,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                fillColor: Colors.transparent,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14.0),
              ),
              onChanged: (val) {
                if (_hasNameError) {
                  setState(() {
                    _hasNameError = AppValidators.name(val) != null;
                  });
                }
              },
              onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
            ),
          ),
        ],
      ),
    );
  }

  /// Phone number field with Sri Lanka flag, +94 dropdown, and phone input.
  Widget _buildPhoneField() {
    return _buildFieldContainer(
      isFocused: _phoneFocus.hasFocus,
      hasError: _hasPhoneError,
      errorText:
          _hasPhoneError ? AppValidators.phone(_phoneController.text) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Country Selector with Flag, +94, and dropdown chevron
          PopupMenuButton<String>(
            tooltip: 'Select Country',
            initialValue: _selectedCountryCode,
            onSelected: (val) {
              setState(() => _selectedCountryCode = val);
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: '+94',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      AppAssets.sriLankaFlag,
                      width: 24.0,
                      height: 16.0,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.flag,
                        size: 20.0,
                        color: AppColors.actionBlue,
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    const Text(
                      'Sri Lanka (+94)',
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    AppAssets.sriLankaFlag,
                    width: 22.0,
                    height: 15.0,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.flag,
                      size: 18.0,
                      color: AppColors.actionBlue,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Text(
                    _selectedCountryCode,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.0,
                    ),
                  ),
                  const SizedBox(width: 2.0),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.secondaryText,
                    size: 18.0,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8.0),

          // Vertical separator
          Container(
            width: 1.0,
            height: 24.0,
            color: AppColors.border,
          ),

          const SizedBox(width: 12.0),

          // Phone Number Input
          Expanded(
            child: TextFormField(
              key: const Key('create_account_phone_field'),
              controller: _phoneController,
              focusNode: _phoneFocus,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              textAlign: TextAlign.start,
              textAlignVertical: TextAlignVertical.center,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d\s\-]')),
              ],
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 15.0,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.0,
              ),
              decoration: const InputDecoration(
                hintText: '71 234 5678',
                hintStyle: TextStyle(
                  color: AppColors.disabledText,
                  fontSize: 14.5,
                  fontWeight: FontWeight.normal,
                  letterSpacing: 0.0,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                fillColor: Colors.transparent,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14.0),
              ),
              onChanged: (val) {
                if (_hasPhoneError) {
                  setState(() {
                    _hasPhoneError = AppValidators.phone(val) != null;
                  });
                }
              },
              onFieldSubmitted: (_) => _emailFocus.requestFocus(),
            ),
          ),
        ],
      ),
    );
  }

  /// Mandatory Email field ('Email Address *') with envelope icon and separator.
  Widget _buildEmailField() {
    return _buildFieldContainer(
      isFocused: _emailFocus.hasFocus,
      hasError: _hasEmailError,
      errorText:
          _hasEmailError ? AppValidators.email(_emailController.text) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.mail_outline_rounded,
            color: AppColors.actionBlue,
            size: 22.0,
          ),
          const SizedBox(width: 10.0),
          Container(
            width: 1.0,
            height: 24.0,
            color: AppColors.border,
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: TextFormField(
              key: const Key('create_account_email_field'),
              controller: _emailController,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 15.0,
                fontWeight: FontWeight.w500,
              ),
              decoration: const InputDecoration(
                hintText: 'Email Address *',
                hintStyle: TextStyle(
                  color: AppColors.disabledText,
                  fontSize: 14.5,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                fillColor: Colors.transparent,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14.0),
              ),
              onChanged: (val) {
                if (_hasEmailError) {
                  setState(() {
                    _hasEmailError = AppValidators.email(val) != null;
                  });
                }
              },
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
          ),
        ],
      ),
    );
  }

  /// Password field with lock icon, separator, and visibility toggle.
  Widget _buildPasswordField() {
    return _buildFieldContainer(
      isFocused: _passwordFocus.hasFocus,
      hasError: _hasPasswordError,
      errorText: _hasPasswordError
          ? AppValidators.registrationPassword(_passwordController.text)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: AppColors.actionBlue,
            size: 22.0,
          ),
          const SizedBox(width: 10.0),
          Container(
            width: 1.0,
            height: 24.0,
            color: AppColors.border,
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: TextFormField(
              key: const Key('create_account_password_field'),
              controller: _passwordController,
              focusNode: _passwordFocus,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 15.0,
                fontWeight: FontWeight.w500,
              ),
              decoration: const InputDecoration(
                hintText: 'Password',
                hintStyle: TextStyle(
                  color: AppColors.disabledText,
                  fontSize: 14.5,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                fillColor: Colors.transparent,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14.0),
              ),
              onChanged: (val) {
                if (_hasPasswordError) {
                  setState(() {
                    _hasPasswordError =
                        AppValidators.registrationPassword(val) != null;
                  });
                }
              },
              onFieldSubmitted: (_) => _confirmPasswordFocus.requestFocus(),
            ),
          ),
          IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppColors.secondaryText,
              size: 20.0,
            ),
            tooltip: _obscurePassword ? 'Show Password' : 'Hide Password',
            onPressed: () {
              setState(() {
                _obscurePassword = !_obscurePassword;
              });
            },
          ),
        ],
      ),
    );
  }

  /// Confirm Password field with lock icon, separator, and independent visibility toggle.
  Widget _buildConfirmPasswordField() {
    return _buildFieldContainer(
      isFocused: _confirmPasswordFocus.hasFocus,
      hasError: _hasConfirmPasswordError,
      errorText: _hasConfirmPasswordError
          ? AppValidators.confirmPassword(
              _confirmPasswordController.text,
              _passwordController.text,
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: AppColors.actionBlue,
            size: 22.0,
          ),
          const SizedBox(width: 10.0),
          Container(
            width: 1.0,
            height: 24.0,
            color: AppColors.border,
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: TextFormField(
              key: const Key('create_account_confirm_password_field'),
              controller: _confirmPasswordController,
              focusNode: _confirmPasswordFocus,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 15.0,
                fontWeight: FontWeight.w500,
              ),
              decoration: const InputDecoration(
                hintText: 'Confirm Password',
                hintStyle: TextStyle(
                  color: AppColors.disabledText,
                  fontSize: 14.5,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                fillColor: Colors.transparent,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14.0),
              ),
              onChanged: (val) {
                if (_hasConfirmPasswordError) {
                  setState(() {
                    _hasConfirmPasswordError = AppValidators.confirmPassword(
                          val,
                          _passwordController.text,
                        ) !=
                        null;
                  });
                }
              },
              onFieldSubmitted: (_) => _handleNext(),
            ),
          ),
          IconButton(
            icon: Icon(
              _obscureConfirmPassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppColors.secondaryText,
              size: 20.0,
            ),
            tooltip: _obscureConfirmPassword
                ? 'Show Confirm Password'
                : 'Hide Confirm Password',
            onPressed: () {
              setState(() {
                _obscureConfirmPassword = !_obscureConfirmPassword;
              });
            },
          ),
        ],
      ),
    );
  }

  /// Terms and Privacy Policy rounded checkbox row.
  Widget _buildTermsCheckbox() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 24.0,
          height: 24.0,
          child: Checkbox(
            key: const Key('create_account_terms_checkbox'),
            value: _agreedToTerms,
            activeColor: AppColors.actionBlue,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5.0),
            ),
            side: const BorderSide(
              color: Color(0xFF94A3B8),
              width: 1.5,
            ),
            onChanged: (val) {
              setState(() {
                _agreedToTerms = val ?? false;
                if (_agreedToTerms && _termsError != null) {
                  _termsError = null;
                }
              });
            },
          ),
        ),
        const SizedBox(width: 8.0),
        Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _agreedToTerms = !_agreedToTerms;
                if (_agreedToTerms && _termsError != null) {
                  _termsError = null;
                }
              });
            },
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'I agree to the ',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                GestureDetector(
                  onTap: _handleTermsLink,
                  child: const Text(
                    'Terms & Privacy Policy.',
                    style: TextStyle(
                      color: AppColors.actionBlue,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.actionBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Full-width primary gradient button to proceed.
  Widget _buildNextButton() {
    return Container(
      width: double.infinity,
      height: 52.0,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF397DBD),
            Color(0xFF28669E),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(999.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28669E).withValues(alpha: 0.35),
            blurRadius: 14.0,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('create_account_next_button'),
          onTap: _isSubmitting ? null : _handleNext,
          borderRadius: BorderRadius.circular(999.0),
          child: Center(
            child: _isSubmitting
                ? const SizedBox(
                    width: 22.0,
                    height: 22.0,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Next',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17.0,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                      ),
                      SizedBox(width: 8.0),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 20.0,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// Already have an account? Log In footer with side dividers where space permits.
  Widget _buildLoginFooter() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textContent = Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Already have an account? ',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 14.0,
                fontWeight: FontWeight.w500,
              ),
            ),
            GestureDetector(
              onTap: _handleLogin,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4.0),
                child: Text(
                  'Log In',
                  style: TextStyle(
                    color: AppColors.actionBlue,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.actionBlue,
                  ),
                ),
              ),
            ),
          ],
        );

        if (constraints.maxWidth < 500) {
          return Center(child: textContent);
        }

        return Row(
          children: [
            const Expanded(
              child: Divider(
                color: AppColors.border,
                thickness: 1.0,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: textContent,
            ),
            const Expanded(
              child: Divider(
                color: AppColors.border,
                thickness: 1.0,
              ),
            ),
          ],
        );
      },
    );
  }
}
