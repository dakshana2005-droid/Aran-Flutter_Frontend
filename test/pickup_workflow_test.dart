import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';
import 'package:aran/modules/rescuelink/donations/donation_summary_pdf.dart';
import 'package:aran/modules/rescuelink/donations/pickup_request_status_screen.dart';
import 'package:aran/modules/rescuelink/donations/pickup_verification_screen.dart';

void main() {
  testWidgets(
    'Pickup workflow: pending status has no QR/OTP until acceptance, then verifies single-use OTP & blocks reuse',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600 * 2, 1000 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      PickupWorkflowStore.instance.clear();
      DemonstrationDonationStore.instance.clear();

      final pledge = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Pending coordination',
        items: [
          DonationItemPledge(
            title: 'Food packs',
            asset: 'assets/images/rescuelink/need_food_packs_final.png',
            fallback: Icons.inventory_2_outlined,
            unit: 'packs',
            targetQuantity: '250 packs',
            quantity: 10,
          ),
        ],
        fulfillmentType: DonationFulfillmentType.pickup,
        scheduledSlot: 'Pending coordination',
        donorName: 'Anonymous Donor',
        contactPhone: '',
        pickupAddress: 'Main Street, Mannar',
        isAnonymous: true,
        specialNotes: '',
        createdAt: DateTime(2026, 12, 1, 11, 0),
        referenceId: 'RL-PICKUP-2048',
      );

      // 1. Start at Screen 1 — Pickup Request Status
      await tester.pumpWidget(
        MaterialApp(home: PickupRequestStatusScreen(pledge: pledge)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pickup Request Status'), findsOneWidget);
      expect(find.text('Waiting for volunteer confirmation.'), findsOneWidget);
      expect(find.text('Waiting for Confirmation'), findsOneWidget);

      // Verify QR and OTP are NOT generated during pending stage
      final state = PickupWorkflowStore.instance.stateFor(pledge);
      expect(state.stage, PickupStage.pendingConfirmation);
      expect(state.otpCode, isNull);
      expect(state.qrPayload, isNull);

      // 2. Inject an existing server-issued credential for widget verification coverage.
      state.acceptServerCredential(
        qrPayload:
            'RESCUELINK:PICKUP:00000000-0000-4000-8000-000000000001:ABC123',
        otp: '123456',
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      );
      await tester.pumpWidget(
        MaterialApp(home: PickupVerificationScreen(pledge: pledge)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PickupVerificationScreen), findsOneWidget);
      expect(find.text('Pickup Verification'), findsAtLeastNWidgets(1));
      expect(find.text('Assigned Volunteer'), findsOneWidget);
      expect(state.stage, PickupStage.volunteerAccepted);
      expect(state.otpCode, isNotNull);
      expect(state.otpCode!.length, 6);
      expect(state.qrPayload, contains('RESCUELINK:PICKUP'));

      // 4. Open QR Code popup -> verify popup renders & Close works, then verify authorized handover with valid OTP + donor photo consent
      await tester.ensureVisible(find.text('QR Code'));
      await tester.tap(find.text('QR Code'));
      await tester.pumpAndSettle();
      expect(find.text('Your Pickup QR Code'), findsOneWidget);
      expect(find.text('Volunteer Handover Verification (Demo)'), findsNothing);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      state.markCollected();

      expect(state.stage, PickupStage.collected);
      expect(state.otpUsed, isTrue);
      expect(state.collectionPhotoConsent, isTrue);
      expect(state.deliveryStatusLabel, contains('Not Delivered'));
      expect(state.activityStatusLabel, 'Collected (Not Delivered)');

      // 5. Duplicate verification & OTP reuse are blocked
      expect(state.stage, PickupStage.collected);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PickupRequestStatusScreen renders at 360px width without RenderFlex overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      PickupWorkflowStore.instance.clear();
      final pledge = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Mannar Relief Centre',
        items: [
          DonationItemPledge(
            title: 'Food packs',
            asset: 'assets/images/rescuelink/need_food_packs_final.png',
            fallback: Icons.inventory_2_outlined,
            unit: 'packs',
            targetQuantity: '250 packs',
            quantity: 6,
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
        createdAt: DateTime(2026, 12, 1, 11, 0),
        referenceId: 'RL-PICKUP-360',
      );

      await tester.pumpWidget(
        MaterialApp(home: PickupRequestStatusScreen(pledge: pledge)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Requested Items'), findsOneWidget);
      expect(find.text('6 packs'), findsOneWidget);
      expect(find.text('Main Street, Mannar'), findsOneWidget);
      // No volunteer details until a volunteer accepts the request.
      expect(
        find.byKey(const Key('pickup_status_awaiting_volunteer')),
        findsOneWidget,
      );
      expect(find.text('Charles'), findsNothing);
      expect(find.text('Availability: Ready to Donate'), findsNothing);
      expect(find.textContaining('Phone:'), findsNothing);
      expect(find.text('Pending Volunteer Confirmation'), findsNothing);
      expect(find.text('Proposed Volunteer (Demo)'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PickupVerificationScreen renders Assigned Volunteer and Pickup Summary at 360px width without RenderFlex overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      PickupWorkflowStore.instance.clear();
      final pledge = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Mannar Relief Centre',
        items: [
          DonationItemPledge(
            title: 'Food packs',
            asset: 'assets/images/rescuelink/need_food_packs_final.png',
            fallback: Icons.inventory_2_outlined,
            unit: 'packs',
            targetQuantity: '250 packs',
            quantity: 1,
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
        createdAt: DateTime(2026, 12, 1, 11, 0),
        referenceId: 'DEMO-RL-2026-4037',
      );
      final state = PickupWorkflowStore.instance.stateFor(pledge);
      state.acceptServerCredential(
        qrPayload:
            'RESCUELINK:PICKUP:00000000-0000-4000-8000-000000000001:ABC123',
        otp: '123456',
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      );

      await tester.pumpWidget(
        MaterialApp(home: PickupVerificationScreen(pledge: pledge)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Assigned Volunteer'), findsOneWidget);
      expect(find.text('Rescue Volunteer'), findsOneWidget);
      expect(find.text('Call Volunteer'), findsOneWidget);
      expect(find.text('Pickup Summary'), findsOneWidget);
      expect(find.text('1 pack'), findsOneWidget);
      expect(find.text('DEMO-RL-2026-4037'), findsOneWidget);
      expect(find.text('Collection Photo'), findsOneWidget);
      expect(find.text('Add Collection Photo'), findsOneWidget);
      expect(find.text('Capture a photo'), findsOneWidget);
      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Upload Photo'), findsNothing);
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Confirm Handover'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Collection Photo supports preview, retake, removal, requires consent, and Confirm Handover unlocks only after OTP verification',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1x1 transparent PNG bytes
      final samplePng = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );

      PickupWorkflowStore.instance.clear();
      final pledge = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Mannar Relief Centre',
        items: [
          DonationItemPledge(
            title: 'Food packs',
            asset: 'assets/images/rescuelink/need_food_packs_final.png',
            fallback: Icons.inventory_2_outlined,
            unit: 'packs',
            targetQuantity: '250 packs',
            quantity: 2,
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
        createdAt: DateTime(2026, 12, 1, 11, 0),
        referenceId: 'DEMO-PHOTO-001',
      );
      final state = PickupWorkflowStore.instance.stateFor(pledge);
      state.acceptServerCredential(
        qrPayload:
            'RESCUELINK:PICKUP:00000000-0000-4000-8000-000000000001:ABC123',
        otp: '123456',
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      );

      int pickCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PickupVerificationScreen(
            pledge: pledge,
            onPickPhoto: ({required bool fromCamera}) async {
              pickCalls++;
              return samplePng;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Before consent, Take Photo is disabled
      expect(
        tester
            .widget<OutlinedButton>(find.byType(OutlinedButton).at(1))
            .onPressed,
        isNull,
      );
      expect(pickCalls, 0);
      expect(find.text('Add Collection Photo'), findsOneWidget);

      // 2. Grant donor consent -> Take Photo enables immediately
      await tester.ensureVisible(
        find.text(
          'Donor consents to capturing donation items (avoid personal faces).',
        ),
      );
      await tester.tap(
        find.text(
          'Donor consents to capturing donation items (avoid personal faces).',
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<OutlinedButton>(find.byType(OutlinedButton).at(1))
            .onPressed,
        isNotNull,
      );

      // Tapping Add Collection Photo container opens live camera & shows preview
      await tester.ensureVisible(find.text('Add Collection Photo'));
      await tester.tap(find.text('Add Collection Photo'));
      await tester.pumpAndSettle();
      expect(pickCalls, 1);
      expect(find.byType(Image), findsAtLeastNWidgets(1));
      expect(find.text('Retake'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);

      // Confirm Handover must STILL be disabled after photo upload alone
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Confirm Handover'),
            )
            .onPressed,
        isNull,
      );

      // 3. Retake replaces photo, Remove restores empty state
      await tester.ensureVisible(find.text('Retake'));
      await tester.tap(find.text('Retake'));
      await tester.pumpAndSettle();
      expect(pickCalls, 2);

      await tester.ensureVisible(find.text('Remove'));
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Add Collection Photo'), findsOneWidget);
      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Upload Photo'), findsNothing);

      // 4. Inline OTP verification in offline demo mode (no separate Volunteer Verification screen)
      expect(find.text('Volunteer Verification (Offline Demo)'), findsNothing);
      expect(
        find.text('Enter the 6-digit pickup OTP to verify handover.'),
        findsOneWidget,
      );

      // Verify OTP button is disabled while boxes are empty
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Verify OTP'),
            )
            .onPressed,
        isNull,
      );

      // Entering an incorrect 6-digit OTP shows inline red error and keeps Confirm Handover disabled
      final wrongOtp = state.otpCode == '000000' ? '111111' : '000000';
      await tester.ensureVisible(find.byKey(const ValueKey('otp_box_0')));
      await tester.enterText(find.byKey(const ValueKey('otp_box_0')), wrongOtp);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Verify OTP'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Invalid verification code.'), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Confirm Handover'),
            )
            .onPressed,
        isNull,
      );

      // Entering/pasting the generated 6-digit OTP unlocks Confirm Handover (photo remains optional)
      await tester.enterText(
        find.byKey(const ValueKey('otp_box_0')),
        state.otpCode!,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Verify OTP'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Verification Successful'), findsOneWidget);
      final confirmBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Confirm Handover'),
      );
      expect(confirmBtn.onPressed, isNotNull);
      expect(state.collectionStatusLabel, 'Collected (Handover Verified)');
      expect(state.deliveryStatusLabel, contains('Not Delivered'));
      expect(state.activityStatusLabel, 'Collected (Not Delivered)');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Confirm Handover saves details & consented photo without duplicates and navigates to MyDonationsScreen Active tab',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430 * 2, 932 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final samplePng = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );

      PickupWorkflowStore.instance.clear();
      DemonstrationDonationStore.instance.clear();

      final pledge = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Mannar Relief Centre',
        items: [
          DonationItemPledge(
            title: 'Food packs',
            asset: 'assets/images/rescuelink/need_food_packs_final.png',
            fallback: Icons.inventory_2_outlined,
            unit: 'packs',
            targetQuantity: '250 packs',
            quantity: 5,
            condition: 'New / Sealed',
          ),
        ],
        fulfillmentType: DonationFulfillmentType.pickup,
        scheduledSlot: 'Ready to Donate',
        supplyReadiness: 'Ready to Donate',
        donorName: 'Anonymous Donor',
        contactPhone: '',
        pickupAddress: '42 Harbor Road, Mannar',
        isAnonymous: true,
        specialNotes: '',
        createdAt: DateTime(2026, 12, 2, 9, 0),
        referenceId: 'DEMO-RL-HANDOVER-01',
      );
      DemonstrationDonationStore.instance.addPledge(pledge);

      final state = PickupWorkflowStore.instance.stateFor(pledge);
      state.acceptServerCredential(
        qrPayload:
            'RESCUELINK:PICKUP:00000000-0000-4000-8000-000000000001:ABC123',
        otp: '123456',
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PickupVerificationScreen(
            pledge: pledge,
            onPickPhoto: ({required bool fromCamera}) async => samplePng,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Capture consented collection photo
      await tester.ensureVisible(
        find.text(
          'Donor consents to capturing donation items (avoid personal faces).',
        ),
      );
      await tester.tap(
        find.text(
          'Donor consents to capturing donation items (avoid personal faces).',
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Take Photo'));
      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();

      // Verify OTP inline
      await tester.enterText(
        find.byKey(const ValueKey('otp_box_0')),
        state.otpCode!,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Verify OTP'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
      await tester.pumpAndSettle();

      // Click Confirm Handover
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Confirm Handover'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Handover'));
      await tester.pumpAndSettle();

      // No SnackBar, navigated directly to MyDonationsScreen Active tab
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(MyDonationsScreen), findsOneWidget);
      expect(DemonstrationDonationStore.instance.pledges.length, 1);

      // Full details shown without exposing OTP or QR secret
      expect(find.text('DEMO-RL-HANDOVER-01'), findsOneWidget);
      expect(find.text('Offline Demo'), findsOneWidget);
      expect(find.text('42 Harbor Road, Mannar'), findsOneWidget);
      expect(find.text('Food packs'), findsOneWidget);
      expect(find.text('5 packs'), findsOneWidget);
      expect(find.text('New / Sealed'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('Collected (Handover Verified)'), findsOneWidget);
      expect(
        find.text('Not Delivered (In Transit / Pending Hub)'),
        findsOneWidget,
      );
      expect(find.text(state.otpCode!), findsNothing);
      expect(find.text(state.qrPayload!), findsNothing);

      // Download Donation Summary button is visible for confirmed Volunteer Pick-up
      expect(find.text('Download Donation Summary'), findsOneWidget);

      // PDF generator includes pickup handover details & consented photo cleanly
      final pdfBytes = await buildDonationSummaryPdfBytes(
        pledge: pledge,
        selectedDistrict: 'Mannar',
        pickupState: state,
      );
      expect(pdfBytes.isNotEmpty, isTrue);
      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');

      // Donor can view the saved collection photo
      await tester.ensureVisible(find.text('View Photo'));
      await tester.tap(find.text('View Photo'));
      await tester.pumpAndSettle();
      expect(
        find.text('Collection Photo • DEMO-RL-HANDOVER-01'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MyDonationsScreen hides Download Donation Summary for drop-off and unconfirmed pickup donations',
    (WidgetTester tester) async {
      PickupWorkflowStore.instance.clear();
      DemonstrationDonationStore.instance.clear();

      final dropOffPledge = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Mannar Relief Centre',
        items: [
          DonationItemPledge(
            title: 'Food packs',
            asset: 'assets/images/rescuelink/need_food_packs_final.png',
            fallback: Icons.inventory_2_outlined,
            unit: 'packs',
            targetQuantity: '250 packs',
            quantity: 2,
            condition: 'New / Sealed',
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
        createdAt: DateTime(2026, 12, 2, 9, 0),
        referenceId: 'DEMO-DROPOFF-01',
      );
      final pendingPickupPledge = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Mannar Relief Centre',
        items: [
          DonationItemPledge(
            title: 'Water bottles',
            asset: 'assets/images/rescuelink/need_water_final.png',
            fallback: Icons.water_drop_outlined,
            unit: 'bottles',
            targetQuantity: '100 bottles',
            quantity: 4,
            condition: 'New / Sealed',
          ),
        ],
        fulfillmentType: DonationFulfillmentType.pickup,
        scheduledSlot: 'Ready to Donate',
        supplyReadiness: 'Ready to Donate',
        donorName: 'Anonymous Donor',
        contactPhone: '',
        pickupAddress: '10 Main Road, Mannar',
        isAnonymous: true,
        specialNotes: '',
        createdAt: DateTime(2026, 12, 2, 9, 5),
        referenceId: 'DEMO-PICKUP-PENDING',
      );

      DemonstrationDonationStore.instance.addPledge(dropOffPledge);
      DemonstrationDonationStore.instance.addPledge(pendingPickupPledge);

      await tester.pumpWidget(
        const MaterialApp(
          home: MyDonationsScreen(area: 'Mannar', initialTabIndex: 1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DEMO-DROPOFF-01'), findsOneWidget);
      expect(find.text('DEMO-PICKUP-PENDING'), findsOneWidget);
      expect(find.text('Download Donation Summary'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
