import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../nearfix/providers/models/transport_fee_model.dart';
import '../../../nearfix/providers/repositories/transport_fee_repository.dart';
import '../../authentication/models/registration_draft.dart';
import '../models/provider_profile_draft.dart';

/// Screen 09: Complete Your Service Provider Profile Screen
///
/// Implements the provider onboarding screen for registered NearFix providers.
///
/// Features:
/// - Reusable authentication background (curves, wave, and bottom-right gear).
/// - Top-left circular back button with soft shadow.
/// - ARAN emblem (72px) and Tamil-only wordmark (strictly no English ARAN text).
/// - Centered main heading: "Complete Your\nService Provider Profile".
/// - Centered supporting description: "Add your service details so customers can find and book you easily."
/// - Explicitly excludes any registration progress indicator (no steps, no circles, no connector lines).
/// - Section 1: Offered Services * (multi-select grid with 7 options, custom active/inactive states).
/// - Section 2: Years of Experience * (dropdown with single border, accessible chevron).
/// - Section 3: Transport Fee (LKR) * (numeric input with LKR pill badge and single border).
/// - Section 4: Service Area (Optional) (25 administrative districts dropdown with single border).
/// - Section 5: About You * (multiline description with 300-character limit and dynamic counter).
/// - Single-border styling on all form fields (no double borders).
/// - Bottom horizontal action buttons: Back (40%) and Continue (60%) with primary gradient.
/// - Form validation and duplicate submission protection.
/// - Safe Customer access restriction against unauthorized direct entry.
/// - Truthful feedback for pending backend verification.
class ServiceProviderProfileScreen extends StatefulWidget {
  final RegistrationDraft? registrationDraft;
  final ProviderProfileDraft? initialDraft;
  final VoidCallback? onBackPressed;
  final ValueChanged<ProviderProfileDraft>? onContinue;
  final bool isDebugPreview;

  const ServiceProviderProfileScreen({
    super.key,
    this.registrationDraft,
    this.initialDraft,
    this.onBackPressed,
    this.onContinue,
    this.isDebugPreview = false,
  });

  @override
  State<ServiceProviderProfileScreen> createState() =>
      _ServiceProviderProfileScreenState();
}

class _ServiceProviderProfileScreenState
    extends State<ServiceProviderProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late Set<String> _selectedServices;
  String? _selectedExperience;
  late final TextEditingController _feeController;
  late final FocusNode _feeFocusNode;
  String? _selectedServiceArea;
  late final TextEditingController _aboutController;
  late final FocusNode _aboutFocusNode;

  String? _servicesError;
  String? _experienceError;
  String? _feeError;
  String? _aboutError;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final init = widget.initialDraft;
    _selectedServices = init?.selectedServices != null
        ? Set<String>.from(init!.selectedServices)
        : <String>{};
    _selectedExperience = init?.experienceYears;

    final initialFeeStr = init?.transportFee != null
        ? (init!.transportFee! % 1 == 0
            ? init.transportFee!.toInt().toString()
            : init.transportFee!.toString())
        : '';
    _feeController = TextEditingController(text: initialFeeStr);
    _feeFocusNode = FocusNode()..addListener(() => setState(() {}));

    _selectedServiceArea = init?.serviceArea;
    _aboutController = TextEditingController(text: init?.aboutYou ?? '')
      ..addListener(() => setState(() {}));
    _aboutFocusNode = FocusNode()..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _feeController.dispose();
    _feeFocusNode.dispose();
    _aboutController.dispose();
    _aboutFocusNode.dispose();
    super.dispose();
  }

  bool get _isCustomerRestricted {
    if (widget.isDebugPreview) return false;
    return widget.registrationDraft?.role == RegistrationRole.customer;
  }

  IconData _getServiceIcon(String id) {
    switch (id) {
      case 'electrical':
        return Icons.bolt_rounded;
      case 'plumbing':
        return Icons.plumbing_rounded;
      case 'appliance_repair':
        return Icons.local_laundry_service_outlined;
      case 'home_repairs':
        return Icons.home_repair_service_outlined;
      case 'cleaning':
        return Icons.cleaning_services_rounded;
      case 'carpentry':
        return Icons.handyman_rounded;
      case 'painting':
        return Icons.format_paint_rounded;
      default:
        return Icons.build_rounded;
    }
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
        context.go(
          AppRoutes.roleSelection,
          extra: widget.registrationDraft,
        );
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  bool _validateForm() {
    bool isValid = true;

    // 1. Offered Services validation (at least one required)
    if (_selectedServices.isEmpty) {
      setState(() {
        _servicesError = 'Please select at least one offered service.';
      });
      isValid = false;
    } else {
      setState(() {
        _servicesError = null;
      });
    }

    // 2. Experience validation (required)
    if (_selectedExperience == null || _selectedExperience!.trim().isEmpty) {
      setState(() {
        _experienceError = 'Please select your years of experience.';
      });
      isValid = false;
    } else {
      setState(() {
        _experienceError = null;
      });
    }

    // 3. Transport fee validation (required, non-negative number, allows 0)
    final feeRaw = _feeController.text.trim();
    if (feeRaw.isEmpty) {
      setState(() {
        _feeError = 'Please enter a transport fee (enter 0 for free transport).';
      });
      isValid = false;
    } else {
      final parsed = double.tryParse(feeRaw);
      if (parsed == null || parsed < 0.0 || parsed.isNaN || parsed.isInfinite) {
        setState(() {
          _feeError = 'Please enter a valid non-negative transport amount.';
        });
        isValid = false;
      } else {
        setState(() {
          _feeError = null;
        });
      }
    }

    // 4. About you validation (required, non-whitespace, max 300 unicode chars)
    final aboutRaw = _aboutController.text.trim();
    if (aboutRaw.isEmpty) {
      setState(() {
        _aboutError = 'Please describe your skills and experience.';
      });
      isValid = false;
    } else if (aboutRaw.characters.length > 300) {
      setState(() {
        _aboutError = 'Description cannot exceed 300 characters.';
      });
      isValid = false;
    } else {
      setState(() {
        _aboutError = null;
      });
    }

    return isValid;
  }

  Future<void> _handleContinue() async {
    if (_isSubmitting) return;

    if (!_validateForm()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final feeAmount = double.parse(_feeController.text.trim());
    final draft = ProviderProfileDraft(
      selectedServices: Set<String>.from(_selectedServices),
      experienceYears: _selectedExperience,
      transportFee: feeAmount,
      serviceArea: _selectedServiceArea,
      aboutYou: _aboutController.text.trim(),
      registrationDraft: widget.registrationDraft?.sanitized(),
    );

    // Synchronize provisional transport fee settings with repository
    try {
      await TransportFeeRepository.instance.saveSettings(
        TransportFeeSettings(
          providerId: 'provisional_new_provider',
          feeType:
              feeAmount == 0.0 ? TransportFeeType.free : TransportFeeType.fixed,
          fixedFee: feeAmount,
        ),
      );
    } catch (_) {}

    if (widget.onContinue != null) {
      widget.onContinue!(draft);
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
      return;
    }

    // Default flow: Navigate to Screen 08 (Account Created Successfully)
    if (mounted) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        context.push(
          AppRoutes.accountSuccess,
          extra: widget.registrationDraft,
        );
      } else {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Provider profile details submitted. Proceeding to Account Success...',
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }

      setState(() {
        _isSubmitting = false;
      });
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
                // 1. Reusable background asset with curves and decorative gear
                Positioned.fill(
                  child: Image.asset(
                    AppAssets.loginBackground,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    excludeFromSemantics: true,
                  ),
                ),

                // 2. Interactive scrollable content
                SafeArea(
                  child: _isCustomerRestricted
                      ? _buildCustomerRestrictedView()
                      : _buildMainForm(),
                ),

                // 3. Top-left circular back button
                Positioned(
                  top: 8,
                  left: 16,
                  child: SafeArea(
                    child: _buildCircularBackButton(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCircularBackButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('provider_profile_top_back_button'),
        onTap: _handleBack,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Color(0x18173B60),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          child: const Center(
            child: Icon(
              Icons.arrow_back_rounded,
              color: AppColors.darkNavy,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerRestrictedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 48,
                  color: AppColors.error,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Service Provider Access Only',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'This profile completion screen is specifically for service provider accounts. Your registered profile role is Customer.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.secondaryText,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _handleBack,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.actionBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    child: const Text('Return to Home'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 48),

            // Debug preview banner when in preview mode
            if (widget.isDebugPreview) ...[
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3F2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFECDCA),
                      width: 1,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: Color(0xFFB42318),
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'UI Preview — Provider Onboarding',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB42318),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ARAN Gear-and-Hands Emblem
            Center(
              child: Image.asset(
                AppAssets.logo,
                height: 72,
                fit: BoxFit.contain,
                semanticLabel: 'ARAN Emblem',
              ),
            ),
            const SizedBox(height: 8),

            // Custom Tamil அரண் Wordmark (strictly no English ARAN underneath)
            Center(
              child: Image.asset(
                AppAssets.aranTamilWordmark,
                width: 130,
                fit: BoxFit.contain,
                semanticLabel: 'அரண் Wordmark',
              ),
            ),
            const SizedBox(height: 16),

            // Main heading
            const Text(
              'Complete Your\nService Provider Profile',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
                color: AppColors.darkNavy,
                height: 1.2,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),

            // Supporting description
            const Text(
              'Add your service details so customers can find and book you easily.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.secondaryText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),

            // Section 1: Offered Services *
            _buildOfferedServicesSection(),
            const SizedBox(height: 20),

            // Section 2: Years of Experience *
            _buildExperienceSection(),
            const SizedBox(height: 20),

            // Section 3: Transport Fee (LKR) *
            _buildTransportFeeSection(),
            const SizedBox(height: 20),

            // Section 4: Service Area (Optional)
            _buildServiceAreaSection(),
            const SizedBox(height: 20),

            // Section 5: About You *
            _buildAboutYouSection(),
            const SizedBox(height: 28),

            // Bottom Action Buttons: Back (40%) and Continue (60%)
            _buildBottomButtons(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Section 1: Offered Services *
  // ---------------------------------------------------------------------------
  Widget _buildOfferedServicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          children: [
            _buildSectionIcon(Icons.build_rounded),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  text: 'Offered Services ',
                  style: TextStyle(
                    fontSize: 16,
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
        const Text(
          'Select all the services you provide.',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 12),

        // Responsive Two-Column Services Grid
        LayoutBuilder(
          builder: (context, constraints) {
            final isVeryNarrow = constraints.maxWidth < 320;
            final columnCount = isVeryNarrow ? 1 : 2;
            const spacing = 10.0;
            final itemWidth = columnCount == 1
                ? constraints.maxWidth
                : (constraints.maxWidth - spacing) / 2;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: ProviderServiceCatalog.options.map((option) {
                final isSelected = _selectedServices.contains(option.id);
                return SizedBox(
                  width: itemWidth,
                  child: _buildServiceCard(option, isSelected),
                );
              }).toList(),
            );
          },
        ),

        if (_servicesError != null) ...[
          const SizedBox(height: 6),
          Text(
            _servicesError!,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildServiceCard(ProviderServiceOption option, bool isSelected) {
    return Semantics(
      selected: isSelected,
      button: true,
      label: option.title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedServices.remove(option.id);
              } else {
                _selectedServices.add(option.id);
                _servicesError = null;
              }
            });
          },
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFFFF9F0) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? AppColors.orange : AppColors.border,
                width: isSelected ? 1.5 : 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A173B60),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  _getServiceIcon(option.id),
                  size: 20,
                  color:
                      isSelected ? AppColors.actionBlue : AppColors.secondaryText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    option.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: AppColors.darkNavy,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? AppColors.orange : Colors.white,
                    border: Border.all(
                      color: isSelected ? AppColors.orange : AppColors.border,
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check,
                          size: 13,
                          color: Colors.white,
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
  // Section 2: Years of Experience *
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
                    fontSize: 16,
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

        // Outer container with single rounded border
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
          Text(
            _experienceError!,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Section 3: Transport Fee (LKR) *
  // ---------------------------------------------------------------------------
  Widget _buildTransportFeeSection() {
    final hasError = _feeError != null;
    final isFocused = _feeFocusNode.hasFocus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionIcon(Icons.local_shipping_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  text: 'Transport Fee (LKR) ',
                  style: TextStyle(
                    fontSize: 16,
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

        // Outer container with single rounded border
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
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('provider_profile_fee_field'),
                  controller: _feeController,
                  focusNode: _feeFocusNode,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.darkNavy,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Enter amount',
                    hintStyle: TextStyle(
                      color: AppColors.disabledText,
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                  ),
                  onChanged: (_) {
                    if (_feeError != null) {
                      setState(() {
                        _feeError = null;
                      });
                    }
                  },
                ),
              ),
              Container(
                margin: const EdgeInsets.only(right: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F1FA),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'LKR',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.actionBlue,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_feeError != null) ...[
          const SizedBox(height: 6),
          Text(
            _feeError!,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Section 4: Service Area (Optional)
  // ---------------------------------------------------------------------------
  Widget _buildServiceAreaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionIcon(Icons.location_on_outlined),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Service Area (Optional)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Outer container with single rounded border
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.border,
              width: 1.0,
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
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Section 5: About You *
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
                    fontSize: 16,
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

        // Outer container with single rounded border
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
                  hintText: 'Describe your skills and experience.',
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
                  setState(() {
                    if (_aboutError != null) {
                      _aboutError = null;
                    }
                  });
                },
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$characterCount / 300',
                  key: const Key('provider_profile_about_counter'),
                  style: TextStyle(
                    fontSize: 12,
                    color: characterCount > 300
                        ? AppColors.error
                        : AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_aboutError != null) ...[
          const SizedBox(height: 6),
          Text(
            _aboutError!,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Bottom Action Buttons: Back (40%) and Continue (60%)
  // ---------------------------------------------------------------------------
  Widget _buildBottomButtons() {
    return Row(
      children: [
        // Back Button (40% width)
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              key: const Key('provider_profile_bottom_back_button'),
              onPressed: _handleBack,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: const Color(0xFFE8F1FA),
                foregroundColor: AppColors.darkNavy,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.actionBlue,
                      size: 18,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Back',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Continue Button (60% width)
        Expanded(
          flex: 6,
          child: SizedBox(
            height: 52,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x3328669E),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ElevatedButton(
                key: const Key('provider_profile_continue_button'),
                onPressed: _isSubmitting ? null : _handleContinue,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.transparent,
                  disabledForegroundColor: Colors.white70,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Continue',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionIcon(IconData icon) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F1FA),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Icon(
          icon,
          size: 16,
          color: AppColors.actionBlue,
        ),
      ),
    );
  }
}
