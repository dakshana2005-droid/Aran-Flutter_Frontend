import 'package:flutter/material.dart';

import 'package:aran/core/constants/app_constants.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../../home/models/rescue_user_profile_model.dart';
import '../../home/repositories/rescue_profile_repository.dart';

// ===========================================
// RESCUELINK LK - REQUEST CONFIRMATION SHEET
// ===========================================

// ===========================================
// SHOW BOTTOM SHEET
// ===========================================

Future<bool?> showRescueConfirmationSheet(
  BuildContext context, {
  String transmissionStatus = 'Not sent',
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    showDragHandle: false,
    builder: (sheetContext) {
      return _RescueConfirmationSheet(transmissionStatus: transmissionStatus);
    },
  );
}

// ===========================================
// ANIMATED CHECKMARK PAINTER
// ===========================================

class _CheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  const _CheckmarkPainter({
    required this.progress,
    required this.color,
    this.strokeWidth = 7.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Calculate drawing coordinates relative to the canvas center
    // for exact visual and geometric centering.
    final cx = size.width / 2;
    final cy = size.height / 2;

    final path = Path()
      ..moveTo(cx - 23.0, cy - 1.0)
      ..lineTo(cx - 7.0, cy + 15.0)
      ..lineTo(cx + 23.0, cy - 15.0);

    final metrics = path.computeMetrics().first;
    final extractPath = metrics.extractPath(0, metrics.length * progress);
    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

// ===========================================
// CONFIRMATION UI
// ===========================================

class _RescueConfirmationSheet extends StatefulWidget {
  final String transmissionStatus;

  const _RescueConfirmationSheet({this.transmissionStatus = 'Not sent'});

  @override
  State<_RescueConfirmationSheet> createState() =>
      _RescueConfirmationSheetState();
}

class _RescueConfirmationSheetState extends State<_RescueConfirmationSheet>
    with SingleTickerProviderStateMixin {
  // Darker green palette for success confirmation
  static const Color _circleBorderColor = Color(0xFF00796B);
  static const Color _checkmarkColor = Color(0xFF00695C);
  static const Color _innerRingColor = Color(0xFF7BCDBB);
  static const Color _middleRingColor = Color(0xFFB1E5D7);
  static const Color _outerRingColor = Color(0xFFD6F2E9);

  late final AnimationController _controller;

  late final Animation<double> _circleScaleAnimation;
  late final Animation<double> _circleOpacityAnimation;
  late final Animation<double> _checkAnimation;

  late final Animation<double> _innerScaleAnimation;
  late final Animation<double> _innerOpacityAnimation;

  late final Animation<double> _middleScaleAnimation;
  late final Animation<double> _middleOpacityAnimation;

  late final Animation<double> _outerScaleAnimation;
  late final Animation<double> _outerOpacityAnimation;

  bool _okTapped = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    // Main check circle animation (scale + fade)
    _circleScaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
      ),
    );
    _circleOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
      ),
    );

    // Checkmark drawing animation
    _checkAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    // Inner decorative ring (136x136) outward expand & fade
    _innerScaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.70, curve: Curves.easeOutCubic),
      ),
    );
    _innerOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.55, curve: Curves.easeOut),
      ),
    );

    // Middle ring (148x148) outward expand & fade
    _middleScaleAnimation = Tween<double>(begin: 0.81, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.85, curve: Curves.easeOutCubic),
      ),
    );
    _middleOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.65, curve: Curves.easeOut),
      ),
    );

    // Outer ring (160x160) outward expand & fade
    _outerScaleAnimation = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 1.00, curve: Curves.easeOutCubic),
      ),
    );
    _outerOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 0.75, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disableAnimations) {
      _controller.value = 1.0;
    } else if (!_controller.isAnimating && !_controller.isCompleted) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ===========================================
  // ANIMATED TICK WITH CONCENTRIC CIRCULAR RINGS
  // ===========================================

  Widget _successAnimationDesign() {
    return Center(
      child: SizedBox(
        width: 160,
        height: 160,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // OUTER RING (160 x 160 px, 2px stroke, #D6F2E9)
                Opacity(
                  opacity: _outerOpacityAnimation.value,
                  child: Transform.scale(
                    scale: _outerScaleAnimation.value,
                    alignment: Alignment.center,
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _outerRingColor, width: 2),
                      ),
                    ),
                  ),
                ),

                // MIDDLE RING (148 x 148 px, 2px stroke, #B1E5D7)
                Opacity(
                  opacity: _middleOpacityAnimation.value,
                  child: Transform.scale(
                    scale: _middleScaleAnimation.value,
                    alignment: Alignment.center,
                    child: Container(
                      width: 148,
                      height: 148,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _middleRingColor, width: 2),
                      ),
                    ),
                  ),
                ),

                // INNER DECORATIVE RING (136 x 136 px, 2px stroke, #7BCDBB)
                Opacity(
                  opacity: _innerOpacityAnimation.value,
                  child: Transform.scale(
                    scale: _innerScaleAnimation.value,
                    alignment: Alignment.center,
                    child: Container(
                      width: 136,
                      height: 136,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _innerRingColor, width: 2),
                      ),
                    ),
                  ),
                ),

                // MAIN CHECK CIRCLE (120 x 120 px, White bg, Dark green border 4px #00796B, Deep green checkmark #00695C)
                Opacity(
                  opacity: _circleOpacityAnimation.value,
                  child: Transform.scale(
                    scale: _circleScaleAnimation.value,
                    alignment: Alignment.center,
                    child: Container(
                      width: 120,
                      height: 120,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: RescueLinkColors.surface,
                        border: Border.all(color: _circleBorderColor, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: _circleBorderColor.withValues(alpha: 0.12),
                            blurRadius: 17,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: CustomPaint(
                        size: const Size(120, 120),
                        painter: _CheckmarkPainter(
                          progress: _checkAnimation.value,
                          color: _checkmarkColor,
                          strokeWidth: 7.0,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ===========================================
  // STATUS MESSAGE
  // ===========================================

  Widget _statusMessage(RescueLinkLocalizations l10n) {
    final status = widget.transmissionStatus.toLowerCase();
    final String message;
    if (status == 'received') {
      message = l10n.requestReceivedMessage;
    } else if (status == 'sending') {
      message = l10n.statusSending;
    } else {
      message = l10n.requestSavedLocallyMessage;
    }

    return Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 15.5,
        height: 1.4,
        color: RescueLinkColors.navy,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  // ===========================================
  // OK BUTTON
  // ===========================================

  void _handleOk() {
    if (_okTapped) return;
    setState(() {
      _okTapped = true;
    });
    // Pop popup with confirmation result true.
    Navigator.of(context).pop(true);
  }

  Widget _okButton(BuildContext context, RescueLinkLocalizations l10n) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [RescueLinkColors.darkTeal, Color(0xFF00A9A4)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: _handleOk,
            child: Center(
              child: Text(
                l10n.ok,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================
  // COMPLETE BOTTOM SHEET DESIGN
  // ===========================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n = RescueLinkLocalizations.fromLanguage(
          profile.preferredLanguage,
        );

        return Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: RescueLinkColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 25),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // DRAG INDICATOR
                        Container(
                          width: 46,
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD6DDE1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // THANK YOU TITLE
                        Text(
                          l10n.thankYou,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            color: RescueLinkColors.navy,
                          ),
                        ),

                        const SizedBox(height: 22),

                        // ANIMATED GREEN TICK & CONCENTRIC RINGS
                        _successAnimationDesign(),

                        const SizedBox(height: 24),

                        // REQUEST MESSAGE
                        _statusMessage(l10n),

                        const SizedBox(height: 26),

                        // OK BUTTON
                        _okButton(context, l10n),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
