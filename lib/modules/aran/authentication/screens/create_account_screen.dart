import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/validators.dart';
import '../models/registration_draft.dart';
import '../widgets/aran_logo.dart';

/// Screen 05: Create Your Account Screen (Step 1 — Details)
///
/// Implements Step 1 of the multi-step user registration flow for ARAN.
/// Features ARAN branding with custom Tamil wordmark, a 3-step progress
/// indicator (Details -> Role -> Verify), five styled form input fields
/// (Full Name, Phone Number, Optional Email, Password, Confirm Password),
/// Terms & Privacy Policy checkbox, primary Next action button, and Log In footer.
class CreateAccountScreen extends StatefulWidget {
  final VoidCallback? onBackPressed;
  final VoidCallback? onLoginPressed;
  final void Function(RegistrationDraft draft)? onNext;
  final RegistrationDraft? initialDraft;

  const CreateAccountScreen({
    super.key,
    this.onBackPressed,
    this.onLoginPressed,
    this.onNext,
    this.initialDraft,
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

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDraft;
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
    _nameFocus.removeListener(_onFocusChange);
    _phoneFocus.removeListener(_onFocusChange);
    _emailFocus.removeListener(_onFocusChange);
    _passwordFocus.removeListener(_onFocusChange);
    _confirmPasswordFocus.removeListener(_onFocusChange);

    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _nameFocus.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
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
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Terms & Privacy Policy content is pending official approval.',
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handleNext() {
    final isFormValid = _formKey.currentState?.validate() ?? false;

    setState(() {
      _hasNameError = AppValidators.name(_nameController.text) != null;
      _hasPhoneError = AppValidators.phone(_phoneController.text) != null;
      _hasEmailError = _emailController.text.trim().isNotEmpty &&
          AppValidators.email(_emailController.text) != null;
      _hasPasswordError =
          AppValidators.password(_passwordController.text) != null;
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

    if (!isFormValid || !_agreedToTerms) {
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
    );

    if (widget.onNext != null) {
      widget.onNext!(draft);
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push(AppRoutes.registrationOtp, extra: draft);
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Registration draft saved in memory. SMS verification is pending backend integration.',
        ),
        duration: Duration(seconds: 3),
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

                          // Horizontal 3-Step Progress Indicator
                          _buildProgressIndicator(),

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

  /// Horizontal 3-Step Progress Indicator matching reference.
  /// Step 1: Details (Active)
  /// Step 2: Role (Inactive)
  /// Step 3: Verify (Inactive)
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

          // Connector line 1
          Expanded(
            child: Container(
              height: 2.0,
              margin: const EdgeInsets.only(bottom: 18.0),
              color: const Color(0xFFD4DFEB),
            ),
          ),

          // Step 2: Role (Inactive)
          _buildStepItem(
            stepNumber: '2',
            label: 'Role',
            isActive: false,
          ),

          // Connector line 2
          Expanded(
            child: Container(
              height: 2.0,
              margin: const EdgeInsets.only(bottom: 18.0),
              color: const Color(0xFFD4DFEB),
            ),
          ),

          // Step 3: Verify (Inactive)
          _buildStepItem(
            stepNumber: '3',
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

  Widget _buildFieldContainer({
    required Widget child,
    bool isFocused = false,
    bool hasError = false,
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

    return Container(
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
  }

  /// Full Name field with person icon and separator.
  Widget _buildNameField() {
    return _buildFieldContainer(
      isFocused: _nameFocus.hasFocus,
      hasError: _hasNameError,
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
              validator: AppValidators.name,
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
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d\s\-]')),
              ],
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 15.0,
                fontWeight: FontWeight.w500,
              ),
              decoration: const InputDecoration(
                hintText: '71 234 5678',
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
              validator: AppValidators.phone,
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

  /// Email field (Optional) with envelope icon and separator.
  Widget _buildEmailField() {
    return _buildFieldContainer(
      isFocused: _emailFocus.hasFocus,
      hasError: _hasEmailError,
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
                hintText: 'Email Address (Optional)',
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
              validator: (val) {
                if (val == null || val.trim().isEmpty) return null;
                return AppValidators.email(val);
              },
              onChanged: (val) {
                if (_hasEmailError) {
                  setState(() {
                    _hasEmailError = val.trim().isNotEmpty &&
                        AppValidators.email(val) != null;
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
              validator: AppValidators.password,
              onChanged: (val) {
                if (_hasPasswordError) {
                  setState(() {
                    _hasPasswordError = AppValidators.password(val) != null;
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
            tooltip:
                _obscurePassword ? 'Show Password' : 'Hide Password',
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
              validator: (val) => AppValidators.confirmPassword(
                val,
                _passwordController.text,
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

  /// Full-width primary gradient button to proceed to Step 2.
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
          onTap: _handleNext,
          borderRadius: BorderRadius.circular(999.0),
          child: const Center(
            child: Row(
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
