import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Data representing the active tap spotlight target.
class SpotlightTargetData {
  final Rect rect;
  final bool isCircle;
  final double borderRadius;

  const SpotlightTargetData({
    required this.rect,
    this.isCircle = false,
    this.borderRadius = 0.0,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpotlightTargetData &&
          runtimeType == other.runtimeType &&
          rect == other.rect &&
          isCircle == other.isCircle &&
          borderRadius == other.borderRadius;

  @override
  int get hashCode => Object.hash(rect, isCircle, borderRadius);
}

/// Root tap spotlight controller and overlay container for NearFix Provider Dashboard.
///
/// Implements the Tap Spotlight animation from NearFix_Tap_Spotlight.html:
/// - 2 logical pixel gold outline (#F8B51E) just inside the tapped control's shape.
/// - Dimming of the rest of the dashboard with dark navy (#161B35) at 22% peak opacity.
/// - Circular cutout for bell and avatar; rounded cutout for cards, View All, and tabs.
/// - Non-interactive overlay with IgnorePointer.
/// - Single active spotlight at a time; new tap replaces previous.
/// - Ease-in-out keyframes: 0 -> 1 -> 1 -> 0 at 0% / 24% / 48% / 100% over 520 ms.
/// - Reduced motion: outline only for 190 ms, no dashboard dimming.
class NearFixTapSpotlight extends StatefulWidget {
  final Widget child;

  const NearFixTapSpotlight({
    super.key,
    required this.child,
  });

  /// Trigger a spotlight animation for the given [targetContext].
  static void trigger(
    BuildContext targetContext, {
    bool isCircle = false,
    double borderRadius = 0.0,
  }) {
    final state =
        targetContext.findAncestorStateOfType<NearFixTapSpotlightState>();
    if (state != null) {
      final RenderBox? targetBox =
          targetContext.findRenderObject() as RenderBox?;
      final RenderBox? rootBox =
          state.context.findRenderObject() as RenderBox?;
      if (targetBox != null &&
          targetBox.hasSize &&
          rootBox != null &&
          rootBox.hasSize) {
        final Offset globalOffset = targetBox.localToGlobal(Offset.zero);
        final Offset localOffset = rootBox.globalToLocal(globalOffset);
        final Rect targetRect = localOffset & targetBox.size;
        final bool isReducedMotion =
            MediaQuery.maybeOf(targetContext)?.disableAnimations ?? false;
        state.showSpotlight(
          rect: targetRect,
          isCircle: isCircle,
          borderRadius: borderRadius,
          isReducedMotion: isReducedMotion,
        );
      }
    }
  }

  /// Look up the nearest [NearFixTapSpotlightState] ancestor.
  static NearFixTapSpotlightState? maybeOf(BuildContext context) {
    return context.findAncestorStateOfType<NearFixTapSpotlightState>();
  }

  @override
  State<NearFixTapSpotlight> createState() => NearFixTapSpotlightState();
}

class NearFixTapSpotlightState extends State<NearFixTapSpotlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  SpotlightTargetData? _activeTarget;
  bool _isReducedMotion = false;
  bool _isNavigating = false;

  bool get isNavigating => _isNavigating;
  void setNavigating(bool value) {
    _isNavigating = value;
  }

  /// Opacity sequence matching reference keyframes: 0 -> 1 -> 1 -> 0 at 0% / 24% / 48% / 100%
  static final Animatable<double> _opacityTween = TweenSequence<double>([
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 24.0,
    ),
    TweenSequenceItem<double>(
      tween: ConstantTween<double>(1.0),
      weight: 24.0,
    ),
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 1.0, end: 0.0)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 52.0,
    ),
  ]);

  SpotlightTargetData? get activeTarget => _activeTarget;
  bool get isSpotlightActive =>
      _activeTarget != null && _controller.isAnimating;
  AnimationController get controller => _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) {
          setState(() {
            _activeTarget = null;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Show a spotlight at the specified bounds.
  /// Replaces any existing running spotlight immediately.
  void showSpotlight({
    required Rect rect,
    required bool isCircle,
    required double borderRadius,
    required bool isReducedMotion,
  }) {
    _isReducedMotion = isReducedMotion;
    _controller.stop();
    setState(() {
      _activeTarget = SpotlightTargetData(
        rect: rect,
        isCircle: isCircle,
        borderRadius: borderRadius,
      );
    });
    _controller.duration = isReducedMotion
        ? const Duration(milliseconds: 190)
        : const Duration(milliseconds: 520);
    _controller.forward(from: 0.0);
  }

  /// Cancel and clear any active spotlight immediately.
  void clearSpotlight() {
    if (!mounted) return;
    _controller.stop();
    if (_activeTarget != null) {
      setState(() {
        _activeTarget = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final target = _activeTarget;
                if (target == null || _controller.value <= 0.0) {
                  return const SizedBox.shrink();
                }
                final double currentOpacity =
                    _opacityTween.transform(_controller.value);
                if (currentOpacity <= 0.0) {
                  return const SizedBox.shrink();
                }
                return CustomPaint(
                  painter: _SpotlightPainter(
                    target: target,
                    opacity: currentOpacity,
                    isReducedMotion: _isReducedMotion,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final SpotlightTargetData target;
  final double opacity;
  final bool isReducedMotion;

  _SpotlightPainter({
    required this.target,
    required this.opacity,
    required this.isReducedMotion,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.0) return;

    // 1. Dim the rest of the dashboard with dark navy (#161B35) at 22% peak opacity
    // If reduced motion is enabled, show no dashboard dimming
    if (!isReducedMotion) {
      final Path dimPath = Path()..fillType = PathFillType.evenOdd;
      dimPath.addRect(Offset.zero & size);

      if (target.isCircle) {
        final double radius = target.rect.shortestSide / 2.0;
        dimPath.addOval(Rect.fromCircle(
          center: target.rect.center,
          radius: radius,
        ));
      } else {
        dimPath.addRRect(RRect.fromRectAndRadius(
          target.rect,
          Radius.circular(target.borderRadius),
        ));
      }

      final Paint dimPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0xFF161B35).withValues(alpha: 0.22 * opacity);

      canvas.drawPath(dimPath, dimPaint);
    }

    // 2. Draw a thin 2 logical pixel gold outline (#F8B51E) just inside its shape
    final Paint borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = const Color(0xFFF8B51E).withValues(alpha: opacity);

    if (target.isCircle) {
      final double radius =
          math.max(0.0, (target.rect.shortestSide / 2.0) - 1.0);
      canvas.drawCircle(target.rect.center, radius, borderPaint);
    } else {
      final RRect insetRRect = RRect.fromRectAndRadius(
        target.rect.deflate(1.0),
        Radius.circular(math.max(0.0, target.borderRadius - 1.0)),
      );
      canvas.drawRRect(insetRRect, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.opacity != opacity ||
        oldDelegate.target != target ||
        oldDelegate.isReducedMotion != isReducedMotion;
  }
}

/// A shared wrapper widget for enabled tap targets in NearFix screens.
///
/// Features:
/// - Exact control bounds captured at tap time without hardcoded coordinates.
/// - For navigation / tab switch / back buttons ([isNavigation: true]):
///   shows spotlight for ~250 ms, clears it, then executes action once.
/// - For non-navigating buttons ([isNavigation: false]):
///   shows spotlight without delaying action.
/// - Double-tap protection guarding pending navigation.
/// - Cancelled / drag gestures do not trigger callback or spotlight.
/// - Reduced motion skips dimming and artificial delay.
class NearFixTapSpotlightTarget extends StatefulWidget {
  final FutureOr<void> Function()? onTap;
  final bool isCircle;
  final double borderRadius;
  final bool isNavigation;
  final Widget child;

  const NearFixTapSpotlightTarget({
    super.key,
    required this.onTap,
    this.isCircle = false,
    this.borderRadius = 0.0,
    this.isNavigation = false,
    required this.child,
  });

  @override
  State<NearFixTapSpotlightTarget> createState() =>
      _NearFixTapSpotlightTargetState();
}

class _NearFixTapSpotlightTargetState extends State<NearFixTapSpotlightTarget> {
  bool _isLocalNavigating = false;

  Future<void> _handleTap() async {
    final callback = widget.onTap;
    if (callback == null) return;

    final spotlightState = NearFixTapSpotlight.maybeOf(context);

    if (widget.isNavigation) {
      if (_isLocalNavigating || (spotlightState?.isNavigating ?? false)) {
        return;
      }
      _isLocalNavigating = true;
      spotlightState?.setNavigating(true);

      NearFixTapSpotlight.trigger(
        context,
        isCircle: widget.isCircle,
        borderRadius: widget.borderRadius,
      );

      final bool isReducedMotion =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;

      if (!isReducedMotion) {
        await Future.delayed(const Duration(milliseconds: 250));
      }

      if (!mounted) {
        _isLocalNavigating = false;
        spotlightState?.setNavigating(false);
        return;
      }

      spotlightState?.clearSpotlight();

      try {
        await callback();
      } finally {
        if (mounted) {
          spotlightState?.clearSpotlight();
          _isLocalNavigating = false;
          spotlightState?.setNavigating(false);
        }
      }
    } else {
      NearFixTapSpotlight.trigger(
        context,
        isCircle: widget.isCircle,
        borderRadius: widget.borderRadius,
      );
      callback();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) {
      return widget.child;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: widget.child,
    );
  }
}
