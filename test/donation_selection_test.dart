import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donor_home_screen.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';

void main() {
  testWidgets(
    'DonorHomeScreen starts with empty selection, 0 cart count, disabled Continue Donation, manual toggle, and preserves selection with See More Needs',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600 * 2, 1000 * 2);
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

      // 1. Initially 0 items selected, no checkmarks, cart count 0, Continue Donation disabled
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.text('0'), findsOneWidget);
      final continueBtn = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Continue Donation'),
      );
      expect(continueBtn.onPressed, isNull);

      // 2. Select Food packs -> checkmark appears, cart count 1, Continue Donation enabled
      await tester.ensureVisible(find.text('Food packs'));
      await tester.tap(find.text('Food packs'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      final enabledBtn = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Continue Donation'),
      );
      expect(enabledBtn.onPressed, isNotNull);

      // 3. Tap Food packs again -> deselects, back to 0 and disabled
      await tester.tap(find.text('Food packs'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNothing);
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Continue Donation'),
            )
            .onPressed,
        isNull,
      );

      // 4. Select Drinking water, navigate to See more needs, verify preserved & Screen 2 items unselected
      await tester.tap(find.text('Drinking water'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);

      await tester.ensureVisible(find.text('See more needs '));
      await tester.tap(find.text('See more needs '));
      await tester.pumpAndSettle();

      expect(find.byType(DonationNeedsScreen), findsOneWidget);
      // All 7 Screen 2 items in DonationNeedsScreen start unselected
      expect(find.byIcon(Icons.check), findsNothing);

      // Select First Aid Kits & Medical Supplies, then return via Back
      await tester.ensureVisible(find.text('First Aid Kits & Medical Supplies'));
      await tester.tap(find.text('First Aid Kits & Medical Supplies'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      // Both Drinking water and First Aid Kits are preserved in DonorHomeScreen cart count (2)
      expect(find.byType(DonorHomeScreen), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
