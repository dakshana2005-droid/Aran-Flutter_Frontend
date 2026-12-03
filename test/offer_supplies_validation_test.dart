import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';

void main() {
  testWidgets(
    'OfferSuppliesScreen starts with empty item name, empty quantity, unselected condition, and enables Review Supply Offer only when all are valid',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600 * 2, 1000 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(home: OfferSuppliesScreen(area: 'Mannar')),
      );
      await tester.pumpAndSettle();

      TextButton reviewBtn() => tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Review Supply Offer →'),
      );

      // 1. Initially empty name, empty quantity, unselected condition -> disabled
      expect(find.text('Food packs'), findsNothing);
      expect(find.text('Enter item name'), findsOneWidget);
      expect(reviewBtn().onPressed, isNull);
      for (final chip in tester.widgetList<ChoiceChip>(
        find.byType(ChoiceChip),
      )) {
        expect(chip.selected, isFalse);
      }

      // 2. Custom non-consumable item ("Paper") shows all 3 conditions, unselected
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item Name / Description *'),
        'Paper',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Quantity *'),
        '3',
      );
      await tester.pumpAndSettle();
      expect(find.text('New / Sealed'), findsOneWidget);
      expect(find.text('Good Condition'), findsOneWidget);
      expect(find.text('Gently Used'), findsOneWidget);
      expect(reviewBtn().onPressed, isNull);

      // 3. Select Good Condition -> Review Supply Offer enables automatically
      await tester.ensureVisible(find.text('Good Condition'));
      await tester.tap(find.text('Good Condition'));
      await tester.pumpAndSettle();
      expect(reviewBtn().onPressed, isNotNull);

      // 4. Consumable item ("Food packs") restricts to New / Sealed only and clears incompatible condition
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item Name / Description *'),
        'Food packs',
      );
      await tester.pumpAndSettle();
      expect(find.text('New / Sealed'), findsOneWidget);
      expect(find.text('Good Condition'), findsNothing);
      expect(find.text('Gently Used'), findsNothing);
      expect(reviewBtn().onPressed, isNull);

      await tester.ensureVisible(find.text('New / Sealed'));
      await tester.tap(find.text('New / Sealed'));
      await tester.pumpAndSettle();
      expect(reviewBtn().onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );
}
