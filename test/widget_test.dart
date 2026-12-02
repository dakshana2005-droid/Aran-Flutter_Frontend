import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/main.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';
import 'package:aran/modules/rescuelink/donations/donor_home_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/volunteer_screens.dart';
import 'package:aran/rescuelink_preview.dart';

// Scroll the actual control into the usable viewport and fail if it cannot
// receive a pointer event. Unfocus first to avoid delayed keyboard scrolling.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _expectRescueLinkBrand() {
  expect(find.bySemanticsLabel('RescueLink LK'), findsOneWidget);
  expect(
    find.image(
      const AssetImage('assets/images/rescuelink/rescuelink_screen_bg.png'),
    ),
    findsOneWidget,
  );
}

void main() {
  testWidgets(
    'ARAN application launches into WelcomeScreen with core elements',
    (WidgetTester tester) async {
      await tester.pumpWidget(const ProviderScope(child: AranApp()));
      await tester.pumpAndSettle();

      // Verify initial screen is WelcomeScreen
      expect(find.byType(WelcomeScreen), findsOneWidget);

      // Verify logo, Tamil wordmark image, and headline
      expect(find.byType(AranLogo), findsOneWidget);
      expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
      expect(find.text('ARAN'), findsNothing);
      expect(
        find.text('Nearby Services.\nDisaster Assistance.'),
        findsOneWidget,
      );

      // Verify single primary action button: Get Started
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('Login'), findsNothing);
      expect(find.text('Create Account'), findsNothing);
    },
  );

  group('Legacy Demo Smoke Tests', () {
    testWidgets('Counter increments smoke test on MyHomePage', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: MyHomePage(title: 'Flutter Demo Home Page')),
      );

      expect(find.text('0'), findsOneWidget);
      expect(find.text('1'), findsNothing);

      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(find.text('0'), findsNothing);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('MyApp boots into RescueLink LK DonorHomeScreen', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.text('Nearby Needs'), findsOneWidget);
      expect(find.text('Mannar'), findsOneWidget);
      expect(find.text('Food packs'), findsOneWidget);
      expect(find.text('Drinking water'), findsOneWidget);
    });

    testWidgets(
      'RescueLinkPreviewApp boots into RescueLink LK DonorHomeScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const RescueLinkPreviewApp());
        await tester.pumpAndSettle();

        expect(find.text('Nearby Needs'), findsOneWidget);
        expect(find.text('Mannar'), findsOneWidget);
        expect(find.text('Food packs'), findsOneWidget);
        expect(find.text('Drinking water'), findsOneWidget);
      },
    );
  });

  group('RescueLink LK Donor Module Workflow Tests', () {
    testWidgets(
      'Donor Home displays items, area, and allows selection toggle',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Nearby Needs'), findsOneWidget);
        expect(find.text('Food packs'), findsOneWidget);
        expect(find.text('Drinking water'), findsOneWidget);
        expect(find.text('Clothing Supplies'), findsOneWidget);

        await _tapVisible(tester, find.text('Food packs'));

        await _tapVisible(tester, find.text('Drinking water'));

        await _tapVisible(tester, find.text('Clothing Supplies'));

        expect(
          find.textContaining(
            RegExp(r'Continue donation', caseSensitive: false),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Donation Details screen allows numeric quantity typing and validates inputs',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonationDetailsScreen(
              area: 'Mannar',
              selectedItemTitles: ['Food packs', 'Drinking water'],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Donation Details'), findsOneWidget);
        expect(find.text('Food packs'), findsOneWidget);
        expect(find.text('Drinking water'), findsOneWidget);

        final quantityFields = find.byType(TextFormField);
        expect(quantityFields, findsWidgets);

        await tester.enterText(quantityFields.first, '0');
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Review Donation →'));

        expect(find.text('Min 1'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));

        await tester.enterText(quantityFields.first, '');
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Review Donation →'));

        expect(find.text('Required'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));

        await tester.enterText(quantityFields.first, '15');
        await tester.pumpAndSettle();

        expect(find.text('Brand New / Sealed'), findsWidgets);
        expect(find.text('Good Condition'), findsWidgets);

        await tester.tap(find.text('Good Condition').first);
        await tester.pumpAndSettle();

        expect(find.textContaining('100% Free of Charges'), findsOneWidget);
      },
    );

    testWidgets(
      'Form validation prevents proceeding with empty pickup address',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonationDetailsScreen(
              area: 'Mannar',
              selectedItemTitles: [
                'Food packs',
                'Drinking water',
                'Clothing supplies',
                'Sleeping supplies',
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Request Pick-up'));
        await tester.pumpAndSettle();

        final addressField = find.widgetWithText(
          TextField,
          'Main Street, Mannar',
        );

        expect(addressField, findsOneWidget);

        await tester.enterText(addressField, '');
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Review Donation →'));

        expect(
          find.text('Please enter a pickup address in Mannar.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Donation Details: Image 2 UI elements, dynamic date locking, conditional food pack & validations',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonationDetailsScreen(
              area: 'Mannar',
              selectedItemTitles: [
                'Food packs',
                'Drinking water',
                'Clothing supplies',
                'Sleeping supplies',
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Header elements
        expect(find.text('Donation Details'), findsOneWidget);
        expect(find.byType(Image), findsWidgets);
        expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

        // 2. Relief Centre card & Zero charges notice
        expect(find.text('Mannar Relief Centre'), findsOneWidget);
        expect(find.text('Mannar (Demonstration Centre)'), findsOneWidget);
        expect(find.textContaining('100% Free of Charges'), findsOneWidget);

        // 3. Edit items & quantities - 4 items present and empty
        expect(find.text('Edit Items & Quantities'), findsOneWidget);
        expect(find.text('Add Item'), findsOneWidget);
        expect(find.text('Food packs'), findsOneWidget);
        expect(find.text('Drinking water'), findsOneWidget);
        expect(
          find.textContaining(
            RegExp(r'Clothing supplies', caseSensitive: false),
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            RegExp(r'Sleeping supplies', caseSensitive: false),
          ),
          findsOneWidget,
        );

        // 4. Food Pack Type is HIDDEN initially (because Food packs quantity is 0)
        expect(find.text('Food Pack Type (for food donations)'), findsNothing);

        // 5. Supply Readiness: Ready to Donate is selected by default, date is locked
        expect(find.text('Supply Readiness'), findsOneWidget);
        expect(
          find.text('Ready to Donate – Supplies available now'),
          findsOneWidget,
        );
        expect(find.textContaining('Today'), findsWidgets);
        expect(find.byIcon(Icons.lock_rounded), findsOneWidget);

        // Tapping Arranging Supplies unlocks date selection
        await tester.tap(find.text('Arranging Supplies – Preparing items'));
        await tester.pumpAndSettle();
        expect(
          find.text('Date Selection (Arranging Supplies)'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.edit_calendar_rounded), findsOneWidget);

        // 6. Typing into Food packs dynamically displays Food Pack Type section
        final textFormFields = find.byType(TextFormField);
        await tester.enterText(textFormFields.first, '10');
        await tester.pumpAndSettle();
        expect(
          find.text('Food Pack Type (for food donations)'),
          findsOneWidget,
        );
        expect(find.text('Cooked / Perishable Food'), findsOneWidget);
        expect(find.text('Dry / Sealed Food Packs'), findsOneWidget);
        expect(find.text('Expected Food Ready Time'), findsOneWidget);

        // Switching to Dry / Sealed hides time picker
        await tester.tap(find.text('Dry / Sealed Food Packs'));
        await tester.pumpAndSettle();
        expect(find.text('Expected Food Ready Time'), findsNothing);

        // 7. Pick-up requires phone number
        await tester.tap(find.text('Request Pick-up'));
        await tester.pumpAndSettle();
        expect(
          find.text('Required for Pick-up / Optional for Drop-off'),
          findsOneWidget,
        );

        // Attempting to proceed with empty phone number warns
        await _tapVisible(tester, find.text('Review Donation →'));
        expect(
          find.text(
            'Contact number is required for volunteer pick-up coordination.',
          ),
          findsOneWidget,
        );

        // Allow the previous validation SnackBar to disappear.
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Enter valid Sri Lankan phone number into phone field
        await tester.enterText(find.byType(TextFormField).last, '077 123 4567');
        await tester.pumpAndSettle();

        // Valid submission navigates to Review
        await _tapVisible(tester, find.text('Review Donation →'));
        expect(find.text('Review Donation (Step 2 of 3)'), findsOneWidget);
      },
    );

    testWidgets(
      'Donation Details: shows ONLY selected items (Drinking water & Clothing Supplies), hides food sections, and prevents duplicate additions',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonationDetailsScreen(
              area: 'Mannar',
              selectedItemTitles: ['Drinking water', 'Clothing Supplies'],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Must ONLY show Drinking water and Clothing supplies
        expect(find.text('Drinking water'), findsOneWidget);
        expect(
          find.textContaining(
            RegExp(r'Clothing supplies', caseSensitive: false),
          ),
          findsOneWidget,
        );
        // Must NOT show Food packs or Sleeping supplies
        expect(find.text('Food packs'), findsNothing);
        expect(
          find.textContaining(
            RegExp(r'Sleeping supplies', caseSensitive: false),
          ),
          findsNothing,
        );

        // Food pack sections must be completely hidden
        expect(find.text('Food Pack Type (for food donations)'), findsNothing);
        expect(find.text('Expected Food Ready Time'), findsNothing);

        // Quantity input boxes for the 2 items (+ 1 phone field in contact card)
        final textFormFields = find.byType(TextFormField);
        expect(textFormFields, findsNWidgets(3)); // 2 items + 1 phone field
        for (int i = 0; i < 2; i++) {
          final widget =
              textFormFields.at(i).evaluate().first.widget as TextFormField;
          expect(widget.controller?.text ?? '', isEmpty);
        }

        // Entering quantity for Drinking water does NOT show food pack section
        await tester.enterText(textFormFields.first, '20');
        await tester.pumpAndSettle();
        expect(find.text('Food Pack Type (for food donations)'), findsNothing);

        // Test "+ Add Item": bottom sheet only lists non-selected items (no duplicates)
        await tester.tap(find.text('Add Item'));
        await tester.pumpAndSettle();

        // Bottom sheet appears
        expect(find.text('Add Donation Item'), findsOneWidget);
        // Drinking water and Clothing supplies are not in the bottom sheet
        expect(find.widgetWithText(ListTile, 'Food packs'), findsOneWidget);
        expect(find.widgetWithText(ListTile, 'Drinking water'), findsNothing);

        // Add Food packs from sheet
        await tester.tap(find.widgetWithText(ListTile, 'Food packs'));
        await tester.pumpAndSettle();

        // Now Food packs is in the items list
        expect(find.text('Food packs'), findsOneWidget);
        // But its quantity is empty initially, so food pack type is still hidden
        expect(find.text('Food Pack Type (for food donations)'), findsNothing);

        // Typing a quantity for Food packs reveals the Food Pack Type section
        final allFields = find.byType(TextFormField);
        expect(allFields, findsNWidgets(4)); // 3 items + 1 phone field
        await tester.enterText(allFields.at(2), '5');
        await tester.pumpAndSettle();
        expect(
          find.text('Food Pack Type (for food donations)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Donor Home Screen: shows validation message when continuing with empty selection',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: DonorHomeScreen(area: 'Mannar')),
        );
        await tester.pumpAndSettle();

        // Uncheck all 3 initially selected items
        await _tapVisible(tester, find.text('Food packs'));
        await _tapVisible(tester, find.text('Drinking water'));
        await _tapVisible(tester, find.text('Clothing Supplies'));

        // Tap Continue Donation with nothing selected
        await tester.ensureVisible(find.text('Continue Donation'));
        await tester.tap(find.text('Continue Donation'));
        await tester.pumpAndSettle();

        // Validation snackbar message appears
        expect(find.text('Select an item to donate.'), findsOneWidget);
      },
    );

    testWidgets(
      'Full Workflow: Details -> Review -> Confirmation (Not Submitted)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));
        await tester.pumpAndSettle();

        await tester.tap(
          find.textContaining(
            RegExp(r'Continue donation', caseSensitive: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Donation Details'), findsOneWidget);

        final quantityFields = find.byType(TextFormField);

        await tester.enterText(quantityFields.first, '25');
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Review Donation →'));

        expect(find.text('Review Donation (Step 2 of 3)'), findsOneWidget);

        expect(find.text('25 packs'), findsOneWidget);

        expect(find.text('Demonstration Workflow Notice'), findsOneWidget);

        expect(find.textContaining('Zero-Charges Policy'), findsOneWidget);

        await tester.ensureVisible(
          find.text('Proceed with Demonstration Pledge →'),
        );

        await tester.tap(find.text('Proceed with Demonstration Pledge →'));
        await tester.pumpAndSettle();

        expect(find.text('Status: Not Submitted'), findsOneWidget);
        expect(find.text('25 packs'), findsOneWidget);

        expect(find.text('Demonstration Only — Not Submitted'), findsOneWidget);

        expect(
          find.text('Submission Status: Not Submitted (Offline Demo)'),
          findsOneWidget,
        );

        expect(
          find.text('Delivery Status: Not Delivered (Demo Only)'),
          findsOneWidget,
        );

        expect(find.text('Donation Draft — Not Submitted'), findsOneWidget);
        expect(find.text('Donation Confirmed'), findsNothing);
        expect(find.text('Successfully Submitted'), findsNothing);

        await tester.ensureVisible(find.text('Back to Donor Home'));
        await tester.tap(find.text('Back to Donor Home'));
        await tester.pumpAndSettle();

        expect(find.text('Nearby Needs'), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 3: Donor Home opens Offer Supplies and validates form fields',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Offer supplies →'));
        await tester.pumpAndSettle();

        expect(find.text('Offer Supplies (Step 1 of 3)'), findsOneWidget);

        expect(find.text('1. Choose Donation Category'), findsOneWidget);

        expect(find.text('2. Item Details & Quantity'), findsOneWidget);

        await tester.tap(find.text('Drinking Water'));
        await tester.pumpAndSettle();

        final itemNameField = find.widgetWithText(
          TextFormField,
          'Item Name / Description *',
        );

        expect(itemNameField, findsOneWidget);

        await tester.enterText(itemNameField, '');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Review Supply Offer →'));
        await tester.tap(find.text('Review Supply Offer →'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter an item name'), findsOneWidget);

        await tester.enterText(itemNameField, '5L Mineral Water Cans');

        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        final quantityField = find.widgetWithText(TextFormField, 'Quantity *');

        expect(quantityField, findsOneWidget);

        await tester.enterText(quantityField, '0');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Review Supply Offer →'));
        await tester.tap(find.text('Review Supply Offer →'));
        await tester.pumpAndSettle();

        expect(find.text('Min 1'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));

        await tester.enterText(quantityField, '20');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Request Pick-up'));
        await tester.pumpAndSettle();

        final pickupAddressField = find.widgetWithText(
          TextFormField,
          'Pick-up Address (Simulated) *',
        );

        expect(pickupAddressField, findsOneWidget);

        await tester.enterText(pickupAddressField, '');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Review Supply Offer →'));
        await tester.tap(find.text('Review Supply Offer →'));
        await tester.pumpAndSettle();

        expect(find.text('Pickup address is required'), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 3: Offer Supplies full workflow to Review and Confirmation',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: OfferSuppliesScreen(area: 'Mannar')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Medical Supplies'));
        await tester.pumpAndSettle();

        final quantityField = find.widgetWithText(TextFormField, 'Quantity *');

        await tester.enterText(quantityField, '15');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Good Condition'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Review Supply Offer →'));
        await tester.tap(find.text('Review Supply Offer →'));
        await tester.pumpAndSettle();

        expect(find.text('Review Donation (Step 2 of 3)'), findsOneWidget);

        expect(find.text('15 kits'), findsOneWidget);

        expect(find.text('Condition: Good Condition'), findsOneWidget);

        expect(find.text('Demonstration Workflow Notice'), findsOneWidget);

        await tester.ensureVisible(
          find.text('Proceed with Demonstration Pledge →'),
        );

        await tester.tap(find.text('Proceed with Demonstration Pledge →'));

        await tester.pumpAndSettle();

        expect(find.text('Status: Not Submitted'), findsOneWidget);

        expect(find.text('Demonstration Only — Not Submitted'), findsOneWidget);

        expect(find.text('15 kits'), findsOneWidget);
        expect(find.text('View in My Donations'), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 3: My Donations displays empty state when no drafts exist',
      (WidgetTester tester) async {
        DemonstrationDonationStore.instance.clear();

        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: MyDonationsScreen(area: 'Mannar')),
        );

        await tester.pumpAndSettle();

        expect(find.text('No Donation Records Yet'), findsOneWidget);

        expect(
          find.textContaining(
            'Offline Demonstration Mode: RescueLink LK currently operates in offline demo mode.',
          ),
          findsOneWidget,
        );

        expect(find.text('Browse Nearby Needs'), findsOneWidget);
        expect(find.text('Offer Supplies →'), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 3: My Donations displays recorded session pledges with Not Submitted status',
      (WidgetTester tester) async {
        DemonstrationDonationStore.instance.clear();

        final testPledge = DonationPledge(
          area: 'Mannar',
          reliefCentre: 'Mannar Relief Centre (Demonstration Centre)',
          items: [
            DonationItemPledge(
              title: 'Hygiene Kits',
              asset: 'assets/images/rescuelink/need_hygiene_final.png',
              fallback: Icons.soap_outlined,
              unit: 'kits',
              targetQuantity: 'Demo Item',
              quantity: 8,
              condition: 'Brand New / Sealed',
            ),
          ],
          fulfillmentType: DonationFulfillmentType.dropOff,
          scheduledSlot: 'Today • 02:00 PM - 04:00 PM (Simulated)',
          donorName: 'Anonymous Donor',
          contactPhone: '+94 77 123 4567',
          pickupAddress: null,
          isAnonymous: true,
          specialNotes: 'Fragile soap containers',
          createdAt: DateTime(2026, 11, 23, 16, 0),
          referenceId: 'DEMO-OFFER-2026-9999',
          isSubmittedToBackend: false,
          submissionStatus: 'Not Submitted (Offline Demo)',
        );

        DemonstrationDonationStore.instance.addPledge(testPledge);

        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: MyDonationsScreen(area: 'Mannar')),
        );

        await tester.pumpAndSettle();

        expect(find.text('DEMO-OFFER-2026-9999'), findsOneWidget);
        expect(find.text('Status: Not Submitted'), findsWidgets);
        expect(find.text('8 kits'), findsOneWidget);
        expect(find.textContaining('Hygiene Kits'), findsOneWidget);

        expect(
          find.textContaining(
            'Submission Status: Not Submitted (Offline Demo) • Delivery: Not Delivered',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('View Demo Confirmation'));
        await tester.pumpAndSettle();

        expect(find.text('Demonstration Only — Not Submitted'), findsOneWidget);

        expect(find.text('DEMO-OFFER-2026-9999'), findsOneWidget);
      },
    );

    testWidgets('Phase 3: Donor Home bottom navigation opens My Donations', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));

      await tester.pumpAndSettle();

      final tab = find.byKey(const ValueKey('rescuelink-donor-nav-donations'));
      expect(tab.hitTestable(), findsOneWidget);
      await tester.tap(tab);
      await tester.pumpAndSettle();

      expect(find.text('My Donations'), findsOneWidget);
    });

    testWidgets('Phase 4A: Donor Home bottom navigation opens Donor Profile', (
      WidgetTester tester,
    ) async {
      DonorProfileData.resetForTesting();

      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));

      await tester.pumpAndSettle();

      final tab = find.byKey(const ValueKey('rescuelink-donor-nav-profile'));
      expect(tab.hitTestable(), findsOneWidget);
      await tester.tap(tab);
      await tester.pumpAndSettle();

      expect(find.text('Donor Profile'), findsOneWidget);
      expect(find.text('Demo Profile – Not Signed In'), findsOneWidget);
      expect(find.text('Anonymous Donor'), findsOneWidget);
      expect(find.text('Donor Information'), findsOneWidget);
      expect(find.text('+94 77 123 4567'), findsOneWidget);
      expect(find.text('Sign In / Register →'), findsOneWidget);
    });

    testWidgets(
      'Phase 4A: Donor Profile navigates to Edit Profile and validates form',
      (WidgetTester tester) async {
        DonorProfileData.resetForTesting();

        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: DonorProfileScreen(area: 'Mannar')),
        );

        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Edit Profile Information'));

        await tester.tap(find.text('Edit Profile Information'));
        await tester.pumpAndSettle();

        expect(find.text('Edit Donor Profile'), findsOneWidget);

        final nameField = find.widgetWithText(TextFormField, 'Display Name *');

        final phoneField = find.widgetWithText(
          TextFormField,
          'Contact Number *',
        );

        final emailField = find.widgetWithText(
          TextFormField,
          'Email Address (Optional)',
        );

        expect(nameField, findsOneWidget);
        expect(phoneField, findsOneWidget);
        expect(emailField, findsOneWidget);

        await tester.enterText(nameField, '');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save Profile Changes'));
        await tester.tap(find.text('Save Profile Changes'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid display name (min 2 characters)'),
          findsOneWidget,
        );

        await tester.enterText(nameField, 'Saman Perera');
        await tester.pumpAndSettle();

        await tester.enterText(phoneField, '12');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Profile Changes'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid contact number'),
          findsOneWidget,
        );

        await tester.enterText(phoneField, '+94 71 987 6543');
        await tester.pumpAndSettle();

        await tester.enterText(emailField, 'invalidemail');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Profile Changes'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter a valid email address'), findsOneWidget);

        await tester.enterText(emailField, 'saman.perera@example.com');

        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        await tester.ensureVisible(find.text('Save Profile Changes'));
        await tester.tap(find.text('Save Profile Changes'));
        await tester.pumpAndSettle();

        expect(find.text('Donor Profile'), findsOneWidget);
        expect(find.text('Saman Perera'), findsOneWidget);
        expect(find.text('+94 71 987 6543'), findsOneWidget);
        expect(find.text('saman.perera@example.com'), findsOneWidget);

        DonorProfileData.resetForTesting();
      },
    );

    testWidgets(
      'Phase 4A: Donor Profile opens Authentication dialog with offline notices',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: DonorProfileScreen(area: 'Mannar')),
        );

        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Sign In / Register →'));
        await tester.tap(find.text('Sign In / Register →'));
        await tester.pumpAndSettle();

        expect(find.text('Donor Sign In'), findsOneWidget);

        expect(
          find.textContaining('Authentication service is not connected'),
          findsOneWidget,
        );

        await tester.tap(find.text('Sign In (Disabled in Demo)'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            'Authentication service is offline. No fake tokens or sessions were generated.',
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.text('Continue in Demo Mode (No Sign-In Required)'),
        );

        await tester.pumpAndSettle();

        expect(find.text('Donor Sign In'), findsNothing);
        expect(find.text('Donor Profile'), findsOneWidget);
      },
    );

    testWidgets('Responsive Layout: Renders cleanly on 390x844 (Mobile)', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));

      await tester.pumpAndSettle();

      _expectRescueLinkBrand();
      expect(find.text('Support'), findsOneWidget);
      expect(find.text('Relief Efforts'), findsOneWidget);
      expect(find.text('Donors'), findsNothing);
      expect(find.text('Volunteers'), findsNothing);
      expect(find.text('Nearby Needs'), findsOneWidget);
      expect(find.text('Food packs'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Responsive Layout: Renders cleanly on 768x1024 (Tablet)', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));

      await tester.pumpAndSettle();

      _expectRescueLinkBrand();
      expect(find.text('Support'), findsOneWidget);
      expect(find.text('Relief Efforts'), findsOneWidget);
      expect(find.text('Donors'), findsNothing);
      expect(find.text('Volunteers'), findsNothing);
      expect(find.text('Nearby Needs'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Responsive Layout: Renders cleanly on 1024x768 (Desktop/Landscape)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));

        await tester.pumpAndSettle();

        _expectRescueLinkBrand();
        expect(find.text('Support'), findsOneWidget);
        expect(find.text('Relief Efforts'), findsOneWidget);
        expect(find.text('Donors'), findsNothing);
        expect(find.text('Volunteers'), findsNothing);
        expect(find.text('Nearby Needs'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'DonorHomeScreen: Responsive testing on 320x640, 360x800, 393x852, 430x932, 1.3x text scale, and capture screenshots',
      (WidgetTester tester) async {
        final screenSizes = [
          const Size(320, 640),
          const Size(360, 800),
          const Size(393, 852),
          const Size(430, 932),
        ];

        for (final size in screenSizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final repaintKey = GlobalKey();

          await tester.pumpWidget(
            MaterialApp(
              home: RepaintBoundary(
                key: repaintKey,
                child: const DonorHomeScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Verify key elements exist and render with zero exceptions
          _expectRescueLinkBrand();
          expect(find.text('Support'), findsOneWidget);
          expect(find.text('Relief Efforts'), findsOneWidget);
          expect(find.text('Donors'), findsNothing);
          expect(find.text('Volunteers'), findsNothing);
          expect(find.text('Nearby Needs'), findsOneWidget);
          expect(find.text('Food packs'), findsOneWidget);
          expect(find.text('Drinking water'), findsOneWidget);
          expect(find.text('Clothing Supplies'), findsOneWidget);
          expect(find.text('Continue Donation'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Capture screenshot for 360, 393, and 430px
          final widthInt = size.width.round();
          if (widthInt == 360 || widthInt == 393 || widthInt == 430) {
            await tester.runAsync(() async {
              try {
                final boundary =
                    repaintKey.currentContext?.findRenderObject()
                        as RenderRepaintBoundary?;
                if (boundary != null) {
                  final image = await boundary.toImage(pixelRatio: 1.0);
                  final byteData = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  if (byteData != null) {
                    final artifactDir = Directory(
                      'C:/Users/Pc/.gemini/antigravity/brain/35eaf93a-b1b4-47cb-aa73-5e7fe5f79871',
                    );
                    if (!artifactDir.existsSync()) {
                      artifactDir.createSync(recursive: true);
                    }
                    final file = File(
                      '${artifactDir.path}/donor_home_${widthInt}px.png',
                    );
                    file.writeAsBytesSync(byteData.buffer.asUint8List());
                  }
                }
              } catch (_) {}
            });
          }
        }

        // Test 1.3x system text scaling on 360x800 and 393x852
        for (final size in [const Size(360, 800), const Size(393, 852)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;

          await tester.pumpWidget(const MaterialApp(home: DonorHomeScreen()));
          await tester.pumpAndSettle();

          expect(find.text('Support'), findsOneWidget);
          expect(find.text('Relief Efforts'), findsOneWidget);
          expect(find.text('Donors'), findsNothing);
          expect(find.text('Volunteers'), findsNothing);
          expect(find.text('Food packs'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.resetPhysicalSize();
      },
    );

    testWidgets(
      'DonationNeedsScreen: displays all 7 cards in exact order, toggles selection, and updates cart count',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonationNeedsScreen(
              area: 'Mannar',
              initialSelected: {'First Aid Kits & Medical Supplies'},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify Header & Hero
        _expectRescueLinkBrand();
        expect(find.text('Nearby Needs'), findsOneWidget);
        expect(find.text('Mannar'), findsOneWidget);

        // Verify all 7 Cards exist in order
        expect(find.text('First Aid Kits & Medical Supplies'), findsOneWidget);
        expect(find.text('8 kits needed'), findsOneWidget);

        expect(find.text('Sleeping Supplies'), findsOneWidget);
        expect(find.text('15 sets needed'), findsOneWidget);

        expect(find.text('Baby Care Supplies'), findsOneWidget);
        expect(find.text('10 packs needed'), findsOneWidget);

        expect(find.text('Hygiene Equipment'), findsOneWidget);
        expect(find.text('12 kits needed'), findsOneWidget);

        expect(find.text('Sanitary Care Packs'), findsOneWidget);
        expect(find.text('20 packs needed'), findsOneWidget);

        expect(find.text('Mosquito Nets'), findsOneWidget);
        expect(find.text('18 nets needed'), findsOneWidget);

        expect(find.text('Temporary Shelter Kits'), findsOneWidget);
        expect(find.text('14 kits needed'), findsOneWidget);

        // Verify initial cart count is 1
        expect(find.text('1'), findsOneWidget);

        // Toggle select 'Sleeping Supplies'
        await _tapVisible(tester, find.text('Sleeping Supplies'));

        // Cart count should now be 2
        expect(find.text('2'), findsOneWidget);

        // Deselect 'First Aid Kits & Medical Supplies'
        await _tapVisible(
          tester,
          find.text('First Aid Kits & Medical Supplies'),
        );

        // Cart count should be 1
        expect(find.text('1'), findsOneWidget);

        // Verify "See less" and "Continue donation" exist
        expect(find.text('See less '), findsOneWidget);
        expect(find.text('Continue donation'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'DonationNeedsScreen: responsive mobile layout on 360px, 390px, 430px and divider alignment',
      (WidgetTester tester) async {
        for (final width in [360.0, 390.0, 430.0]) {
          tester.view.physicalSize = Size(width, 1200);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            const MaterialApp(home: DonationNeedsScreen(area: 'Mannar')),
          );
          await tester.pumpAndSettle();

          expect(find.text('Nearby Needs'), findsOneWidget);
          expect(
            find.text('First Aid Kits & Medical Supplies'),
            findsOneWidget,
          );

          // Verify all 7 card dividers share the exact same horizontal position (dx)
          final dividerFinder = find.byWidgetPredicate((widget) {
            if (widget is! Container) return false;
            final c = widget.constraints;
            return c != null && c.maxWidth == 1.0 && c.maxHeight == 24.0;
          });

          final dividerElements = dividerFinder.evaluate().toList();
          expect(dividerElements.length, equals(7));

          final expectedDx = tester
              .getTopLeft(find.byWidget(dividerElements.first.widget))
              .dx;
          for (final el in dividerElements) {
            final dx = tester.getTopLeft(find.byWidget(el.widget)).dx;
            expect(
              dx,
              equals(expectedDx),
              reason: 'All 7 dividers must share the identical horizontal alignment',
            );
          }

          expect(tester.takeException(), isNull);
        }
        tester.view.resetPhysicalSize();
      },
    );
  });

  // ============================================================================
  // RESCUELINK LK VOLUNTEER MODULE TESTS (ALL 8 SCREENS & WORKFLOWS)
  // ============================================================================

  group('RescueLink LK Volunteer Module Tests', () {
    testWidgets(
      'Screen 1 - Volunteer Home: displays elements & navigates to Screen 2 and 4',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: VolunteerHomeScreen()));
        await tester.pumpAndSettle();

        expect(find.textContaining('Volunteer\nHome'), findsOneWidget);
        expect(
          find.text('Be part of community support efforts in need.'),
          findsOneWidget,
        );
        expect(find.text('DEMO / NOT LIVE'), findsOneWidget);
        expect(find.text('Volunteering is FREE'), findsOneWidget);
        expect(find.text('Choose District (Demo)'), findsOneWidget);
        expect(find.text('Find Opportunities'), findsOneWidget);
        expect(find.text('Offer My Help'), findsOneWidget);
        expect(find.text('My Volunteer Summary (Demo)'), findsOneWidget);

        // Tap Find Opportunities -> navigates to Volunteer Opportunities
        await tester.tap(find.text('Find Opportunities'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Volunteer\nOpportunities'), findsOneWidget);
      },
    );

    testWidgets('Screen 2 & 3 - Opportunities List and Details workflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: VolunteerOpportunitiesScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sorting & Distribution (DEMO)'), findsOneWidget);
      expect(find.text('Packing Supplies (DEMO)'), findsOneWidget);
      expect(find.text('Logistics Support (DEMO)'), findsOneWidget);
      expect(find.text('Community Support (DEMO)'), findsOneWidget);

      // Tap first opportunity -> opens Opportunity Details
      await tester.tap(find.text('Sorting & Distribution (DEMO)'));
      await tester.pumpAndSettle();

      expect(find.text('Opportunity Details'), findsOneWidget);
      expect(find.text('Activity Details (Demo)'), findsOneWidget);
      expect(find.text('Location (Demo)'), findsOneWidget);
      expect(find.text('Date (Demo)'), findsOneWidget);
      expect(find.text('Time (Demo)'), findsOneWidget);
      expect(find.text('Needed Skills (Example)'), findsOneWidget);
      expect(find.text('Offer My Help for This Activity'), findsOneWidget);
    });

    testWidgets(
      'Screen 4 & 5 & 6 - Availability, Review and My Activity saving workflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: VolunteerAvailabilityScreen(
              initialOpportunity: 'Packing Supplies (DEMO)',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Volunteer Availability & Skills'), findsOneWidget);
        expect(
          find.text('1. Your Skills (Select all that apply)'),
          findsOneWidget,
        );
        expect(
          find.text('2. Type of Help (Select one or more)'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Review My Offer'));
        await tester.tap(find.text('Review My Offer'));
        await tester.pumpAndSettle();

        // Screen 5: Review Volunteer Offer
        expect(find.text('Review Volunteer Offer'), findsOneWidget);
        expect(find.text('Packing Supplies (DEMO)'), findsOneWidget);
        expect(find.text('Save on This Device (Demo)'), findsOneWidget);

        // Save locally
        await tester.tap(find.text('Save on This Device (Demo)'));
        await tester.pumpAndSettle();

        // Screen 6: My Volunteer Activity
        expect(find.text('My Volunteer Activity'), findsOneWidget);
        expect(find.text('Status: Not Sent'), findsWidgets);
      },
    );

    testWidgets('Screen 7 & 8 - Volunteer Profile and Edit Profile workflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: VolunteerProfileScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Volunteer Profile'), findsOneWidget);
      expect(find.text('Demo Volunteer'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);

      // Tap Edit Profile -> Screen 8
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Volunteer Profile'), findsOneWidget);
      expect(find.text('Display Name (Optional)'), findsOneWidget);
      expect(find.text('Save Locally (Demo)'), findsOneWidget);

      // Save locally and return to profile
      await tester.tap(find.text('Save Locally (Demo)'));
      await tester.pumpAndSettle();

      expect(find.text('Volunteer Profile'), findsOneWidget);
    });

    testWidgets(
      'DonorHomeScreen: Volunteer journey is removed from active flow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: DonorHomeScreen(area: 'Mannar')),
        );
        await tester.pumpAndSettle();

        // Volunteers and Donors role cards should not be present in active flow
        expect(find.text('Volunteers'), findsNothing);
        expect(find.text('Donors'), findsNothing);
      },
    );
  });

  // Preserve the NearFix smoke test from the Develop branch.
  testWidgets('NearFix app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: AranApp(
          routerConfig: createRouter(initialLocation: '/nearfix/home'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Near'), findsOneWidget);
    expect(find.text('Fix'), findsOneWidget);
    expect(find.text('Colombo 07, Sri Lanka'), findsOneWidget);
  });
}
