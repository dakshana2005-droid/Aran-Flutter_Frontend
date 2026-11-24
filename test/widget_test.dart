import 'package:aran/main.dart';
import 'package:aran/app/app.dart' show AranApp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';
import 'package:aran/modules/rescuelink/donations/donor_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Legacy Demo Smoke Tests', () {
    testWidgets('Counter increments smoke test on MyHomePage', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MyHomePage(title: 'Flutter Demo Home Page'),
        ),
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
  });

  group('RescueLink LK Donor Module Workflow Tests', () {
    testWidgets('Donor Home displays items, area, and allows selection toggle', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: DonorHomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nearby Needs'), findsOneWidget);
      expect(find.text('Food packs'), findsOneWidget);
      expect(find.text('Drinking water'), findsOneWidget);
      expect(find.text('Clothing Supplies'), findsOneWidget);

      await tester.tap(find.text('Food packs'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Drinking water'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Clothing Supplies'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          RegExp(r'Continue donation', caseSensitive: false),
        ),
        findsOneWidget,
      );
    });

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

        expect(
          find.text('Donation Details (Step 1 of 3)'),
          findsOneWidget,
        );
        expect(find.text('Food packs'), findsOneWidget);
        expect(find.text('Drinking water'), findsOneWidget);

        final quantityFields = find.byType(TextFormField);
        expect(quantityFields, findsWidgets);

        await tester.enterText(quantityFields.first, '0');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Review Donation →'));
        await tester.tap(find.text('Review Donation →'));
        await tester.pumpAndSettle();

        expect(find.text('Min 1'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));

        await tester.enterText(quantityFields.first, '');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Review Donation →'));
        await tester.pumpAndSettle();

        expect(find.text('Required'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));

        await tester.enterText(quantityFields.first, '15');
        await tester.pumpAndSettle();

        expect(find.text('Brand New / Sealed'), findsWidgets);
        expect(find.text('Good Condition'), findsWidgets);

        await tester.tap(find.text('Good Condition').first);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('100% Free of Charges'),
          findsOneWidget,
        );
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
              selectedItemTitles: ['Food packs'],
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

        await tester.ensureVisible(find.text('Review Donation →'));
        await tester.tap(find.text('Review Donation →'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a pickup address in Mannar.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Full Workflow: Details -> Review -> Confirmation (Not Submitted)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorHomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.textContaining(
            RegExp(r'Continue donation', caseSensitive: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Donation Details (Step 1 of 3)'),
          findsOneWidget,
        );

        final quantityFields = find.byType(TextFormField);

        await tester.enterText(quantityFields.first, '25');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Review Donation →'));
        await tester.tap(find.text('Review Donation →'));
        await tester.pumpAndSettle();

        expect(
          find.text('Review Donation (Step 2 of 3)'),
          findsOneWidget,
        );

        expect(find.text('25 packs'), findsOneWidget);

        expect(
          find.text('Demonstration Workflow Notice'),
          findsOneWidget,
        );

        expect(
          find.textContaining('Zero-Charges Policy'),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.text('Proceed with Demonstration Pledge →'),
        );

        await tester.tap(
          find.text('Proceed with Demonstration Pledge →'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Status: Not Submitted'), findsOneWidget);
        expect(find.text('25 packs'), findsOneWidget);

        expect(
          find.text('Demonstration Only — Not Submitted'),
          findsOneWidget,
        );

        expect(
          find.text('Submission Status: Not Submitted (Offline Demo)'),
          findsOneWidget,
        );

        expect(
          find.text('Delivery Status: Not Delivered (Demo Only)'),
          findsOneWidget,
        );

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

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorHomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Offer supplies →'));
        await tester.pumpAndSettle();

        expect(
          find.text('Offer Supplies (Step 1 of 3)'),
          findsOneWidget,
        );

        expect(
          find.text('1. Choose Donation Category'),
          findsOneWidget,
        );

        expect(
          find.text('2. Item Details & Quantity'),
          findsOneWidget,
        );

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

        expect(
          find.text('Please enter an item name'),
          findsOneWidget,
        );

        await tester.enterText(
          itemNameField,
          '5L Mineral Water Cans',
        );

        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        final quantityField = find.widgetWithText(
          TextFormField,
          'Quantity *',
        );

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

        expect(
          find.text('Pickup address is required'),
          findsOneWidget,
        );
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
          const MaterialApp(
            home: OfferSuppliesScreen(area: 'Mannar'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Medical Supplies'));
        await tester.pumpAndSettle();

        final quantityField = find.widgetWithText(
          TextFormField,
          'Quantity *',
        );

        await tester.enterText(quantityField, '15');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Good Condition'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Review Supply Offer →'));
        await tester.tap(find.text('Review Supply Offer →'));
        await tester.pumpAndSettle();

        expect(
          find.text('Review Donation (Step 2 of 3)'),
          findsOneWidget,
        );

        expect(find.text('15 kits'), findsOneWidget);

        expect(
          find.text('Condition: Good Condition'),
          findsOneWidget,
        );

        expect(
          find.text('Demonstration Workflow Notice'),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.text('Proceed with Demonstration Pledge →'),
        );

        await tester.tap(
          find.text('Proceed with Demonstration Pledge →'),
        );

        await tester.pumpAndSettle();

        expect(find.text('Status: Not Submitted'), findsOneWidget);

        expect(
          find.text('Demonstration Only — Not Submitted'),
          findsOneWidget,
        );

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
          const MaterialApp(
            home: MyDonationsScreen(area: 'Mannar'),
          ),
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
              asset: 'assets/images/hygiene_equipment.png',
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
          const MaterialApp(
            home: MyDonationsScreen(area: 'Mannar'),
          ),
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

        expect(
          find.text('Demonstration Only — Not Submitted'),
          findsOneWidget,
        );

        expect(find.text('DEMO-OFFER-2026-9999'), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 3: Donor Home bottom navigation opens My Donations',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorHomeScreen(),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.fact_check_outlined));
        await tester.pumpAndSettle();

        expect(find.text('My Donations'), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 4A: Donor Home bottom navigation opens Donor Profile',
      (WidgetTester tester) async {
        DonorProfileData.resetForTesting();

        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorHomeScreen(),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.person_outline_rounded));
        await tester.pumpAndSettle();

        expect(find.text('Donor Profile'), findsOneWidget);
        expect(find.text('Demo Profile – Not Signed In'), findsOneWidget);
        expect(find.text('Anonymous Donor'), findsOneWidget);
        expect(find.text('Donor Information'), findsOneWidget);
        expect(find.text('+94 77 123 4567'), findsOneWidget);
        expect(find.text('Sign In / Register →'), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 4A: Donor Profile navigates to Edit Profile and validates form',
      (WidgetTester tester) async {
        DonorProfileData.resetForTesting();

        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorProfileScreen(area: 'Mannar'),
          ),
        );

        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.text('Edit Profile Information'),
        );

        await tester.tap(find.text('Edit Profile Information'));
        await tester.pumpAndSettle();

        expect(find.text('Edit Donor Profile'), findsOneWidget);

        final nameField = find.widgetWithText(
          TextFormField,
          'Display Name *',
        );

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

        expect(
          find.text('Please enter a valid email address'),
          findsOneWidget,
        );

        await tester.enterText(
          emailField,
          'saman.perera@example.com',
        );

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
          const MaterialApp(
            home: DonorProfileScreen(area: 'Mannar'),
          ),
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

    testWidgets(
      'Responsive Layout: Renders cleanly on 390x844 (Mobile)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorHomeScreen(),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('RescueLink '), findsOneWidget);
        expect(find.text('Support'), findsOneWidget);
        expect(find.text('Relief Efforts'), findsOneWidget);
        expect(find.text('Donors'), findsOneWidget);
        expect(find.text('Volunteers'), findsOneWidget);
        expect(find.text('Nearby Needs'), findsOneWidget);
        expect(find.text('Food packs'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Responsive Layout: Renders cleanly on 768x1024 (Tablet)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorHomeScreen(),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('RescueLink '), findsOneWidget);
        expect(find.text('Support'), findsOneWidget);
        expect(find.text('Relief Efforts'), findsOneWidget);
        expect(find.text('Donors'), findsOneWidget);
        expect(find.text('Volunteers'), findsOneWidget);
        expect(find.text('Nearby Needs'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Responsive Layout: Renders cleanly on 1024x768 (Desktop/Landscape)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: DonorHomeScreen(),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('RescueLink '), findsOneWidget);
        expect(find.text('Support'), findsOneWidget);
        expect(find.text('Relief Efforts'), findsOneWidget);
        expect(find.text('Donors'), findsOneWidget);
        expect(find.text('Volunteers'), findsOneWidget);
        expect(find.text('Nearby Needs'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  // Preserve the NearFix smoke test from the Develop branch.

  testWidgets('NearFix app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AranApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Near'), findsOneWidget);
    expect(find.text('Fix'), findsOneWidget);
    expect(find.text('Colombo 07, Sri Lanka'), findsOneWidget);
  });
}