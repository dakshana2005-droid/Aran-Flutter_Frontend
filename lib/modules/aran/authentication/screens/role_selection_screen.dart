import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../models/registration_draft.dart';
import '../widgets/aran_logo.dart';

/// Screen 07: Select Profile Role Screen
///
/// Implements Step 3 of user registration for ARAN.
/// Allows the user to select between two profile roles:
/// - Customer (seek help or raise a support request)
/// - Service Provider (offer support and services through the platform)
///
/// Features ARAN emblem with custom Tamil-only wordmark,
/// 3-step progress indicator (Details completed, Verify completed/preview, Role active),
/// two large selectable role cards with single rounded borders,
/// an onboarding info banner, and horizontal Back (40%) / Continue (60%) action buttons.
class RoleSelectionScreen extends StatefulWidget {
  final RegistrationDraft draft;
  final VoidCallback? onBackPressed;
  final void Function(RegistrationRole role)? onRoleSelected;
  final void Function(RegistrationDraft draft)? onContinue;
  final bool isVerified;

  const RoleSelectionScreen({
    super.key,
    required this.draft,
    this.onBackPressed,
    this.onRoleSelected,
    this.onContinue,
    this.isVerified = false,
  });

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  late RegistrationRole? _selectedRole;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Customer is selected by default for new drafts; restore if draft has a selection
    _selectedRole = widget.draft.role ?? RegistrationRole.customer;
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  void _handleSelectRole(RegistrationRole role) {
    if (_selectedRole == role) return;
    setState(() {
      _selectedRole = role;
    });
    if (widget.onRoleSelected != null) {
      widget.onRoleSelected!(role);
    }
  }

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    final updatedDraft = widget.draft.copyWith(
      role: _selectedRole,
    );
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.registrationOtp, extra: updatedDraft);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleContinue() {
    if (_isSubmitting) return;

    if (_selectedRole == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a profile role to continue.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    final updatedDraft = widget.draft.copyWith(
      role: _selectedRole,
    );

    if (widget.onContinue != null) {
      widget.onContinue!(updatedDraft);
      return;
    }

    setState(() => _isSubmitting = true);

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (_selectedRole == RegistrationRole.serviceProvider) {
        context.push(
          AppRoutes.providerProfileOnboarding,
          extra: updatedDraft,
        );
      } else {
        context.push(
          AppRoutes.accountSuccess,
          extra: updatedDraft,
        );
      }
    } else {
      final roleName = _selectedRole!.displayName;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Role selected: $roleName. Account creation is pending backend integration.',
          ),
          action: SnackBarAction(
            label: 'Preview (Debug)',
            onPressed: () {},
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }

    setState(() => _isSubmitting = false);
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
                // 1. Background Layers (NO gear decoration on Screen 07)
                Container(color: AppColors.background),

                // Top-Right Orange/Gold Curve
                Positioned(
                  top: 0,
                  right: 0,
                  child: Image.asset(
                    AppAssets.loginTopRight,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),

                // Bottom-Left Orange/Gold Wave
                Positioned(
                  bottom: 0,
                  left: 0,
                  child: Image.asset(
                    AppAssets.loginBottomLeft,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),

                // 2. Foreground Scrollable Content
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final screenHeight = constraints.maxHeight;
                      // Adaptive ratio t: 0.0 at screenHeight <= 640 to 1.0 at screenHeight >= 880 (target 412x915)
                      final t =
                          ((screenHeight - 640.0) / 240.0).clamp(0.0, 1.0);

                      final spacingHeadingToProgress = _lerp(18.0, 28.0, t);
                      final spacingProgressToSecondary = _lerp(18.0, 32.0, t);
                      final spacingSecondaryToCards = _lerp(14.0, 22.0, t);
                      final spacingBetweenCards = _lerp(12.0, 18.0, t);
                      final spacingCardsToInfo = _lerp(14.0, 22.0, t);
                      final spacingInfoToButtons = _lerp(20.0, 36.0, t);
                      final spacingBottom = _lerp(16.0, 28.0, t);

                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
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

                            // Main Heading: Select Profile Role
                            const Text(
                              'Select Profile Role',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.darkNavy,
                                fontSize: 27.0,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                                letterSpacing: -0.4,
                              ),
                            ),

                            SizedBox(height: spacingHeadingToProgress),

                            // 3-Step Registration Progress Indicator (Details -> Verify -> Role)
                            _buildProgressIndicator(),

                            SizedBox(height: spacingProgressToSecondary),

                            // Secondary Heading: How will you use ARAN?
                            const Text(
                              'How will you use ARAN?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.darkNavy,
                                fontSize: 18.0,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),

                            SizedBox(height: spacingSecondaryToCards),

                            // 1. Customer Role Card
                            _buildRoleCard(
                              role: RegistrationRole.customer,
                              title: 'Customer',
                              description:
                                  'Seek help or raise a support request when needed.',
                              iconData: Icons.groups_rounded,
                            ),

                            SizedBox(height: spacingBetweenCards),

                            // 2. Service Provider Role Card
                            _buildRoleCard(
                              role: RegistrationRole.serviceProvider,
                              title: 'Service Provider',
                              description:
                                  'Offer support and services through the ARAN platform.',
                              iconData: Icons.handyman_rounded,
                            ),

                            SizedBox(height: spacingCardsToInfo),

                            // 3. Information Panel
                            _buildInfoPanel(),

                            SizedBox(height: spacingInfoToButtons),

                            // 4. Bottom Horizontal Buttons (Back 40%, Continue 60%)
                            _buildActionButtons(),

                            SizedBox(height: spacingBottom),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 3-Step Registration Progress Indicator:
  /// Details: Completed (Blue Check Mark)
  /// Verify: Completed (Blue Check Mark if verified) or Preview Indicator
  /// Role: Current step (Orange Highlighted Circle with bold '3')
  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Step 1: Details (Completed with Blue Check)
          _buildStepItem(
            stepNumber: '1',
            label: 'Details',
            isCompleted: true,
            isActive: false,
          ),

          // Connector line 1
          Expanded(
            child: Container(
              height: 2.0,
              margin: const EdgeInsets.only(bottom: 18.0),
              color: const Color(0xFFD4DFEB),
            ),
          ),

          // Step 2: Verify (Completed with Blue Check if verified, else truthful preview)
          _buildStepItem(
            stepNumber: '2',
            label: widget.isVerified ? 'Verify' : 'Verify',
            isCompleted: widget.isVerified,
            isActive: false,
            isPendingPreview: !widget.isVerified,
          ),

          // Connector line 2
          Expanded(
            child: Container(
              height: 2.0,
              margin: const EdgeInsets.only(bottom: 18.0),
              color: const Color(0xFFD4DFEB),
            ),
          ),

          // Step 3: Role (Current Active Step - Orange Highlighted Circle)
          _buildStepItem(
            stepNumber: '3',
            label: 'Role',
            isCompleted: false,
            isActive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem({
    required String stepNumber,
    required String label,
    required bool isCompleted,
    required bool isActive,
    bool isPendingPreview = false,
  }) {
    Widget circleContent;
    BoxDecoration decoration;

    if (isCompleted) {
      // Completed step: blue gradient circle with white check
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [
            Color(0xFF397DBD),
            Color(0xFF28669E),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28669E).withValues(alpha: 0.25),
            blurRadius: 6.0,
            offset: const Offset(0, 2),
          ),
        ],
      );
      circleContent = const Icon(
        Icons.check_rounded,
        size: 18.0,
        color: Colors.white,
      );
    } else if (isActive) {
      // Current active step (Role): Orange highlighted circle
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [
            AppColors.orange,
            AppColors.gold,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.35),
            blurRadius: 7.0,
            offset: const Offset(0, 2),
          ),
        ],
      );
      circleContent = Text(
        stepNumber,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
        ),
      );
    } else if (isPendingPreview) {
      // Truthful debug preview indicator for OTP verification step
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFF397DBD),
          width: 1.5,
        ),
      );
      circleContent = Text(
        stepNumber,
        style: const TextStyle(
          color: AppColors.actionBlue,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      );
    } else {
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFFC4D5E5),
          width: 1.5,
        ),
      );
      circleContent = Text(
        stepNumber,
        style: const TextStyle(
          color: AppColors.secondaryText,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    final Color labelColor = isActive
        ? AppColors.orange
        : (isCompleted || isPendingPreview
            ? AppColors.actionBlue
            : AppColors.secondaryText);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30.0,
          height: 30.0,
          decoration: decoration,
          alignment: Alignment.center,
          child: circleContent,
        ),
        const SizedBox(height: 4.0),
        Text(
          label,
          style: TextStyle(
            color: labelColor,
            fontSize: 12.0,
            fontWeight: (isCompleted || isActive)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  /// Selectable Role Card with single rounded outer container.
  /// No nested internal card borders.
  Widget _buildRoleCard({
    required RegistrationRole role,
    required String title,
    required String description,
    required IconData iconData,
  }) {
    final isSelected = _selectedRole == role;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$title role. $description',
      child: Container(
        key: Key('role_card_container_${role.id}'),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFFBF5) : Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: isSelected ? AppColors.orange : const Color(0xFFD4DFEB),
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.orange.withValues(alpha: 0.12)
                  : const Color(0x0A173B60),
              blurRadius: isSelected ? 10.0 : 8.0,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('role_card_${role.id}'),
            onTap: () => _handleSelectRole(role),
            borderRadius: BorderRadius.circular(16.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 16.0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left Role Icon Circle
                  Container(
                    width: 44.0,
                    height: 44.0,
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
                      iconData,
                      size: 24.0,
                      color: isSelected ? Colors.white : AppColors.actionBlue,
                    ),
                  ),

                  // Thin vertical separator
                  Container(
                    width: 1.0,
                    height: 42.0,
                    margin: const EdgeInsets.symmetric(horizontal: 14.0),
                    color: const Color(0xFFE2EAF2),
                  ),

                  // Middle: Title and Description
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.darkNavy,
                            fontSize: 17.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 3.0),
                        Text(
                          description,
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13.0,
                            fontWeight: FontWeight.w400,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8.0),

                  // Right: Selection Check Indicator
                  Container(
                    width: 22.0,
                    height: 22.0,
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
                            size: 15.0,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Rounded pale-blue Information Panel
  Widget _buildInfoPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F6FD),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: const Color(0xFFD0E2F4),
          width: 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20.0,
            color: AppColors.actionBlue,
          ),
          Container(
            width: 1.0,
            height: 26.0,
            margin: const EdgeInsets.symmetric(horizontal: 12.0),
            color: const Color(0xFFCBDDF0),
          ),
          const Expanded(
            child: Text(
              'Service providers may complete additional details during onboarding.',
              style: TextStyle(
                color: AppColors.darkNavy,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Horizontally arranged action buttons: Back (40%), Continue (60%)
  Widget _buildActionButtons() {
    return Row(
      children: [
        // Back Button (40% width)
        Expanded(
          flex: 4,
          child: Container(
            height: 50.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999.0),
              border: Border.all(
                color: const Color(0xFFD4DFEB),
                width: 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A173B60),
                  blurRadius: 8.0,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('role_selection_back_button'),
                onTap: _handleBack,
                borderRadius: BorderRadius.circular(999.0),
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.actionBlue,
                        size: 18.0,
                      ),
                      SizedBox(width: 6.0),
                      Text(
                        'Back',
                        style: TextStyle(
                          color: AppColors.darkNavy,
                          fontSize: 16.0,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 12.0),

        // Continue Button (60% width)
        Expanded(
          flex: 6,
          child: Container(
            height: 50.0,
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
                  blurRadius: 12.0,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('role_selection_continue_button'),
                onTap: _handleContinue,
                borderRadius: BorderRadius.circular(999.0),
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Continue',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.0,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                      ),
                      SizedBox(width: 8.0),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 18.0,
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
}
