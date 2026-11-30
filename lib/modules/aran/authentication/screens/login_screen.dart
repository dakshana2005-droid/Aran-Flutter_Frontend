import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/validators.dart';
import '../../home/screens/aran_home_screen.dart';
import '../widgets/aran_logo.dart';
import '../widgets/guest_auth_button.dart';

/// Screen 02: Login Screen (Email / Phone with Password)
///
/// Features official ARAN branding with custom Tamil wordmark, segmented login method
/// selection, dual email/phone and password inputs, remember me, forgot password,
/// primary gradient Log In action, social provider options, and registration footer.
class LoginScreen extends StatefulWidget {
  final VoidCallback? onBackPressed;
  final VoidCallback? onPhoneOtpPressed;
  final VoidCallback? onForgotPasswordPressed;
  final VoidCallback? onRegisterPressed;
  final VoidCallback? onGuestPressed;
  final void Function(String identifier, String password, bool rememberMe)?
      onLoginSubmit;

  const LoginScreen({
    super.key,
    this.onBackPressed,
    this.onPhoneOtpPressed,
    this.onForgotPasswordPressed,
    this.onRegisterPressed,
    this.onGuestPressed,
    this.onLoginSubmit,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = false;
  int _selectedMethodIndex = 0; // 0: Email / Phone, 1: Phone OTP

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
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
      context.go(AppRoutes.welcome);
    }
  }

  void _handlePhoneOtp() {
    if (widget.onPhoneOtpPressed != null) {
      widget.onPhoneOtpPressed!();
      return;
    }
    try {
      context.push(AppRoutes.phoneLogin);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone OTP login is pending implementation.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleForgotPassword() {
    if (widget.onForgotPasswordPressed != null) {
      widget.onForgotPasswordPressed!();
      return;
    }
    try {
      context.push(AppRoutes.forgotPassword);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password recovery is pending implementation.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleRegister() {
    if (widget.onRegisterPressed != null) {
      widget.onRegisterPressed!();
      return;
    }
    try {
      context.push(AppRoutes.register);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration screen is pending implementation.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleLogin() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    if (widget.onLoginSubmit != null) {
      widget.onLoginSubmit!(
        _identifierController.text.trim(),
        _passwordController.text,
        _rememberMe,
      );
    }

    // Backend is not yet connected; clearly notify without simulating login
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Authentication service is not connected yet. Backend integration is pending.',
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _handleSocialLogin(String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$provider sign-in is pending backend integration.'),
        duration: const Duration(seconds: 2),
      ),
    );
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
                            'Log in to continue',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          // Login Method Selector (Rounded Segmented Control)
                          _buildMethodSelector(),

                          const SizedBox(height: AppSpacing.lg),

                          // Input Fields
                          _buildIdentifierField(),

                          const SizedBox(height: AppSpacing.md),

                          _buildPasswordField(),

                          const SizedBox(height: AppSpacing.sm),

                          // Remember Me & Forgot Password Row
                          _buildRememberAndForgotRow(),

                          const SizedBox(height: AppSpacing.lg),

                          // Primary Log In Action Button
                          _buildLoginButton(),

                          const SizedBox(height: AppSpacing.xl),

                          // Social Login Divider
                          _buildSocialDivider(),

                          const SizedBox(height: AppSpacing.md),

                          // Social Providers (Google & Apple)
                          _buildSocialButtons(),

                          const SizedBox(height: AppSpacing.md),

                          // Continue as Guest Button
                          GuestAuthButton(onTap: _handleGuest),

                          const SizedBox(height: AppSpacing.lg),

                          // Registration Footer
                          _buildRegistrationFooter(),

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
          // Selected by default: Email / Phone
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (_selectedMethodIndex != 0) {
                  setState(() => _selectedMethodIndex = 0);
                }
              },
              child: Container(
                height: double.infinity,
                decoration: BoxDecoration(
                  gradient: _selectedMethodIndex == 0
                      ? const LinearGradient(
                          colors: [
                            Color(0xFF397DBD),
                            Color(0xFF28669E),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(999.0),
                  boxShadow: _selectedMethodIndex == 0
                      ? [
                          BoxShadow(
                            color: const Color(0xFF28669E).withValues(alpha: 0.25),
                            blurRadius: 8.0,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'Email / Phone',
                  style: TextStyle(
                    color: _selectedMethodIndex == 0
                        ? Colors.white
                        : AppColors.darkNavy,
                    fontSize: 14.0,
                    fontWeight: _selectedMethodIndex == 0
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),

          // Unselected: Phone OTP (navigates to phone login flow)
          Expanded(
            child: GestureDetector(
              onTap: () {
                _handlePhoneOtp();
              },
              child: Container(
                height: double.infinity,
                decoration: BoxDecoration(
                  gradient: _selectedMethodIndex == 1
                      ? const LinearGradient(
                          colors: [
                            Color(0xFF397DBD),
                            Color(0xFF28669E),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(999.0),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Phone OTP',
                  style: TextStyle(
                    color: _selectedMethodIndex == 1
                        ? Colors.white
                        : AppColors.darkNavy,
                    fontSize: 14.0,
                    fontWeight: _selectedMethodIndex == 1
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// White, rounded, subtle-shadowed input field for Email or Phone.
  Widget _buildIdentifierField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A173B60),
            blurRadius: 10.0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: TextFormField(
        controller: _identifierController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        style: const TextStyle(
          color: AppColors.primaryText,
          fontSize: 15.0,
          fontWeight: FontWeight.w500,
        ),
        decoration: const InputDecoration(
          hintText: 'Email Address / Phone Number',
          hintStyle: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 14.5,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Icon(
            Icons.email_outlined,
            color: AppColors.secondaryText,
            size: 21,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 16.0,
          ),
        ),
        validator: AppValidators.emailOrPhone,
      ),
    );
  }

  /// White, rounded, subtle-shadowed password input field with visibility toggle.
  Widget _buildPasswordField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A173B60),
            blurRadius: 10.0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: TextFormField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _handleLogin(),
        style: const TextStyle(
          color: AppColors.primaryText,
          fontSize: 15.0,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: 'Password',
          hintStyle: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 14.5,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: const Icon(
            Icons.lock_outline_rounded,
            color: AppColors.secondaryText,
            size: 21,
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppColors.secondaryText,
              size: 21,
            ),
            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
            onPressed: () {
              setState(() => _obscurePassword = !_obscurePassword);
            },
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 16.0,
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your password';
          }
          if (value.length < 6) {
            return 'Password must be at least 6 characters';
          }
          return null;
        },
      ),
    );
  }

  /// Row with Remember Me checkbox on left and Forgot Password? link on right.
  Widget _buildRememberAndForgotRow() {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: AppSpacing.xs,
        children: [
          // Working Remember Me checkbox
          InkWell(
            borderRadius: BorderRadius.circular(8.0),
            onTap: () {
              setState(() => _rememberMe = !_rememberMe);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _rememberMe,
                      onChanged: (val) {
                        setState(() => _rememberMe = val ?? false);
                      },
                      activeColor: AppColors.actionBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5.0),
                      ),
                      side: const BorderSide(
                        color: AppColors.border,
                        width: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  const Text(
                    'Remember me',
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Forgot Password? text link
          InkWell(
            borderRadius: BorderRadius.circular(6.0),
            onTap: _handleForgotPassword,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
              child: Text(
                'Forgot Password?',
                style: TextStyle(
                  color: AppColors.actionBlue,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Primary pill button: "Log In →" with vertical gradient and subtle shadow.
  Widget _buildLoginButton() {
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
          onTap: _handleLogin,
          borderRadius: BorderRadius.circular(999.0),
          child: const Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Log In',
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
          child: _buildSocialButton(
            label: 'Google',
            iconAsset: AppAssets.loginGoogleIcon,
            onTap: () => _handleSocialLogin('Google'),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _buildSocialButton(
            label: 'Apple',
            iconAsset: AppAssets.loginAppleIcon,
            onTap: () => _handleSocialLogin('Apple'),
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
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Registration footer navigating to AppRoutes.register.
  Widget _buildRegistrationFooter() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          "Don't have an account? ",
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        GestureDetector(
          onTap: _handleRegister,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4.0),
            child: Text(
              'Register',
              style: TextStyle(
                color: AppColors.actionBlue,
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
