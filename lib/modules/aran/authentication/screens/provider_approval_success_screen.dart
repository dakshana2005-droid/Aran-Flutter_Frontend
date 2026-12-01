import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../home/screens/aran_home_screen.dart';
import '../models/registration_draft.dart';
import '../widgets/aran_logo.dart';

/// In-memory authorization session for [ProviderApprovalSuccessScreen].
///
/// Genuine approval requires a non-empty server-issued [approvalToken] and
/// `isDebugPreview == false`. Debug preview sessions are strictly gated by
/// [kDebugMode] and cannot be constructed in release builds.
class ProviderApprovalSession {
  final RegistrationDraft? draft;
  final String? approvalToken;
  final bool isDebugPreview;

  ProviderApprovalSession({
    this.draft,
    this.approvalToken,
    bool isDebugPreview = false,
  }) : isDebugPreview = kDebugMode && isDebugPreview;

  factory ProviderApprovalSession.debugPreview({RegistrationDraft? draft}) {
    if (!kDebugMode) {
      throw StateError(
        'Debug approval preview is disabled outside debug builds.',
      );
    }
    return ProviderApprovalSession(
      draft: draft?.sanitized(),
      isDebugPreview: true,
    );
  }

  bool get isGenuineApproval =>
      !isDebugPreview &&
      approvalToken != null &&
      approvalToken!.trim().isNotEmpty;

  bool get canAccess => isGenuineApproval || (kDebugMode && isDebugPreview);
}

/// Screen: Service Provider Account Approved Screen
///
/// Displays the post-approval confirmation state after server-confirmed admin
/// verification and account activation (or a clearly labelled debug preview
/// in [kDebugMode] when backend integration is pending).
class ProviderApprovalSuccessScreen extends StatelessWidget {
  final ProviderApprovalSession? session;
  final VoidCallback? onGoHome;

  const ProviderApprovalSuccessScreen({
    super.key,
    this.session,
    this.onGoHome,
  });

  bool get _isGenuineApproval => session?.isGenuineApproval ?? false;

  bool get _isDebugPreview => kDebugMode && !_isGenuineApproval;

  void _handleGoHome(BuildContext context) {
    if (onGoHome != null) {
      onGoHome!();
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (_isGenuineApproval) {
      final sanitizedDraft = session?.draft?.sanitized();
      if (router != null) {
        router.go(AppRoutes.aranHome, extra: sanitizedDraft);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => AranHomeScreen(draft: sanitizedDraft),
          ),
        );
      }
      return;
    }

    // Debug preview must remain unauthenticated with guest restrictions.
    if (router != null) {
      router.go('${AppRoutes.aranHome}?guest=true');
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => const AranHomeScreen(isGuest: true),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isGenuineApproval,
      child: Scaffold(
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
                  Positioned.fill(
                    child: Image.asset(
                      AppAssets.loginBackground,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      excludeFromSemantics: true,
                    ),
                  ),
                  SafeArea(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: AppSpacing.sm),

                          const AranLogo(
                            height: 72.0,
                            fit: BoxFit.contain,
                            semanticLabel: 'ARAN Logo',
                          ),

                          const SizedBox(height: 4.0),

                          Image.asset(
                            AppAssets.aranTamilWordmark,
                            width: 130.0,
                            fit: BoxFit.contain,
                            semanticLabel: 'அரண்',
                          ),

                          if (_isDebugPreview) ...[
                            const SizedBox(height: AppSpacing.md),
                            Container(
                              key: const Key('provider_approval_debug_banner'),
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12.0,
                                vertical: 10.0,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF8EB),
                                borderRadius: BorderRadius.circular(12.0),
                                border: Border.all(
                                  color: const Color(0xFFE7C78C),
                                ),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 18.0,
                                    color: Color(0xFF946200),
                                  ),
                                  SizedBox(width: 8.0),
                                  Expanded(
                                    child: Text(
                                      'Debug Preview — No real account has been approved or activated.',
                                      style: TextStyle(
                                        color: Color(0xFF7A5100),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: AppSpacing.lg),

                          _buildSuccessIllustration(),

                          const SizedBox(height: AppSpacing.md),

                          const Text(
                            'Account Approved!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.darkNavy,
                              fontSize: 26.0,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                              letterSpacing: -0.4,
                            ),
                          ),

                          const SizedBox(height: AppSpacing.xs),

                          const Text(
                            'Your identity documents and service provider credentials have been verified, and your account is now active.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w400,
                              height: 1.45,
                            ),
                          ),

                          const SizedBox(height: AppSpacing.lg),

                          _buildApprovalStatusCard(),

                          const SizedBox(height: AppSpacing.lg),

                          _buildGoHomeButton(context),

                          const SizedBox(height: AppSpacing.lg),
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

  Widget _buildSuccessIllustration() {
    return Semantics(
      label: 'Account approved shield and checkmark',
      child: Container(
        width: 96.0,
        height: 96.0,
        decoration: BoxDecoration(
          color: const Color(0xFFE6F7EE),
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFFBDE8D1),
            width: 2.0,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x141D9A5E),
              blurRadius: 14.0,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: const Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.shield_rounded,
              size: 50.0,
              color: Color(0xFF1D9A5E),
            ),
            Icon(
              Icons.check_rounded,
              size: 26.0,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovalStatusCard() {
    final stages = [
      (
        title: 'Email Verified',
        subtitle: _isDebugPreview
            ? 'Simulated — Email verification not performed by server.'
            : 'Email address verified.',
      ),
      (
        title: 'Identity Verified',
        subtitle: _isDebugPreview
            ? 'Simulated — NIC identity documents not verified by server.'
            : 'NIC identity documents verified.',
      ),
      (
        title: 'Admin Approved',
        subtitle: _isDebugPreview
            ? 'Simulated — No real admin approval has occurred.'
            : 'Approved by ARAN admin team.',
      ),
      (
        title: 'Account Activated',
        subtitle: _isDebugPreview
            ? 'Simulated — Service provider account is not active.'
            : 'Service provider account activated.',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.9),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D173B60),
            blurRadius: 12.0,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Application Status',
            style: TextStyle(
              color: AppColors.darkNavy,
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12.0),
          for (var i = 0; i < stages.length; i++) ...[
            if (i > 0) const Divider(height: 18.0, color: Color(0xFFEEF2F6)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24.0,
                  height: 24.0,
                  decoration: BoxDecoration(
                    color: _isDebugPreview
                        ? const Color(0xFFFFF3DC)
                        : const Color(0xFFE6F7EE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 15.0,
                    color: _isDebugPreview
                        ? const Color(0xFFB45309)
                        : const Color(0xFF1D9A5E),
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 4.0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            stages[i].title,
                            style: const TextStyle(
                              color: AppColors.darkNavy,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (_isDebugPreview)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3DC),
                                borderRadius: BorderRadius.circular(8.0),
                                border: Border.all(
                                  color: const Color(0xFFE7C78C),
                                ),
                              ),
                              child: const Text(
                                'Simulated',
                                style: TextStyle(
                                  color: Color(0xFF946200),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        stages[i].subtitle,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGoHomeButton(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Go to ARAN Home',
      child: Container(
        width: double.infinity,
        height: 52.0,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.0),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF397DBD), Color(0xFF28669E)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x3028669E),
              blurRadius: 14.0,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('provider_approval_go_home_button'),
            onTap: () => _handleGoHome(context),
            borderRadius: BorderRadius.circular(14.0),
            child: const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Go to ARAN Home',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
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
      ),
    );
  }
}
