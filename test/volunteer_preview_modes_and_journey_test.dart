import 'dart:convert';

import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_active_delivery_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_application_approved_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_collection_confirmed_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_confirm_delivery_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_delivery_completed_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_donor_pickup_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_pickup_identity_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_task_details_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_verify_pickup_screen.dart';
import 'package:aran/rescuelink_volunteer_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    VolunteerPickupVerificationSessionStore.instance.clear();
    VolunteerDeliveryVerificationSessionStore.instance.clear();
  });

  final previewPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  Future<void> completeRegistrationFlow(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('volunteer_otp_box_0')),
      '123456',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('volunteer_otp_verify_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
      const Offset(0, -220),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jaffna'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
      const Offset(0, -220),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nallur'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('volunteer_current_address_field')),
      '12 Temple Road, Nallur',
    );
    final contactName = find.byKey(
      const Key('volunteer_emergency_name_field_0'),
    );
    await tester.ensureVisible(contactName);
    await tester.enterText(contactName, 'Kala Kumar');
    final relDropdown = find.byKey(
      const Key('volunteer_emergency_relationship_dropdown_0'),
    );
    await tester.ensureVisible(relDropdown);
    await tester.tap(relDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mother'));
    await tester.pumpAndSettle();

    final ecPhone = find.byKey(
      const Key('volunteer_emergency_phone_field_0'),
    );
    await tester.ensureVisible(ecPhone);
    await tester.enterText(ecPhone, '0771234567');
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('volunteer_continue_button')),
    );
    await tester.tap(find.byKey(const Key('volunteer_continue_button')));
    await tester.pumpAndSettle();

    // Step 2: Skills & availability
    await tester.tap(
      find.byKey(const Key('volunteer_skill_chip_First aid / Medical')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('volunteer_skill_chip_Driving')),
    );
    await tester.pumpAndSettle();
    final vehicleField = find.byKey(
      const Key('volunteer_skills_vehicle_field'),
    );
    await tester.ensureVisible(vehicleField);
    await tester.enterText(vehicleField, 'Three-wheeler');
    await tester.pumpAndSettle();
    final availPill = find.byKey(
      const Key('volunteer_availability_pill_Anytime'),
    );
    await tester.ensureVisible(availPill);
    await tester.tap(availPill);
    await tester.pumpAndSettle();
    final distPill = find.byKey(
      const Key('volunteer_travel_pill_Up to 25 km'),
    );
    await tester.ensureVisible(distPill);
    await tester.tap(distPill);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('volunteer_continue_button')),
    );
    await tester.tap(find.byKey(const Key('volunteer_continue_button')));
    await tester.pumpAndSettle();

    // Step 3: Identity verification & submit
    await tester.enterText(
      find.byKey(const Key('volunteer_document_number_field')),
      '200012345678',
    );
    final frontCard = find.byKey(const Key('volunteer_doc_front_card'));
    await tester.ensureVisible(frontCard);
    await tester.tap(frontCard);
    await tester.pumpAndSettle();
    final backCard = find.byKey(const Key('volunteer_doc_back_card'));
    await tester.ensureVisible(backCard);
    await tester.tap(backCard);
    await tester.pumpAndSettle();
    final takeFaceBtn = find.byKey(
      const Key('volunteer_take_face_photo_button'),
    );
    await tester.ensureVisible(takeFaceBtn);
    await tester.tap(takeFaceBtn);
    await tester.pumpAndSettle();
    final confirmBox = find.byKey(
      const Key('volunteer_confirmation_checkbox'),
    );
    await tester.ensureVisible(confirmBox);
    await tester.tap(confirmBox);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('volunteer_submit_button')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  VolunteerApplicationRecord buildApprovedVolunteer() {
    return VolunteerApplicationRecord(
      applicationId: 'APP-GPS-01',
      applicantName: 'Suresh Kumar',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['first_aid'],
      availability: 'anytime',
      travelDistance: 'up_to_25_km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: DateTime(2026, 12, 1, 9, 0),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'VOL-1024',
      approvedAt: DateTime(2026, 12, 2, 10, 0),
      hasApprovedVolunteerRole: true,
    );
  }

  VolunteerTaskItem buildPickupDeliveryTask() {
    return const VolunteerTaskItem(
      id: 'task-gps-01',
      referenceCode: 'Task DN-4082',
      title: 'Food packs',
      generalArea: 'Nallur',
      category: VolunteerTaskCategory.donationPickup,
      distanceLabel: '1.4 km',
      timeAgoLabel: '5 min ago',
      quantityAndWeightLabel: '20 food packs · about 10 kg',
      priority: VolunteerTaskPriority.urgent,
      deliveryMethod: VolunteerDeliveryMethod.localDelivery,
      requiredSkills: ['first_aid'],
      pickupWindowLabel: 'Today, 10 AM – 12 PM',
      protectedDonorName: 'R. Thivakaran',
      protectedPickupAddress: '18 Temple Road, Nallur',
      protectedDropoffAddress: 'Jaffna Relief Centre',
      deliveryDestinationName: 'Jaffna Relief Centre',
      deliveryDestinationAddress: 'Hospital Road, Jaffna',
      deliveryDestinationLatitude: 9.6685,
      deliveryDestinationLongitude: 80.0205,
      protectedRecipientName: 'R. Anushan',
      protectedContactPhone: '077 456 7890',
      pickupLatitude: 9.6615,
      pickupLongitude: 80.0255,
      pickupStage: VolunteerPickupStage.accepted,
      isAssigned: true,
      status: VolunteerTaskStatus.assigned,
    );
  }

  testWidgets(
    'Default Mobile Preview Mode hides DEV sidebar, centers phone frame on desktop, and does not auto-approve',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        RescueLinkVolunteerPreviewApp(
          nowProvider: () => DateTime(2026, 12, 7, 11, 0),
          onPickDocumentImage: (side) async => VolunteerPickedImage(
            bytes: previewPng,
            fileName: 'preview_${side.name}.png',
            mimeType: 'image/png',
          ),
          onCaptureFacePhoto: () async => VolunteerPickedImage(
            bytes: previewPng,
            fileName: 'preview_face.png',
            mimeType: 'image/png',
            isSimulated: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await completeRegistrationFlow(tester);

      // DEV sidebar is hidden by default even after submission on 1280px desktop
      expect(find.byKey(const Key('volunteer_preview_dev_sidebar')), findsNothing);
      expect(find.byType(VolunteerApplicationApprovedScreen), findsNothing);

      // Phone frame (393px) is centered horizontally in the 1280px viewport
      final frameRect = tester.getRect(find.byType(Scaffold).first);
      expect(frameRect.width, closeTo(393.0, 0.5));
      expect(frameRect.center.dx, closeTo(640.0, 1.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Simulated Mobile Journey Mode completes full end-to-end local delivery flow without DEV sidebar',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fixedNow = DateTime(2026, 12, 7, 11, 0);
      await tester.pumpWidget(
        RescueLinkVolunteerPreviewApp(
          simulateJourney: true,
          nowProvider: () => fixedNow,
          onPickDocumentImage: (side) async => VolunteerPickedImage(
            bytes: previewPng,
            fileName: 'preview_${side.name}.png',
            mimeType: 'image/png',
          ),
          onCaptureFacePhoto: () async => VolunteerPickedImage(
            bytes: previewPng,
            fileName: 'preview_face.png',
            mimeType: 'image/png',
            isSimulated: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await completeRegistrationFlow(tester);

      // Wait for simulated admin approval timer in simulateJourney mode
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // DEV sidebar remains hidden throughout
      expect(find.byKey(const Key('volunteer_preview_dev_sidebar')), findsNothing);
      expect(find.byType(VolunteerApplicationApprovedScreen), findsOneWidget);

      // Open Volunteer Dashboard
      await tester.tap(find.byKey(const Key('volunteer_open_dashboard_button')));
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);

      // Go Online & open Task Details -> Accept task -> Donor Pickup
      await tester.tap(
        find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
        const Offset(260, 0),
      );
      await tester.pumpAndSettle();

      final viewTask1 = find.byKey(
        const Key('volunteer_dashboard_view_task_preview_task_1'),
      );
      await tester.ensureVisible(viewTask1);
      await tester.tap(viewTask1);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerTaskDetailsScreen), findsOneWidget);

      final acceptBtn = find.byKey(const Key('volunteer_task_accept_button'));
      await tester.ensureVisible(acceptBtn);
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerDonorPickupScreen), findsOneWidget);

      // Tap Navigate to pickup -> simulated ~40m GPS updates Screen 18 to Screen 19 (does NOT auto-navigate to Screen 20)
      await tester.ensureVisible(
        find.byKey(const Key('volunteer_donor_pickup_navigate_button')),
      );
      await tester.tap(
        find.byKey(const Key('volunteer_donor_pickup_navigate_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerDonorPickupScreen), findsOneWidget);
      expect(find.byType(VolunteerPickupIdentityScreen), findsNothing);
      expect(
        find.byKey(const Key('volunteer_donor_pickup_arrival_badge')),
        findsOneWidget,
      );
      expect(find.textContaining('40 m'), findsOneWidget);
      expect(find.text('Navigate again'), findsOneWidget);

      final iveArrivedBtn = find.byKey(
        const Key('volunteer_donor_pickup_arrived_button'),
      );
      expect(iveArrivedBtn, findsOneWidget);
      await tester.ensureVisible(iveArrivedBtn);
      await tester.tap(iveArrivedBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerPickupIdentityScreen), findsOneWidget);

      // Next: Enter donor code -> Verify Pickup (123456 + quantity confirmation)
      final nextCodeBtn = find.byKey(
        const Key('volunteer_pickup_next_enter_code_button'),
      );
      await tester.ensureVisible(nextCodeBtn);
      await tester.tap(nextCodeBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerVerifyPickupScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('volunteer_verify_code_box_0')),
        '123456',
      );
      await tester.pump();
      final qtyCheckbox = find.byKey(
        const Key('volunteer_verify_quantity_checkbox'),
      );
      await tester.ensureVisible(qtyCheckbox);
      await tester.tap(qtyCheckbox);
      await tester.pump();
      final confirmCollectionBtn = find.byKey(
        const Key('volunteer_verify_confirm_collection_button'),
      );
      await tester.ensureVisible(confirmCollectionBtn);
      await tester.tap(confirmCollectionBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);

      // Start Delivery -> Active Delivery
      final startDeliveryBtn = find.byKey(
        const Key('volunteer_collected_start_delivery_button'),
      );
      await tester.ensureVisible(startDeliveryBtn);
      await tester.tap(startDeliveryBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerActiveDeliveryScreen), findsOneWidget);

      // Start navigation -> simulated delivery GPS arrives within 100m -> Arrived at destination -> Confirm Delivery
      final startNavBtn = find.byKey(
        const Key('volunteer_active_delivery_start_navigation_button'),
      );
      await tester.ensureVisible(startNavBtn);
      await tester.tap(startNavBtn);
      await tester.pumpAndSettle();

      final arrivedDestBtn = find.byKey(
        const Key('volunteer_active_delivery_arrived_button'),
      );
      await tester.ensureVisible(arrivedDestBtn);
      await tester.tap(arrivedDestBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerConfirmDeliveryScreen), findsOneWidget);

      // Verify Recipient (123456 + quantity confirmation) -> Delivery Completed -> Back to Home
      await tester.enterText(
        find.byKey(const Key('volunteer_confirm_delivery_code_box_0')),
        '123456',
      );
      await tester.pump();
      final deliveryQtyCheckbox = find.byKey(
        const Key('volunteer_confirm_delivery_quantity_checkbox'),
      );
      await tester.ensureVisible(deliveryQtyCheckbox);
      await tester.tap(deliveryQtyCheckbox);
      await tester.pump();
      final submitDeliveryBtn = find.byKey(
        const Key('volunteer_confirm_delivery_submit_button'),
      );
      await tester.ensureVisible(submitDeliveryBtn);
      await tester.tap(submitDeliveryBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerDeliveryCompletedScreen), findsOneWidget);

      // Allow any transient preview navigation SnackBar to dismiss before tapping Back to home
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final backToHomeBtn = find.byKey(
        const Key('volunteer_delivered_back_to_home_button'),
      );
      await tester.ensureVisible(backToHomeBtn);
      await tester.tap(backToHomeBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerDeliveryCompletedScreen), findsNothing);
      expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);
      expect(find.byKey(const Key('volunteer_preview_dev_sidebar')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Donor Pickup & Active Delivery handle stale/denied GPS and allow localized Retry to verify fresh location',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime(2026, 12, 7, 11, 30);
      var pickupLookupCount = 0;

      // 1. Donor Pickup: initial stale GPS shows Retry; tapping Retry fetches fresh valid GPS & transitions to Identity
      await tester.pumpWidget(
        MaterialApp(
          home: VolunteerDonorPickupScreen(
            applicationRecord: buildApprovedVolunteer(),
            task: buildPickupDeliveryTask(),
            nowProvider: () => now,
            onDetectPickupLocation: () async {
              pickupLookupCount++;
              if (pickupLookupCount == 1) {
                return VolunteerPickupLocationSample(
                  latitude: 9.6615,
                  longitude: 80.0255,
                  accuracyMeters: 10,
                  recordedAt: now.subtract(const Duration(minutes: 5)), // stale
                );
              }
              return VolunteerPickupLocationSample(
                latitude: 9.6615,
                longitude: 80.0255,
                accuracyMeters: 10,
                recordedAt: now,
              );
            },
            onMarkArrived: (task) async => task.copyWith(
              pickupStage: VolunteerPickupStage.arrived,
              arrivedAt: now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('volunteer_donor_pickup_gps_issue_text')),
        findsOneWidget,
      );
      final pickupRetryBtn = find.byKey(
        const Key('volunteer_donor_pickup_retry_gps_button'),
      );
      expect(pickupRetryBtn, findsOneWidget);
      await tester.ensureVisible(pickupRetryBtn);
      await tester.tap(pickupRetryBtn);
      await tester.pumpAndSettle();
      final pickupArrivedBtn = find.byKey(
        const Key('volunteer_donor_pickup_arrived_button'),
      );
      expect(pickupArrivedBtn, findsOneWidget);
      await tester.ensureVisible(pickupArrivedBtn);
      await tester.tap(pickupArrivedBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerPickupIdentityScreen), findsOneWidget);

      // 2. Active Delivery: denied GPS shows Retry; tapping Retry fetches fresh valid GPS & enables Arrived at destination
      var deliveryLookupCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('active_delivery_retry_app'),
          home: VolunteerActiveDeliveryScreen(
            applicationRecord: buildApprovedVolunteer(),
            task: buildPickupDeliveryTask().copyWith(
              pickupStage: VolunteerPickupStage.collected,
              deliveryStage: VolunteerDeliveryStage.onTheWay,
            ),
            nowProvider: () => now,
            onDetectDeliveryLocation: () async {
              deliveryLookupCount++;
              if (deliveryLookupCount == 1) {
                return const VolunteerPickupLocationSample(
                  isPermissionDenied: true,
                );
              }
              return VolunteerPickupLocationSample(
                latitude: 9.6685,
                longitude: 80.0205,
                accuracyMeters: 10,
                recordedAt: now,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final deliveryRetryBtn = find.byKey(
        const Key('volunteer_active_delivery_retry_gps_button'),
      );
      expect(deliveryRetryBtn, findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const Key('volunteer_active_delivery_arrived_button')),
            )
            .onPressed,
        isNull,
      );

      await tester.ensureVisible(deliveryRetryBtn);
      await tester.tap(deliveryRetryBtn);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const Key('volunteer_active_delivery_arrived_button')),
            )
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PREVIEW-4091 rejects 123455 below OTP boxes without already-collected error, accepts 123456 to Collection Confirmed -> Active Delivery, and resets cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        RescueLinkVolunteerPreviewApp(
          showDevControls: true,
          onPickDocumentImage: (side) async => VolunteerPickedImage(
            bytes: previewPng,
            fileName: 'preview_${side.name}.png',
            mimeType: 'image/png',
          ),
          onCaptureFacePhoto: () async => VolunteerPickedImage(
            bytes: previewPng,
            fileName: 'preview_face.png',
            mimeType: 'image/png',
            isSimulated: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Complete registration and open Volunteer Dashboard via DEV sidebar
      await completeRegistrationFlow(tester);
      await tester.tap(
        find.byKey(const Key('volunteer_preview_simulate_approval_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('volunteer_open_dashboard_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);

      // Go Online on Dashboard
      await tester.tap(
        find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
        const Offset(260, 0),
      );
      await tester.pumpAndSettle();

      // 2. Accept fresh task PREVIEW-4091 (preview_task_2)
      final viewTask2 = find.byKey(
        const Key('volunteer_dashboard_view_task_preview_task_2'),
      );
      await tester.ensureVisible(viewTask2);
      await tester.tap(viewTask2);
      await tester.pumpAndSettle();
      final acceptBtn = find.byKey(const Key('volunteer_task_accept_button'));
      await tester.ensureVisible(acceptBtn);
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();

      // 3. Simulate Within 100m Arrival -> Continue to Identity -> Enter donor code
      await tester.tap(
        find.byKey(const Key('volunteer_preview_simulate_arrival_button')),
      );
      await tester.pumpAndSettle();
      final pickupContinueBtn = find.byKey(
        const Key('volunteer_donor_pickup_arrived_button'),
      );
      await tester.ensureVisible(pickupContinueBtn);
      await tester.tap(pickupContinueBtn);
      await tester.pumpAndSettle();
      final enterCodeBtn = find.byKey(
        const Key('volunteer_pickup_next_enter_code_button'),
      );
      await tester.ensureVisible(enterCodeBtn);
      await tester.tap(enterCodeBtn);
      await tester.pumpAndSettle();

      expect(find.byType(VolunteerVerifyPickupScreen), findsOneWidget);
      expect(find.textContaining('PREVIEW-4091'), findsOneWidget);

      // 4. Enter incorrect code 123455 + confirm quantity -> shows inline error below OTP boxes (NO SnackBar, NO already-collected)
      await tester.enterText(
        find.byKey(const Key('volunteer_verify_code_box_0')),
        '123455',
      );
      await tester.pumpAndSettle();
      final qtyCheckbox = find.byKey(
        const Key('volunteer_verify_quantity_checkbox'),
      );
      await tester.ensureVisible(qtyCheckbox);
      await tester.tap(qtyCheckbox);
      await tester.pump();
      final confirmBtn = find.byKey(
        const Key('volunteer_verify_confirm_collection_button'),
      );
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Collection has already been verified and confirmed for this task.'),
        findsNothing,
      );
      expect(
        find.byKey(const Key('volunteer_verify_code_error_text')),
        findsOneWidget,
      );
      expect(find.text('Incorrect code · 2 tries left'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      // 5. Enter correct code 123456 -> navigates to Collection Confirmed -> Start delivery -> Active Delivery
      await tester.enterText(
        find.byKey(const Key('volunteer_verify_code_box_0')),
        '123456',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
      final startDeliveryBtn = find.byKey(
        const Key('volunteer_collected_start_delivery_button'),
      );
      await tester.ensureVisible(startDeliveryBtn);
      await tester.tap(startDeliveryBtn);
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerActiveDeliveryScreen), findsOneWidget);

      // 6. Reset Preview Flow -> re-accepting PREVIEW-4091 works cleanly again without stale already-collected state
      await tester.tap(find.text('Reset Preview Flow'));
      await tester.pumpAndSettle();
      await completeRegistrationFlow(tester);
      await tester.tap(
        find.byKey(const Key('volunteer_preview_simulate_approval_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('volunteer_open_dashboard_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
        const Offset(260, 0),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('volunteer_dashboard_view_task_preview_task_2')),
      );
      await tester.tap(
        find.byKey(const Key('volunteer_dashboard_view_task_preview_task_2')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('volunteer_task_accept_button')),
      );
      await tester.tap(
        find.byKey(const Key('volunteer_task_accept_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('volunteer_preview_simulate_arrival_button')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
      );
      await tester.tap(
        find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
      );
      await tester.tap(
        find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('volunteer_verify_code_box_0')),
        '123456',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('volunteer_verify_quantity_checkbox')),
      );
      await tester.tap(
        find.byKey(const Key('volunteer_verify_quantity_checkbox')),
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('volunteer_verify_confirm_collection_button')),
      );
      await tester.tap(
        find.byKey(const Key('volunteer_verify_confirm_collection_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
