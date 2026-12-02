import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Permanent background wrapper for all RescueLink LK screens.
/// Proportionally renders the original brand illustration asset and layers
/// the screen content on top of it.
///
/// When placed inside a scrollable view (e.g. SingleChildScrollView),
/// the background image and screen content scroll together as one natural page.
class RescueLinkBackground extends StatelessWidget {
  const RescueLinkBackground({
    super.key,
    required this.child,
    this.backgroundColor = const Color(0xFFECF7FD),
    this.padding,
    this.removeBottomWave = false,
    this.removeTopIllustration = false,
    this.hideBackgroundAsset = false,
  });

  final Widget child;
  final Color backgroundColor;
  final EdgeInsetsGeometry? padding;
  final bool removeBottomWave;
  final bool removeTopIllustration;
  final bool hideBackgroundAsset;

  static const String asset = 'assets/images/rescuelink/rescuelink_screen_bg.png';
  static const double originalWidth = 477.0;
  static const double originalHeight = 1024.0;
  static const double aspectRatio = originalWidth / originalHeight; // ~0.46582

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final naturalHeight = screenWidth / aspectRatio;
        final minHeight = constraints.hasBoundedHeight
            ? math.max(constraints.maxHeight, naturalHeight)
            : naturalHeight;

        Widget content = child;
        if (padding != null) {
          content = Padding(padding: padding!, child: content);
        }

        return Container(
          color: backgroundColor,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: screenWidth,
              minHeight: minHeight,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Full-page background design asset that scrolls together with the page
                if (!hideBackgroundAsset)
                  Positioned.fill(
                    child: Image.asset(
                      asset,
                      fit: BoxFit.fill,
                      alignment: Alignment.topCenter,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(),
                    ),
                  ),
                if (removeBottomWave)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: naturalHeight * (1.0 - 955.0 / originalHeight),
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFEAF7FD),
                            Color(0xFFECF7FD),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (removeTopIllustration)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: naturalHeight * (260.0 / originalHeight),
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFD6F0FC),
                            Color(0xFFE5F5FD),
                            Color(0xFFECF7FD),
                          ],
                          stops: [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                // Screen content layered directly on top of the background
                content,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Clean gradient background for secondary RescueLink LK Donor screens.
/// Features very light cyan / sky-blue edges and a soft off-white centre
/// without scenic illustrations or decorative waves.
class RescueLinkSecondaryBackground extends StatelessWidget {
  const RescueLinkSecondaryBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFD6F0FC),
            Color(0xFFEAF8FE),
            Color(0xFFD9F2FC),
          ],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.0, 0.05),
            radius: 0.95,
            colors: [
              const Color(0xFFFAFDFF).withValues(alpha: 0.95),
              const Color(0xFFF3FBFF).withValues(alpha: 0.65),
              const Color(0xFFD6F0FC).withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Compact RescueLink LK logo and tagline positioned neatly at the top-left
/// of secondary Donor screens.
class RescueLinkHeaderLogo extends StatelessWidget {
  const RescueLinkHeaderLogo({super.key});

  static const String logoAsset = 'assets/images/rescuelink/rescuelink_logo.png';
  static const Color _navy = Color(0xFF081344);
  static const Color _teal = Color(0xFF007C80);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          logoAsset,
          width: 38,
          height: 38,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.health_and_safety_rounded,
            color: _teal,
            size: 34,
          ),
        ),
        const SizedBox(width: 8),
        const Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'RescueLink ',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    'LK',
                    style: TextStyle(
                      color: _teal,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
              Text(
                'Relief • Donate • Support',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _navy,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Clean top header for secondary RescueLink LK Donor screens:
/// circular back/close button + RescueLink LK logo on the top row,
/// optional trailing action, and a neatly aligned screen title below.
class RescueLinkSecondaryHeader extends StatelessWidget {
  const RescueLinkSecondaryHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.backIcon = Icons.arrow_back_rounded,
    this.backTooltip = 'Back',
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final IconData backIcon;
  final String backTooltip;
  final Widget? trailing;

  static const Color _navy = Color(0xFF081344);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Tooltip(
                message: backTooltip,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onBack,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _navy.withValues(alpha: 0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(backIcon, color: _navy, size: 22),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(child: RescueLinkHeaderLogo()),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: _navy,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }
}
