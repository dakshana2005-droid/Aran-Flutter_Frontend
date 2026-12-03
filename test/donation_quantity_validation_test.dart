import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';

void main() {
  testWidgets(
    'DonationDetailsScreen enforces mandatory >= 1 quantity and manual condition selection for every item before enabling Review Donation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600 * 2, 1000 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: DonationDetailsScreen(
            area: 'Mannar',
            selectedItemTitles: ['Food packs', 'Clothing Supplies'],
          ),
        ),
      );
      await tester.pumpAndSettle();

      TextButton reviewBtn() => tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Review Donation →'),
      );

      // 1. Initially empty quantities & unselected conditions -> Review Donation disabled
      expect(reviewBtn().onPressed, isNull);
      expect(find.byType(SnackBar), findsNothing);
      for (final chip in tester.widgetList<ChoiceChip>(
        find.byType(ChoiceChip),
      )) {
        expect(chip.selected, isFalse);
      }

      // Category-specific options: Food packs (New / Sealed), Clothing Supplies (3 options)
      expect(find.text('New / Sealed'), findsNWidgets(2));
      expect(find.text('Good Condition'), findsOneWidget);
      expect(find.text('Gently Used'), findsOneWidget);

      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));

      // 2. Enter '0' in first field -> shows "Minimum quantity is 1" & condition error
      await tester.enterText(fields.at(0), '0');
      await tester.pumpAndSettle();
      expect(find.text('Minimum quantity is 1'), findsOneWidget);
      expect(find.text('Please select item condition'), findsOneWidget);
      expect(reviewBtn().onPressed, isNull);

      // 3. Clear first field -> shows "Please enter quantity"
      await tester.enterText(fields.at(0), '');
      await tester.pumpAndSettle();
      expect(find.text('Please enter quantity'), findsOneWidget);
      expect(reviewBtn().onPressed, isNull);

      // 4. Enter valid quantities for both items, still missing conditions -> disabled
      await tester.enterText(fields.at(0), '4');
      await tester.enterText(fields.at(1), '2');
      await tester.pumpAndSettle();
      expect(find.text('Please enter quantity'), findsNothing);
      expect(find.text('Minimum quantity is 1'), findsNothing);
      expect(find.text('Please select item condition'), findsNWidgets(2));
      expect(reviewBtn().onPressed, isNull);

      // 5. Select condition for Food packs only -> still disabled (Clothing Supplies unselected)
      await tester.tap(find.text('New / Sealed').first);
      await tester.pumpAndSettle();
      expect(find.text('Please select item condition'), findsOneWidget);
      expect(reviewBtn().onPressed, isNull);

      // 6. Select Gently Used for Clothing Supplies -> Review Donation enabled automatically
      await tester.tap(find.text('Gently Used'));
      await tester.pumpAndSettle();
      expect(find.text('Please select item condition'), findsNothing);
      expect(reviewBtn().onPressed, isNotNull);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
