import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Hosts a phone-designed mode (Volunteer, Donor, Volunteer registration) in its
/// own navigator. On wide screens (browser) the mode is shown at phone size in
/// the centre; on phones it fills the screen as before.
///
/// The own navigator keeps every inner push, `popUntil(isFirst)` and bottom-nav
/// jump inside the mode. When the mode's first screen is popped, the whole
/// frame closes and the user is back where they opened it.
class RescueLinkPhoneFrame extends StatefulWidget {
  const RescueLinkPhoneFrame({super.key, required this.child});

  final Widget child;

  static const double phoneWidth = 393;
  static const double phoneHeight = 852;
  static const double wideBreakpoint = 500;

  /// A root route that opens [builder] inside a phone frame.
  static Route<T> route<T>(WidgetBuilder builder, {String? name}) {
    return MaterialPageRoute<T>(
      settings: RouteSettings(name: name),
      builder: (context) => RescueLinkPhoneFrame(child: Builder(builder: builder)),
    );
  }

  @override
  State<RescueLinkPhoneFrame> createState() => _RescueLinkPhoneFrameState();
}

class _RescueLinkPhoneFrameState extends State<RescueLinkPhoneFrame> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final _ExitObserver _observer = _ExitObserver(_closeFrame);

  void _closeFrame() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final navigator = NavigatorPopHandler(
      onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
      child: Navigator(
        key: _navigatorKey,
        observers: [_observer],
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => widget.child,
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > RescueLinkPhoneFrame.wideBreakpoint;
        final width = wide
            ? RescueLinkPhoneFrame.phoneWidth
            : constraints.maxWidth;
        final height = wide
            ? math.min(constraints.maxHeight, RescueLinkPhoneFrame.phoneHeight)
            : constraints.maxHeight;
        final media = MediaQuery.of(context);
        // The tree shape stays the same in both layouts so resizing the
        // browser never resets the inner navigation.
        return ColoredBox(
          color: wide ? const Color(0xFFE3EEF2) : Colors.transparent,
          child: Center(
            child: SizedBox(
              width: width,
              height: height,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(wide ? 20 : 0),
                child: MediaQuery(
                  data: wide
                      ? media.copyWith(size: Size(width, height))
                      : media,
                  child: navigator,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ExitObserver extends NavigatorObserver {
  _ExitObserver(this.onEmpty);

  final VoidCallback onEmpty;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onEmpty());
    }
  }
}
