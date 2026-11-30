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
  });

  final Widget child;
  final Color backgroundColor;
  final EdgeInsetsGeometry? padding;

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
                Positioned.fill(
                  child: Image.asset(
                    asset,
                    fit: BoxFit.fill,
                    alignment: Alignment.topCenter,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(),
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
