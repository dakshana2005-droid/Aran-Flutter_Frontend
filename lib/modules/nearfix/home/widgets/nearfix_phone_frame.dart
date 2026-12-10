import 'package:flutter/material.dart';

/// Centres a NearFix screen in the same 430px phone frame used by the
/// customer home, so provider screens look like the app on wide browsers.
///
/// On devices narrower than [maxWidth] the child fills the screen unchanged.
/// MediaQuery width is narrowed to the frame so width-based layouts inside
/// the child measure the frame, not the browser window.
class NearFixPhoneFrame extends StatelessWidget {
  const NearFixPhoneFrame({super.key, required this.child});

  static const double maxWidth = 430;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      // Same slate neutral backdrop as the customer home web preview frame.
      color: const Color(0xFFF1F5F9),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 24,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final media = MediaQuery.of(context);
                return MediaQuery(
                  data: media.copyWith(
                    size: Size(constraints.maxWidth, media.size.height),
                  ),
                  child: child,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
