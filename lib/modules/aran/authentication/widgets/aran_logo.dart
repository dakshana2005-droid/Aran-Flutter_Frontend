import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';

/// Reusable and responsive ARAN brand logo widget.
///
/// Preserves the original logo colors, aspect ratio, and high image quality
/// across mobile, desktop, and web (Chrome) viewports.
class AranLogo extends StatelessWidget {
  /// Desired height of the logo.
  final double? height;

  /// Desired width of the logo.
  final double? width;

  /// How the image should be inscribed into the allocated box.
  final BoxFit fit;

  /// Semantic label for accessibility screen readers.
  final String semanticLabel;

  /// Quality of image sampling during scaling.
  final FilterQuality filterQuality;

  /// Alignment of the image within its bounds.
  final AlignmentGeometry alignment;

  const AranLogo({
    super.key,
    this.height = 96.0,
    this.width,
    this.fit = BoxFit.contain,
    this.semanticLabel = 'ARAN Logo',
    this.filterQuality = FilterQuality.high,
    this.alignment = Alignment.center,
  });

  /// Compact logo variant suitable for app bars and headers.
  const AranLogo.header({
    super.key,
    this.height = 44.0,
    this.width,
    this.fit = BoxFit.contain,
    this.semanticLabel = 'ARAN Logo',
    this.filterQuality = FilterQuality.high,
    this.alignment = Alignment.centerLeft,
  });

  /// Medium logo variant suitable for authentication and form headers.
  const AranLogo.medium({
    super.key,
    this.height = 80.0,
    this.width,
    this.fit = BoxFit.contain,
    this.semanticLabel = 'ARAN Logo',
    this.filterQuality = FilterQuality.high,
    this.alignment = Alignment.center,
  });

  /// Large hero logo variant for welcome and splash screens.
  const AranLogo.hero({
    super.key,
    this.height = 130.0,
    this.width,
    this.fit = BoxFit.contain,
    this.semanticLabel = 'ARAN Logo',
    this.filterQuality = FilterQuality.high,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppAssets.logo,
      height: height,
      width: width,
      fit: fit,
      semanticLabel: semanticLabel,
      filterQuality: filterQuality,
      alignment: alignment,
      errorBuilder: (context, error, stackTrace) {
        // Graceful fallback if asset loading encounters environment/headless issues
        return SizedBox(
          height: height,
          width: width ?? height,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.shield_rounded,
                  size: (height ?? 40.0) * 0.6,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(height: 2),
                const Text(
                  'ARAN',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
