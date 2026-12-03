import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donor_home_screen.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';
import 'package:aran/modules/rescuelink/widgets/rescuelink_donor_bottom_nav.dart';

void main() {
  testWidgets(
    'Donor module applies NoSplash theme and instant zero-duration route transitions',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: DonorHomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify DonorModuleTheme disables blue splash/highlight/hover overlays
      final themedContext = tester.element(find.byType(Scaffold).first);
      final theme = Theme.of(themedContext);
      expect(theme.splashFactory, equals(NoSplash.splashFactory));
      expect(theme.splashColor, equals(Colors.transparent));
      expect(theme.highlightColor, equals(Colors.transparent));
      expect(theme.hoverColor, equals(Colors.transparent));
      expect(
        theme.textButtonTheme.style?.overlayColor?.resolve({WidgetState.pressed}),
        equals(Colors.transparent),
      );
      expect(
        theme.textButtonTheme.style?.overlayColor?.resolve({WidgetState.focused}),
        isNot(equals(Colors.transparent)),
      );

      // Verify instantDonorRoute has zero-duration forward & reverse transitions
      final route = instantDonorRoute((_) => const SizedBox());
      expect(route.transitionDuration, Duration.zero);
      expect(route.reverseTransitionDuration, Duration.zero);

      // Interact with a donation card & navigate to See more needs
      await tester.tap(find.text('Food packs'));
      await tester.pump();
      await tester.ensureVisible(find.text('See more needs '));
      await tester.tap(find.text('See more needs '));
      await tester.pump();

      // Should appear immediately on the next frame with zero-duration transition
      expect(find.byType(DonationNeedsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
