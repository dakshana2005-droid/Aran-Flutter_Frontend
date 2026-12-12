import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';
import 'package:aran/modules/rescuelink/donations/pickup_request_status_screen.dart';
import 'package:aran/modules/rescuelink/donations/pickup_verification_screen.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';

void main() {
  testWidgets(
    'Unified MyDonationsScreen matches reference design, filters tabs, routes Track Donation, and has 3 bottom nav items without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      PickupWorkflowStore.instance.clear();

      final pendingPickup = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Mannar Relief Centre (Sample Centre)',
        items: [
          DonationItemPledge(
            title: 'Food packs',
            asset: 'assets/images/rescuelink/need_food_packs_final.png',
            fallback: Icons.inventory_2_outlined,
            unit: 'packs',
            targetQuantity: '250 packs',
            quantity: 4,
            condition: 'Brand New / Sealed',
          ),
        ],
        fulfillmentType: DonationFulfillmentType.pickup,
        scheduledSlot: 'Ready to Donate',
        supplyReadiness: 'Ready to Donate',
        donorName: 'Anonymous Donor',
        contactPhone: '',
        pickupAddress: 'Main Street, Mannar',
        isAnonymous: true,
        specialNotes: '',
        createdAt: DateTime(2026, 12, 1, 20, 11),
        referenceId: 'DEMO-RL-2026-8141',
      );
      PickupWorkflowStore.instance.stateFor(pendingPickup);

      final acceptedPickup = DonationPledge(
        area: 'Jaffna',
        reliefCentre: 'Jaffna Relief Centre',
        items: [
          DonationItemPledge(
            title: 'Drinking water',
            asset: 'assets/images/rescuelink/need_drinking_water_final.png',
            fallback: Icons.water_drop_outlined,
            unit: 'bottles',
            targetQuantity: '300 bottles',
            quantity: 20,
            condition: 'New / Sealed',
          ),
        ],
        fulfillmentType: DonationFulfillmentType.pickup,
        scheduledSlot: 'Ready to Donate',
        supplyReadiness: 'Ready to Donate',
        donorName: 'Anonymous Donor',
        contactPhone: '',
        pickupAddress: 'Temple Road, Jaffna',
        isAnonymous: true,
        specialNotes: '',
        createdAt: DateTime(2026, 12, 1, 14, 0),
        referenceId: 'DEMO-COLLECTED-002',
      );
      final acceptedState = PickupWorkflowStore.instance.stateFor(
        acceptedPickup,
      );
      acceptedState.acceptServerCredential(
        qrPayload:
            'RESCUELINK:PICKUP:00000000-0000-4000-8000-000000000001:ABC123',
        otp: '123456',
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      );

      final deliveredDropoff = DonationPledge(
        area: 'Galle',
        reliefCentre: 'Galle Relief Centre',
        items: [
          DonationItemPledge(
            title: 'Blankets',
            asset: 'assets/images/rescuelink/need_blankets_final.png',
            fallback: Icons.bed_outlined,
            unit: 'pieces',
            targetQuantity: '100 pieces',
            quantity: 5,
            condition: 'Clean / Usable',
          ),
        ],
        fulfillmentType: DonationFulfillmentType.dropOff,
        scheduledSlot: 'Ready to Donate',
        supplyReadiness: 'Ready to Donate',
        donorName: 'Anonymous Donor',
        contactPhone: '',
        pickupAddress: null,
        isAnonymous: true,
        specialNotes: '',
        createdAt: DateTime(2026, 12, 1, 10, 0),
        referenceId: 'RL-HIST-003',
        isSubmittedToBackend: true,
        submissionStatus: 'Delivered',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MyDonationsScreen(
            area: 'Mannar',
            customPledges: [
              pendingPickup,
              acceptedPickup,
              deliveredDropoff,
              pendingPickup, // duplicate referenceId should be deduplicated
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 1. Bottom navigation has 3 items (Home, Donations, Profile) and no Activity
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Activity'), findsNothing);

      // 2. Only the Active and History tabs exist (the "Donations" tab was
      // removed); Active opens first, with the reference layout.
      expect(find.text('Donations'), findsOneWidget); // bottom nav only
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('DEMO-RL-2026-8141'), findsOneWidget);
      expect(find.text('Mannar Relief Centre'), findsOneWidget);
      expect(find.text('Food packs'), findsOneWidget);
      expect(find.text('Brand New / Sealed'), findsOneWidget);
      expect(find.text('4 packs'), findsOneWidget);

      // Removed UI must not appear
      expect(find.textContaining('Offline drafts'), findsNothing);
      expect(find.text('Offer More Supplies'), findsNothing);
      expect(find.text('View Pickup Status'), findsNothing);
      expect(find.textContaining('Sample Centre'), findsNothing);

      // 3. Active tab shows ongoing donations and Track Donation button
      await tester.tap(find.text('Active'));
      await tester.pumpAndSettle();

      expect(find.text('DEMO-RL-2026-8141'), findsOneWidget);
      expect(find.text('DEMO-COLLECTED-002'), findsOneWidget);
      expect(find.text('RL-HIST-003'), findsNothing);
      expect(find.text('Track Donation'), findsNWidgets(2));

      // Tapping Track Donation on pending pickup opens PickupRequestStatusScreen
      await tester.tap(find.text('Track Donation').first);
      await tester.pumpAndSettle();
      expect(find.byType(PickupRequestStatusScreen), findsOneWidget);
      tester.takeException();

      // Return to Active tab and tap Track Donation on accepted pickup -> PickupVerificationScreen
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Track Donation').last);
      await tester.tap(find.text('Track Donation').last);
      await tester.pumpAndSettle();
      expect(find.byType(PickupVerificationScreen), findsOneWidget);
      tester.takeException();

      await tester.pageBack();
      await tester.pumpAndSettle();

      // 4. History tab shows delivered donation only, read-only (no Track Donation)
      await tester.ensureVisible(find.text('History'));
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(find.text('RL-HIST-003'), findsOneWidget);
      expect(find.text('DEMO-RL-2026-8141'), findsNothing);
      expect(find.text('DEMO-COLLECTED-002'), findsNothing);
      expect(find.text('Track Donation'), findsNothing);
    },
  );

  testWidgets(
    'History tab shows clean empty state when no history records exist',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MyDonationsScreen(
            area: 'Mannar',
            customPledges: [],
            initialTabIndex: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No donation history yet.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Donor pages follow the RescueLink profile language (Tamil / Sinhala)',
    (WidgetTester tester) async {
      addTearDown(() => RescueProfileRepository.instance.reset());
      await tester.pumpWidget(
        const MaterialApp(
          home: MyDonationsScreen(area: 'Mannar', customPledges: []),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('No Active Donations'), findsOneWidget);

      RescueProfileRepository.instance.setLanguage('Tamil');
      await tester.pumpAndSettle();
      expect(find.text('செயலில்'), findsOneWidget);
      expect(find.text('வரலாறு'), findsOneWidget);
      expect(find.text('செயலில் உள்ள நன்கொடைகள் இல்லை'), findsOneWidget);
      expect(find.text('No Active Donations'), findsNothing);

      RescueProfileRepository.instance.setLanguage('Sinhala');
      await tester.pumpAndSettle();
      expect(find.text('සක්‍රිය'), findsOneWidget);
      expect(find.text('ඉතිහාසය'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
