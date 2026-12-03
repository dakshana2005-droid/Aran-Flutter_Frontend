import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';

void main() {
  testWidgets(
    'OfferSuppliesScreen supports multiple independent items, validation, removal, and review handoff',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600 * 2, 1000 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: OfferSuppliesScreen(area: 'Mannar'),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Initially 1 item card and no delete icon
      expect(find.text('Item Details & Quantity'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.text('+ Add Item'), findsOneWidget);

      // 2. Tap "+ Add Item" -> adds 2nd empty item card and shows 2 delete icons
      await tester.ensureVisible(find.text('+ Add Item'));
      await tester.tap(find.text('+ Add Item'));
      await tester.pumpAndSettle();

      expect(find.text('Item Details & Quantity (1)'), findsOneWidget);
      expect(find.text('Item Details & Quantity (2)'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNWidgets(2));

      // 3. Add a 3rd item then delete the 2nd item, verifying 1st item value is preserved
      await tester.ensureVisible(find.text('+ Add Item'));
      await tester.tap(find.text('+ Add Item'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsNWidgets(3));

      await tester.ensureVisible(find.byIcon(Icons.delete_outline_rounded).at(1));
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).at(1));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsNWidgets(2));
      expect(find.text('Food packs'), findsOneWidget);

      // 4. Fill 2nd item (name + quantity + custom 'other' unit)
      final nameFields = find.widgetWithText(
        TextFormField,
        'Item Name / Description *',
      );
      final qtyFields = find.widgetWithText(TextFormField, 'Quantity *');
      await tester.enterText(nameFields.at(1), 'Canned Fish');
      await tester.enterText(qtyFields.at(1), '24');

      // Open 2nd unit dropdown and choose 'other'
      final unitDropdowns = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(unitDropdowns.at(1));
      await tester.tap(unitDropdowns.at(1));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('other'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('other').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter Unit'),
        'tins',
      );

      // 5. Submit and verify both items appear on DonationReviewScreen
      final reviewBtn = find.text('Review Supply Offer →');
      await tester.ensureVisible(reviewBtn);
      await tester.tap(reviewBtn);
      await tester.pumpAndSettle();

      expect(find.byType(DonationReviewScreen), findsOneWidget);
      expect(find.text('Food packs'), findsOneWidget);
      expect(find.text('Canned Fish'), findsOneWidget);
      expect(find.textContaining('24 tins'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
