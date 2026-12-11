import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/validators.dart';
import '../../home/screens/aran_home_screen.dart';
import '../controllers/login_controller.dart';
import '../controllers/login_state.dart';
import '../services/social_credential_source.dart';
import '../widgets/google_web_sign_in_button.dart';
import '../services/social_sign_in_flow.dart';
import '../widgets/field_error_text.dart';
import '../widgets/aran_logo.dart';
import '../widgets/guest_auth_button.dart';

/// Screen 02: Login Screen (Email & Password Authentication)
///
/// Features official ARAN branding with custom Tamil wordmark, Welcome Back! heading,
/// email and password inputs, primary gradient Log In action, Google and Apple
/// social options, and Continue as Guest entry point.
class LoginScreen extends StatefulWidget {
  final VoidCallback? onBackPressed;
  final VoidCallback? onPhoneOtpPressed;
  final VoidCallback? onForgotPasswordPressed;
  final VoidCallback? onRegisterPressed;
  final VoidCallback? onGuestPressed;
  final void Function(String identifier, String password, bool rememberMe)?
  onLoginSubmit;
  final LoginController? controller;

  const LoginScreen({
    super.key,
    this.onBackPressed,
    this.onPhoneOtpPressed,
    this.onForgotPasswordPressed,
    this.onRegisterPressed,
    this.onGuestPressed,
    this.onLoginSubmit,
    this.controller,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isSubmitting = false;

  /// Inline errors shown below each input box (validation or server replies).
  String? _emailError;
  String? _passwordError;
  ProviderSubscription<LoginController>? _controllerSub;

  @override
  void dispose() {
    _controllerSub?.close();
    _emailController.dispose();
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

  LoginController? _resolveController() {
    if (widget.controller != null) {
      return widget.controller;
    }
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      _controllerSub ??= container.listen(loginControllerProvider, (_, _) {});
      return _controllerSub!.read();
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleLogin() async {
    if (_isSubmitting) return;
    final emailError = AppValidators.email(_emailController.text);
    final passwordError = _passwordController.text.isEmpty
        ? 'Please enter your password'
        : null;
    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
    });
    if (emailError != null || passwordError != null) return;

    final trimmedEmail = _emailController.text.trim();
    if (widget.onLoginSubmit != null) {
      widget.onLoginSubmit!(trimmedEmail, _passwordController.text, false);
      return;
    }

    final controller = _resolveController();
    if (controller == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentication service is currently unavailable.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final ok = await controller.login(
      email: trimmedEmail,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      _passwordController.clear();
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        // The screen can also run independently of the application scope.
      }
      final providerFlow = container?.read(providerRegistrationFlowProvider);
      if (container != null &&
          providerFlow != null &&
          providerFlow.matchesEmail(trimmedEmail)) {
        setState(() => _isSubmitting = true);
        try {
          await providerFlow.submit(
            container.read(roleApplicationApiRepositoryProvider),
          );
          if (!mounted) return;
          setState(() => _isSubmitting = false);
          context.go(AppRoutes.verificationPending, extra: true);
          return;
        } on AppException catch (e) {
          if (!mounted) return;
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  '${e.message} Your information is still available.',
                ),
                duration: const Duration(seconds: 4),
              ),
            );
          return;
        } on StateError catch (e) {
          if (!mounted) return;
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  '${e.message} Your information is still available.',
                ),
                duration: const Duration(seconds: 4),
              ),
            );
          return;
        } catch (_) {
          if (!mounted) return;
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  'Application could not be submitted. Your information is still available.',
                ),
                duration: Duration(seconds: 4),
              ),
            );
          return;
        }
      }
      providerFlow?.clear();
      if (container != null) {
        try {
          final status = await container
              .read(roleApplicationApiRepositoryProvider)
              .getProviderStatus();
          if (!mounted) return;
          if (status.applicationId != null &&
              !status.providerAccessEnabled &&
              (status.applicationStatus == 'Pending' ||
                  status.applicationStatus == 'Approved')) {
            context.go(AppRoutes.verificationPending, extra: true);
            return;
          }
        } catch (_) {
          // A status lookup failure does not grant provider access.
        }
      }
      if (!mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        context.go(AppRoutes.aranHome);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const AranHomeScreen()),
        );
      }
      return;
    }

    final errorMessage =
        controller.state.errorMessage ??
        'Login could not be completed. Please try again.';

    // Wrong email/password or a rejected field: show it under the boxes.
    // Only connection/server problems (not caused by a field) use a snackbar.
    switch (controller.state.status) {
      case LoginStatus.authenticationFailure:
        setState(() {
          _emailError = '';
          _passwordError = errorMessage;
        });
        return;
      case LoginStatus.validationFailure:
        setState(() => _emailError = errorMessage);
        return;
      default:
        break;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(errorMessage),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _handleSocialLogin(String provider) {
    final selected = SocialSignInProvider.values.firstWhere(
      (item) => item.label == provider,
    );
    signInWithSocialProvider(context, selected);
  }

  Future<void> _handleGuest() async {
    if (widget.onGuestPressed != null) {
      widget.onGuestPressed!();
      return;
    }
    var accepted = false;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Guest Access Agreement'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Guest access permits up to three eligible successful non-emergency requests. '
                  'Emergency SOS and essential humanitarian assistance remain free and available. '
                  'GPS location is collected only with permission for approved purposes. '
                  'Registration or login is required after the guest allowance is exhausted.',
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: accepted,
                  onChanged: (value) => setDialogState(() {
                    accepted = value == true;
                  }),
                  title: const Text('I accept the guest access conditions'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: accepted
                  ? () => Navigator.of(dialogContext).pop(true)
                  : null,
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final session = await container
          .read(guestSessionCoordinatorProvider)
          .ensureSession();
      if (!mounted) return;
      if (session == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Guest access could not be activated. Please try again. Emergency SOS remains available.',
            ),
          ),
        );
        return;
      }
      container.read(authSessionServiceProvider).enterGuestMode();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Guest access could not be activated. Emergency SOS remains available.',
          ),
        ),
      );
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

  void _handleRegister() {
    if (widget.onRegisterPressed != null) {
      widget.onRegisterPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.register);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration route unavailable')),
      );
    }
  }

  void _handleForgotPassword() {
    if (widget.onForgotPasswordPressed != null) {
      widget.onForgotPasswordPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.forgotPassword);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password recovery flow is pending backend integration.',
          ),
          duration: Duration(seconds: 2),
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

                          // 1. Back button
                          Align(
                            alignment: Alignment.topLeft,
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.border.withValues(
                                    alpha: 0.8,
                                  ),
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

                          // 2. ARAN emblem
                          const AranLogo(
                            height: 72.0,
                            fit: BoxFit.contain,
                            semanticLabel: 'ARAN Logo',
                          ),

                          const SizedBox(height: 4.0),

                          // 3. Tamil wordmark
                          Image.asset(
                            AppAssets.aranTamilWordmark,
                            width: 130.0,
                            fit: BoxFit.contain,
                            semanticLabel: 'அரண்',
                          ),

                          const SizedBox(height: AppSpacing.md),

                          // 4. Welcome Back! heading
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

                          // 5. Login with your email address subtitle
                          const Text(
                            'Login with your email address',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          // 6. Email Address input
                          _buildEmailField(),

                          const SizedBox(height: AppSpacing.md),

                          // 7. Password input
                          _buildPasswordField(),

                          const SizedBox(height: 10.0),

                          // 7b. Right-aligned Forgot Password? link
                          _buildForgotPasswordLink(),

                          const SizedBox(height: 18.0),

                          // 8. Log In button
                          _buildLoginButton(),

                          const SizedBox(height: AppSpacing.xl),

                          // 9. "or continue with" divider
                          _buildSocialDivider(),

                          const SizedBox(height: AppSpacing.md),

                          // 10. Google and Apple buttons in one row
                          _buildSocialButtons(),

                          const SizedBox(height: AppSpacing.md),

                          // 11. Full-width Continue as Guest button
                          GuestAuthButton(onTap: _handleGuest),

                          const SizedBox(height: AppSpacing.lg),

                          // 12. Registration footer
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

  /// White, rounded, subtle-shadowed input field for Email Address.
  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildEmailBox(),
        FieldErrorText(
          _emailError,
          fieldKey: const Key('login_email_error'),
        ),
      ],
    );
  }

  Widget _buildEmailBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: _emailError != null ? AppColors.error : AppColors.border,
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
      child: TextFormField(
        key: const Key('login_email_field'),
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        style: const TextStyle(
          color: AppColors.primaryText,
          fontSize: 15.0,
          fontWeight: FontWeight.w500,
        ),
        decoration: const InputDecoration(
          hintText: 'Enter Email Address',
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
        onChanged: (_) {
          if (_emailError == null) return;
          setState(() {
            // Wrong-credentials marks both boxes; editing either clears both.
            if (_emailError == '') _passwordError = null;
            _emailError = null;
          });
        },
      ),
    );
  }

  /// White, rounded, subtle-shadowed password input field with visibility toggle.
  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildPasswordBox(),
        FieldErrorText(
          _passwordError,
          fieldKey: const Key('login_password_error'),
        ),
      ],
    );
  }

  Widget _buildPasswordBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: _passwordError != null ? AppColors.error : AppColors.border,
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
      child: TextFormField(
        key: const Key('login_password_field'),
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
          hintText: 'Enter Password',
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
        onChanged: (_) {
          // A wrong-credentials error marks both boxes; editing clears both.
          if (_passwordError != null || _emailError == '') {
            setState(() {
              _passwordError = null;
              if (_emailError == '') _emailError = null;
            });
          }
        },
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
          colors: [Color(0xFF397DBD), Color(0xFF28669E)],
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
          key: const Key('login_submit_button'),
          onTap: _isSubmitting ? null : _handleLogin,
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

  /// Horizontal divider reading "or continue with".
  Widget _buildSocialDivider() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1.0,
            color: AppColors.border.withValues(alpha: 0.8),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.0),
          child: Text(
            'or continue with',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1.0,
            color: AppColors.border.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  /// Side-by-side Google and Apple login buttons.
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

  Widget _buildForgotPasswordLink() {
    return Align(
      alignment: Alignment.centerRight,
      child: Semantics(
        button: true,
        label: 'Forgot Password?',
        child: InkWell(
          key: const Key('login_forgot_password_link'),
          borderRadius: BorderRadius.circular(6.0),
          onTap: _handleForgotPassword,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 6.0),
            child: Text(
              'Forgot Password?',
              style: TextStyle(
                color: AppColors.actionBlue,
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegistrationFooter() {
    return Center(
      child: Wrap(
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
          Semantics(
            button: true,
            label: 'Register',
            child: InkWell(
              key: const Key('login_register_link'),
              onTap: _handleRegister,
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  'Register',
                  style: TextStyle(
                    color: AppColors.actionBlue,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
