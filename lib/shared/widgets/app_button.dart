import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import 'loading_indicator.dart';

enum AppButtonVariant { primary, secondary, gradientAccent, outline, text }

/// A versatile, accessible, and responsive button component for ARAN.
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final Widget? icon;
  final double? width;
  final double height;
  final BorderRadius? borderRadius;
  final bool fitText;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.width = double.infinity,
    this.height = 52.0,
    this.borderRadius,
    this.fitText = false,
  });

  const AppButton.gradient({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width = double.infinity,
    this.height = 52.0,
    this.borderRadius,
    this.fitText = false,
  }) : variant = AppButtonVariant.gradientAccent;

  const AppButton.outline({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width = double.infinity,
    this.height = 52.0,
    this.borderRadius,
  }) : fitText = false,
       variant = AppButtonVariant.outline;

  const AppButton.secondary({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width = double.infinity,
    this.height = 52.0,
    this.borderRadius,
  }) : fitText = false,
       variant = AppButtonVariant.secondary;

  const AppButton.text({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width,
    this.height = 40.0,
    this.borderRadius,
  }) : fitText = false,
       variant = AppButtonVariant.text;

  bool get _isDisabled => onPressed == null || isLoading;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? AppRadius.radiusMd;

    Widget childContent;
    if (isLoading) {
      final Color indicatorColor = switch (variant) {
        AppButtonVariant.outline ||
        AppButtonVariant.text => AppColors.actionBlue,
        AppButtonVariant.secondary => AppColors.primaryText,
        _ => Colors.white,
      };
      childContent = AppLoadingIndicator.small(color: indicatorColor);
    } else {
      final label = Text(
        text,
        style: _textStyle(context),
        textAlign: TextAlign.center,
      );
      childContent = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: AppSpacing.sm)],
          if (fitText)
            Flexible(
              child: FittedBox(fit: BoxFit.scaleDown, child: label),
            )
          else
            label,
        ],
      );
    }

    if (variant == AppButtonVariant.gradientAccent) {
      return SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: _isDisabled ? null : AppColors.orangeGoldGradient,
            color: _isDisabled ? AppColors.border : null,
            borderRadius: effectiveRadius,
            boxShadow: _isDisabled
                ? null
                : [
                    BoxShadow(
                      color: AppColors.orange.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _isDisabled ? null : onPressed,
              borderRadius: effectiveRadius,
              child: Center(child: childContent),
            ),
          ),
        ),
      );
    }

    if (variant == AppButtonVariant.outline) {
      return SizedBox(
        width: width,
        height: height,
        child: OutlinedButton(
          onPressed: _isDisabled ? null : onPressed,
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: effectiveRadius),
            side: BorderSide(
              color: _isDisabled ? AppColors.border : AppColors.borderFocused,
              width: 1.2,
            ),
          ),
          child: childContent,
        ),
      );
    }

    if (variant == AppButtonVariant.secondary) {
      return SizedBox(
        width: width,
        height: height,
        child: ElevatedButton(
          onPressed: _isDisabled ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.surfaceMuted,
            foregroundColor: AppColors.primaryText,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: effectiveRadius),
          ),
          child: childContent,
        ),
      );
    }

    if (variant == AppButtonVariant.text) {
      return SizedBox(
        width: width,
        height: height,
        child: TextButton(
          onPressed: _isDisabled ? null : onPressed,
          style: TextButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: effectiveRadius),
          ),
          child: childContent,
        ),
      );
    }

    // Default: Primary (Action Blue)
    return SizedBox(
      width: width,
      height: height,
      child: ElevatedButton(
        onPressed: _isDisabled ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.actionBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: effectiveRadius),
          elevation: 0,
        ),
        child: childContent,
      ),
    );
  }

  TextStyle _textStyle(BuildContext context) {
    final base =
        Theme.of(context).textTheme.labelLarge ??
        const TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

    return switch (variant) {
      AppButtonVariant.outline || AppButtonVariant.text => base.copyWith(
        color: _isDisabled ? AppColors.disabledText : AppColors.actionBlue,
        fontWeight: FontWeight.w600,
      ),
      AppButtonVariant.secondary => base.copyWith(
        color: _isDisabled ? AppColors.disabledText : AppColors.primaryText,
        fontWeight: FontWeight.w600,
      ),
      _ => base.copyWith(
        color: _isDisabled ? AppColors.disabledText : Colors.white,
        fontWeight: FontWeight.w600,
      ),
    };
  }
}
