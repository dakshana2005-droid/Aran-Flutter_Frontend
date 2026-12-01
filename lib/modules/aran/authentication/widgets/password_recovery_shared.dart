import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import 'aran_logo.dart';

/// Shared responsive scaffold for the 4-screen ARAN password recovery flow.
///
/// Mirrors [LoginScreen]'s off-white/light-blue background, decorative corners,
/// circular back button, ARAN emblem, and Tamil wordmark.
class PasswordRecoveryScaffold extends StatelessWidget {
  final List<Widget> children;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final bool isDebugPreview;
  final String? debugBannerText;

  const PasswordRecoveryScaffold({
    super.key,
    required this.children,
    this.showBackButton = true,
    this.onBackPressed,
    this.isDebugPreview = false,
    this.debugBannerText,
  });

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
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (showBackButton)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _CircularBackButton(onPressed: onBackPressed),
                          )
                        else
                          const SizedBox(height: 16.0),

                        const SizedBox(height: 4.0),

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

                        if (kDebugMode && isDebugPreview) ...[
                          const SizedBox(height: AppSpacing.sm),
                          PasswordRecoveryDebugBanner(
                            text: debugBannerText ??
                                'Debug Preview Mode — Backend recovery API is not connected.',
                          ),
                        ],

                        ...children,
                      ],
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
}

class _CircularBackButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const _CircularBackButton({this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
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
        onPressed: onPressed,
      ),
    );
  }
}

/// Circular badge illustration used at the top of password recovery screens.
class PasswordRecoveryBadgeIcon extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final Color borderColor;
  final double size;
  final double iconSize;
  final String? semanticLabel;

  const PasswordRecoveryBadgeIcon({
    super.key,
    required this.icon,
    this.backgroundColor = const Color(0xFFEAF2FA),
    this.iconColor = AppColors.actionBlue,
    this.borderColor = const Color(0xFFD0E2F4),
    this.size = 76.0,
    this.iconSize = 36.0,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D173B60),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: iconColor,
        ),
      ),
    );
  }
}

/// Full-width blue gradient primary button matching ARAN Login Screen.
class PasswordRecoveryPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool showArrowIcon;

  const PasswordRecoveryPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.showArrowIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Container(
        width: double.infinity,
        height: 52.0,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.0),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: enabled
                ? const [Color(0xFF397DBD), Color(0xFF28669E)]
                : const [Color(0xFF9AB8D4), Color(0xFF83A4C3)],
          ),
          boxShadow: enabled
              ? const [
                  BoxShadow(
                    color: Color(0x3028669E),
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(14.0),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 22.0,
                      height: 22.0,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        if (showArrowIcon) ...[
                          const SizedBox(width: 8.0),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 20.0,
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
}

/// Subtle, non-intrusive debug preview notice shown only in debug builds.
class PasswordRecoveryDebugBanner extends StatelessWidget {
  final String text;

  const PasswordRecoveryDebugBanner({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EB),
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: const Color(0xFFE7C78C)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16.0,
            color: Color(0xFF946200),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF7A5100),
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared rounded white input decoration matching ARAN Login Screen fields.
InputDecoration passwordRecoveryInputDecoration({
  required String hintText,
  required IconData prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    hintText: hintText,
    hintStyle: const TextStyle(
      color: Color(0xFF8EA0B2),
      fontSize: 14.5,
      fontWeight: FontWeight.w400,
    ),
    filled: true,
    fillColor: Colors.white,
    prefixIcon: Icon(
      prefixIcon,
      color: AppColors.actionBlue,
      size: 20.0,
    ),
    suffixIcon: suffixIcon,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 16.0,
      vertical: 15.0,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.0),
      borderSide: const BorderSide(color: Color(0xFFD5E2EE), width: 1.2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.0),
      borderSide: const BorderSide(color: Color(0xFFD5E2EE), width: 1.2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.0),
      borderSide: const BorderSide(color: AppColors.actionBlue, width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.0),
      borderSide: const BorderSide(color: AppColors.error, width: 1.4),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.0),
      borderSide: const BorderSide(color: AppColors.error, width: 1.6),
    ),
  );
}
