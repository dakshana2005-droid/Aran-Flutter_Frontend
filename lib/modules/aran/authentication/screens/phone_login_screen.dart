import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../home/screens/aran_home_screen.dart';
import '../services/social_credential_source.dart';
import '../widgets/google_web_sign_in_button.dart';
import '../services/social_sign_in_flow.dart';
import '../widgets/aran_logo.dart';
import '../widgets/field_error_text.dart';
import '../widgets/guest_auth_button.dart';

/// Screen 03: Phone OTP Login Screen
///
/// Implements the Phone OTP authentication flow for ARAN, matching the official design.
/// Features ARAN branding with custom Tamil wordmark, segmented control defaulting to Phone OTP,
/// Sri Lankan mobile number input with +94 country selector, natural-wrapping OTP info notice,
/// primary Send OTP button, and Google/Apple social sign-in options.
class PhoneLoginScreen extends StatefulWidget {
  final String? initialPhoneNumber;
  final VoidCallback? onBackPressed;
  final VoidCallback? onEmailPhonePressed;
  final VoidCallback? onGuestPressed;
  final void Function(String normalizedPhoneNumber)? onSendOtp;
  final void Function(String provider)? onSocialLogin;

  const PhoneLoginScreen({
    super.key,
    this.initialPhoneNumber,
    this.onBackPressed,
    this.onEmailPhonePressed,
    this.onGuestPressed,
    this.onSendOtp,
    this.onSocialLogin,
  });

  /// Normalizes a Sri Lankan phone number to +947XXXXXXXX format.
  ///
  /// Examples:
  /// - `0771234567` -> `+94771234567`
  /// - `771234567` -> `+94771234567`
  /// - `+94771234567` -> `+94771234567`
  /// - `94771234567` -> `+94771234567`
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
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _formKey = GlobalKey<FormState>();

  /// Inline error shown below the phone number box.
  String? _phoneError;

  static String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your phone number';
    }
    final normalized = PhoneLoginScreen.normalizePhoneNumber(value);
    if (!RegExp(r'^\+947[0-9]{8}$').hasMatch(normalized)) {
      return 'Please enter a valid 9 or 10-digit mobile number';
    }
    return null;
  }
  final _phoneController = TextEditingController();
  String _selectedCountryCode = '+94';

  @override
  void initState() {
    super.initState();
    if (widget.initialPhoneNumber != null &&
        widget.initialPhoneNumber!.isNotEmpty) {
      String raw = widget.initialPhoneNumber!;
      if (raw.startsWith('+94')) {
        raw = raw.substring(3);
      }
      _phoneController.text = raw;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  void _handleEmailPhone() {
    if (widget.onEmailPhonePressed != null) {
      widget.onEmailPhonePressed!();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  void _handleSendOtp() {
    final phoneError = _validatePhone(_phoneController.text);
    setState(() => _phoneError = phoneError);
    if (phoneError != null) return;

    final normalized =
        PhoneLoginScreen.normalizePhoneNumber(_phoneController.text);

    if (widget.onSendOtp != null) {
      widget.onSendOtp!(normalized);
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push(
        AppRoutes.otpVerification,
        extra: normalized,
      );
    }

    // Backend is not connected yet; clearly notify without simulating fake OTP or SMS
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'OTP service integration is pending. No SMS was sent.',
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _handleSocialLogin(String provider) {
    if (widget.onSocialLogin != null) {
      widget.onSocialLogin!(provider);
      return;
    }
    final selected = SocialSignInProvider.values.firstWhere(
      (item) => item.label == provider,
    );
    signInWithSocialProvider(context, selected);
  }

  void _handleGuest() {
    if (widget.onGuestPressed != null) {
      widget.onGuestPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('${AppRoutes.aranHome}?guest=true');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const AranHomeScreen(isGuest: true),
        ),
      );
    }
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

                          // Header: Circular Back Button aligned top-left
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

                          // Official ARAN Emblem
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
                            'Welcome Back!',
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
                            'Login with your phone number',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          // Mode Selector (Rounded Segmented Control)
                          _buildMethodSelector(),

                          const SizedBox(height: AppSpacing.lg),

                          // Phone Number Input Container
                          _buildPhoneNumberField(),

                          const SizedBox(height: AppSpacing.md),

                          // OTP Info Message
                          _buildOtpInfoNotice(),

                          const SizedBox(height: AppSpacing.lg),

                          // Primary Send OTP Action Button
                          _buildSendOtpButton(),

                          const SizedBox(height: AppSpacing.xl),

                          // Social Login Divider
                          _buildSocialDivider(),

                          const SizedBox(height: AppSpacing.md),

                          // Social Providers (Google & Apple)
                          _buildSocialButtons(),

                          const SizedBox(height: AppSpacing.md),

                          // Continue as Guest Button
                          GuestAuthButton(onTap: _handleGuest),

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

  /// Rounded segmented control switching between "Email / Phone" and "Phone OTP".
  /// On Screen 03, "Phone OTP" is selected by default.
  Widget _buildMethodSelector() {
    return Container(
      height: 48.0,
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF1F8),
        borderRadius: BorderRadius.circular(999.0),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.6),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          // Inactive tab: Email / Phone
          Expanded(
            child: GestureDetector(
              onTap: _handleEmailPhone,
              child: Container(
                height: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999.0),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Email / Phone',
                  style: TextStyle(
                    color: AppColors.darkNavy,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),

          // Active tab: Phone OTP
          Expanded(
            child: Container(
              height: double.infinity,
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
                    color: const Color(0xFF28669E).withValues(alpha: 0.25),
                    blurRadius: 8.0,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text(
                'Phone OTP',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Phone number input container with Sri Lanka flag, +94 country code,
  /// vertical separator, and editable mobile number field.
  Widget _buildPhoneNumberField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildPhoneNumberBox(),
        FieldErrorText(
          _phoneError,
          fieldKey: const Key('phone_login_phone_error'),
        ),
      ],
    );
  }

  Widget _buildPhoneNumberBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: _phoneError != null ? AppColors.error : AppColors.border,
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A173B60),
            blurRadius: 10.0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 4.0,
      ),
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2.0),
                      child: Image.asset(
                        AppAssets.sriLankaFlag,
                        width: 24,
                        height: 16,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Sri Lanka (+94)',
                      style: TextStyle(
                        color: AppColors.primaryText,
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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3.0),
                    child: Image.asset(
                      AppAssets.sriLankaFlag,
                      width: 26.0,
                      height: 18.0,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Text(
                    _selectedCountryCode,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2.0),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.secondaryText,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8.0),

          // Vertical Separator
          Container(
            width: 1.2,
            height: 28.0,
            color: AppColors.border,
          ),

          const SizedBox(width: 10.0),

          // Editable Mobile Number Field
          Expanded(
            child: TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleSendOtp(),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-]')),
              ],
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 15.0,
                fontWeight: FontWeight.w500,
              ),
              decoration: const InputDecoration(
                hintText: 'Enter Phone Number',
                hintStyle: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 15.0,
                  fontWeight: FontWeight.normal,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 14.0),
              ),
              onChanged: (_) {
                if (_phoneError != null) setState(() => _phoneError = null);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Informational notice regarding SMS OTP delivery.
  Widget _buildOtpInfoNotice() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.info_outline_rounded,
          size: 20.0,
          color: AppColors.actionBlue,
        ),
        SizedBox(width: 8.0),
        Expanded(
          child: Text(
            "We'll send a One-Time Password (OTP) to your mobile number by SMS.",
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13.5,
              fontWeight: FontWeight.normal,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  /// Primary pill button: "Send OTP →" with vertical gradient and subtle shadow.
  Widget _buildSendOtpButton() {
    return Container(
      width: double.infinity,
      height: 54.0,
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
          onTap: _handleSendOtp,
          borderRadius: BorderRadius.circular(999.0),
          child: const Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Send OTP',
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

  /// Horizontal divider with centered "or continue with" label.
  Widget _buildSocialDivider() {
    return const Row(
      children: [
        Expanded(
          child: Divider(
            color: AppColors.border,
            thickness: 1.0,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            'or continue with',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: AppColors.border,
            thickness: 1.0,
          ),
        ),
      ],
    );
  }

  /// Social sign-in options for Google and Apple only.
  Widget _buildSocialButtons() {
    return Row(
      children: [
        Expanded(
          // Web: Google's official "Sign in with Google" button (ID token).
          child: kIsWeb && PlatformSocialCredentialSource.isGoogleConfigured
              ? const GoogleWebSignInButton()
              : _buildSocialButton(
                  label: 'Google',
                  iconAsset: AppAssets.loginGoogleIcon,
                  onTap: () => _handleSocialLogin('Google'),
                ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _buildSocialButton(
            label: 'Facebook',
            iconAsset: AppAssets.loginFacebookIcon,
            onTap: () => _handleSocialLogin('Facebook'),
          ),
        ),
      ],
    );
  }

  Widget _buildSocialButton({
    required String label,
    required String iconAsset,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 50.0,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08173B60),
            blurRadius: 8.0,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                iconAsset,
                width: 20.0,
                height: 20.0,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8.0),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
