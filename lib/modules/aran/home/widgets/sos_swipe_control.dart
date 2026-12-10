import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Interactive horizontal drag control for emergency SOS activation.
///
/// Implements a capsule track with a white circular handle containing only
/// the bold text "SOS". Requires a deliberate horizontal drag of approximately
/// 90% of the available track distance to activate. Normal taps, canceled drags,
/// or incomplete drags spring back safely to prevent accidental emergency requests.
class SosSwipeControl extends StatefulWidget {
  final Future<void> Function()? onSosTriggered;
  final VoidCallback? onReset;
  final double height;
  final double completionThreshold;
  final bool isEnabled;

  const SosSwipeControl({
    super.key,
    this.onSosTriggered,
    this.onReset,
    this.height = 66.0,
    this.completionThreshold = 0.90,
    this.isEnabled = true,
  });

  @override
  State<SosSwipeControl> createState() => SosSwipeControlState();
}

class SosSwipeControlState extends State<SosSwipeControl>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late Animation<double> _dragAnimation;

  double _dragOffset = 0.0;
  bool _isTriggered = false;
  bool _isProcessing = false;
  bool _hasKeyboardFocus = false;

  static const Color _deepRed = Color(0xFF9F0010);
  static const Color _midRed = Color(0xFFC80A1A);
  static const Color _brightRed = Color(0xFFE52232);

  @override
  void initState() {
    super.initState();
    _animController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
        )..addListener(() {
          setState(() {
            _dragOffset = _dragAnimation.value;
          });
        });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  /// Resets the swipe control to its starting idle position.
  void reset() {
    if (!mounted) return;
    _animController.stop();
    setState(() {
      _dragOffset = 0.0;
      _isTriggered = false;
      _isProcessing = false;
    });
    if (widget.onReset != null) {
      widget.onReset!();
    }
  }

  void _onDragStart(DragStartDetails details) {
    if (!widget.isEnabled || _isTriggered || _isProcessing) return;
    _animController.stop();
  }

  void _onDragUpdate(DragUpdateDetails details, double maxDrag) {
    if (!widget.isEnabled || _isTriggered || _isProcessing) return;

    setState(() {
      _dragOffset = (_dragOffset + details.delta.dx).clamp(0.0, maxDrag);
    });
  }

  void _onDragEnd(DragEndDetails details, double maxDrag) {
    if (!widget.isEnabled || _isTriggered || _isProcessing) return;

    final progress = maxDrag > 0 ? _dragOffset / maxDrag : 0.0;

    if (progress >= widget.completionThreshold) {
      // Completed swipe
      _completeSwipe(maxDrag);
    } else {
      // Incomplete swipe -> spring back safely to start
      _springBack();
    }
  }

  void _springBack() {
    _dragAnimation = Tween<double>(begin: _dragOffset, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward(from: 0.0);
  }

  Future<void> _completeSwipe(double maxDrag) async {
    if (!widget.isEnabled || _isTriggered || _isProcessing || maxDrag <= 0) {
      return;
    }
    _animController.stop();
    setState(() {
      _dragOffset = maxDrag;
      _isTriggered = true;
      _isProcessing = true;
    });

    if (widget.onSosTriggered != null) {
      try {
        await widget.onSosTriggered!();
      } finally {
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const trackPadding = 4.0;
    const borderWidth = 1.5;
    final handleSize = widget.height - (trackPadding * 2);
    final scaledText = MediaQuery.textScalerOf(context).scale(15);
    final trackHeight = (scaledText * 2.6 + 8)
        .clamp(widget.height, double.infinity)
        .toDouble();

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final maxDrag =
            (totalWidth - 2 * borderWidth - handleSize - 2 * trackPadding)
                .clamp(0.0, double.infinity)
                .toDouble();

        final progress = maxDrag > 0
            ? (_dragOffset / maxDrag).clamp(0.0, 1.0)
            : 0.0;
        final trackTextOpacity = (1.0 - (progress * 1.6)).clamp(0.0, 1.0);

        final canActivate = widget.isEnabled && !_isTriggered && !_isProcessing;
        void activate() {
          if (canActivate) _completeSwipe(maxDrag);
        }

        return FocusableActionDetector(
          enabled: canActivate,
          onShowFocusHighlight: (value) {
            if (mounted) setState(() => _hasKeyboardFocus = value);
          },
          shortcuts: const <ShortcutActivator, Intent>{
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                activate();
                return null;
              },
            ),
          },
          child: Semantics(
            key: const Key('sos_swipe_semantics'),
            container: true,
            excludeSemantics: true,
            button: true,
            enabled: canActivate,
            label:
                'Emergency SOS. Swipe right to activate emergency assistance.',
            onTap: canActivate ? activate : null,
            child: Container(
              width: double.infinity,
              height: trackHeight,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_brightRed, _midRed, _deepRed],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(trackHeight / 2),
                border: Border.all(
                  color: _hasKeyboardFocus
                      ? Colors.white
                      : const Color(0x55FFFFFF),
                  width: borderWidth,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x42A80012),
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Subtle top inner highlight
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 1.5,
                    height: 1.5,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0x00FFFFFF),
                              Color(0x4DFFFFFF),
                              Color(0x00FFFFFF),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Reserve the handle's width, then constrain separator, label, and chevrons.
                  Positioned(
                    left: trackPadding + handleSize + 8,
                    right: 14,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: trackTextOpacity,
                        child: Row(
                          children: [
                            if (totalWidth >= 220) ...[
                              Container(
                                key: const Key('sos_swipe_separator'),
                                width: 1.5,
                                height: trackHeight * 0.48,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(1),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            const Expanded(
                              child: Text(
                                'Swipe for SOS',
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (totalWidth >= 220)
                              for (var i = 0; i < 3; i++)
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: i == 0
                                      ? Colors.white.withValues(alpha: 0.65)
                                      : i == 1
                                      ? Colors.white.withValues(alpha: 0.85)
                                      : Colors.white,
                                  size: totalWidth < 320 ? 15 : 20,
                                ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Draggable White Circular Handle with "SOS" text only
                  Positioned(
                    left: trackPadding + _dragOffset.clamp(0.0, maxDrag),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: _onDragStart,
                      onHorizontalDragUpdate: (details) =>
                          _onDragUpdate(details, maxDrag),
                      onHorizontalDragEnd: (details) =>
                          _onDragEnd(details, maxDrag),
                      onHorizontalDragCancel: () {
                        if (!_isTriggered && !_isProcessing) _springBack();
                      },
                      child: Container(
                        key: const Key('sos_swipe_handle'),
                        width: handleSize,
                        height: handleSize,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x2E000000),
                              blurRadius: 6,
                              offset: Offset(2, 1),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _isProcessing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: _deepRed,
                                  ),
                                )
                              : const Text(
                                  'SOS',
                                  style: TextStyle(
                                    color: _deepRed,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
