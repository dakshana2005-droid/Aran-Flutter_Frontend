import 'dart:async';
import 'dart:convert';

import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_active_delivery_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_collection_confirmed_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_confirm_delivery_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_delivery_completed_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_bottom_nav_bar.dart';
import 'package:aran/rescuelink_volunteer_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Valid 1x1 transparent PNG bytes for testing optional photo evidence.
final Uint8List _kSamplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  setUp(() {
    VolunteerPickupVerificationSessionStore.instance.clear();
    VolunteerDeliveryVerificationSessionStore.instance.clear();
  });

  tearDown(() {
    VolunteerPickupVerificationSessionStore.instance.clear();
    VolunteerDeliveryVerificationSessionStore.instance.clear();
  });

  VolunteerApplicationRecord buildApprovedVolunteer({
    bool isSimulatedPreview = false,
    bool approved = true,
  }) {
    return VolunteerApplicationRecord(
      applicationId: 'APP-DN-24',
      applicantName: 'Suresh Kumar',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['first_aid', 'driving'],
      availability: 'anytime',
      travelDistance: 'up_to_25_km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: DateTime(2026, 12, 1, 9, 0),
      status: approved
          ? VolunteerApplicationStatus.approved
          : VolunteerApplicationStatus.pendingAdminReview,
      volunteerId: approved ? 'VOL-1024' : null,
      approvedAt: approved ? DateTime(2026, 12, 2, 10, 0) : null,
      hasApprovedVolunteerRole: approved,
      isSimulatedPreview: isSimulatedPreview,
    );
  }

  VolunteerPickupCollectionConfirmation buildCollectionConfirmation({
    String taskId = 'task-dn-4082',
    bool isSimulated = false,
  }) {
    return VolunteerPickupCollectionConfirmation(
      taskId: taskId,
      volunteerId: 'VOL-1024',
      donorName: 'R. Thivakaran',
      items: const [
        VolunteerCollectionQuantityEntry(
          itemId: 'item_food',
          itemName: 'food packs',
          unit: 'food packs',
          expectedQuantity: 20,
          collectedQuantity: 20,
        ),
      ],
      confirmedAt: DateTime(2026, 12, 6, 9, 58),
      idempotencyKey: 'pickup-confirm-4082',
      isSimulated: isSimulated,
    );
  }

  VolunteerTaskItem buildDeliveryTask({
    String id = 'task-dn-4082',
    bool isAssigned = true,
    VolunteerPickupStage pickupStage = VolunteerPickupStage.collected,
    VolunteerDeliveryStage deliveryStage = VolunteerDeliveryStage.onTheWay,
    VolunteerTaskStatus status = VolunteerTaskStatus.assigned,
    double? destLat = 9.6685,
    double? destLon = 80.0205,
    bool includeCollectionRecord = true,
    bool isSimulatedPreviewData = false,
    VolunteerDeliveryConfirmation? deliveryConfirmation,
  }) {
    final collectionConfirmation =
        includeCollectionRecord ? buildCollectionConfirmation(taskId: id) : null;
    return VolunteerTaskItem(
      id: id,
      referenceCode: 'Task DN-4082',
      title: 'Local delivery',
      generalArea: 'Jaffna',
      category: VolunteerTaskCategory.donationPickup,
      distanceLabel: '2.4 km',
      timeAgoLabel: '5 min ago',
      quantityAndWeightLabel: '20 food packs · about 10 kg',
      priority: VolunteerTaskPriority.urgent,
      deliveryMethod: VolunteerDeliveryMethod.localDelivery,
      status: status,
      requiredSkills: const ['first_aid'],
      pickupWindowLabel: 'Today, 10 AM – 12 PM',
      protectedDonorName: 'R. Thivakaran',
      protectedPickupAddress: '18 Temple Road, Nallur',
      protectedDropoffAddress: 'Jaffna Relief Centre',
      protectedContactPhone: '077 456 7890',
      pickupLatitude: 9.6615,
      pickupLongitude: 80.0255,
      pickupStage: pickupStage,
      collectedAt: includeCollectionRecord ? DateTime(2026, 12, 6, 9, 58) : null,
      collectionConfirmation: collectionConfirmation,
      deliveryDestinationName: 'Jaffna Relief Centre',
      deliveryDestinationAddress: 'Hospital Road, Jaffna',
      deliveryDestinationLatitude: destLat,
      deliveryDestinationLongitude: destLon,
      protectedRecipientName: 'R. Anushan',
      deliveryDistanceLabel: '3.2 km',
      deliveryEtaLabel: 'about 15 min',
      isDeliveryRoutingSimulated: isSimulatedPreviewData,
      deliveryStage: deliveryStage,
      deliveryArrivedAt: deliveryStage.index >= VolunteerDeliveryStage.arrived.index
          ? DateTime(2026, 12, 6, 10, 15)
          : null,
      deliveredAt: deliveryStage == VolunteerDeliveryStage.delivered
          ? DateTime(2026, 12, 6, 10, 21)
          : null,
      deliveryConfirmation: deliveryConfirmation,
      isAssigned: isAssigned,
      isSimulatedPreviewData: isSimulatedPreviewData,
    );
  }

  group('Screen 24 — Delivery Geofence Validation Unit Tests', () {
    test('isWithinDeliveryArrivalRange enforces 100m, recency, accuracy, and coordinates', () {
      final now = DateTime(2026, 12, 6, 10, 15, 0);
      final task = buildDeliveryTask();

      // ~11m north -> within 100m -> true
      expect(
        isWithinDeliveryArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6686,
            longitude: 80.0205,
            accuracyMeters: 12,
            recordedAt: now.subtract(const Duration(seconds: 5)),
          ),
          now: now,
        ),
        isTrue,
      );

      // ~333m away -> false
      expect(
        isWithinDeliveryArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6715,
            longitude: 80.0205,
            accuracyMeters: 10,
            recordedAt: now.subtract(const Duration(seconds: 5)),
          ),
          now: now,
        ),
        isFalse,
      );

      // Stale (> 2 min) -> false
      expect(
        isWithinDeliveryArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6685,
            longitude: 80.0205,
            accuracyMeters: 10,
            recordedAt: now.subtract(const Duration(minutes: 3)),
          ),
          now: now,
        ),
        isFalse,
      );

      // Poor accuracy (> 100m) -> false
      expect(
        isWithinDeliveryArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6685,
            longitude: 80.0205,
            accuracyMeters: 150,
            recordedAt: now,
          ),
          now: now,
        ),
        isFalse,
      );

      // Missing destination coordinates -> false
      expect(
        isWithinDeliveryArrivalRange(
          task: buildDeliveryTask(destLat: null, destLon: null),
          sample: VolunteerPickupLocationSample(
            latitude: 9.6685,
            longitude: 80.0205,
            accuracyMeters: 10,
            recordedAt: now,
          ),
          now: now,
        ),
        isFalse,
      );
    });
  });

  group('Screen 24A/B — Active Delivery & Arrival Verification', () {
    testWidgets(
      'Screen 23 Start delivery opens Screen 24A, locks Arrived outside 100m, unlocks inside 100m, and guards delayed async GPS against dev simulation',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 12, 6, 10, 10);
        final simulatedDelivery = ValueNotifier<VolunteerPickupLocationSample?>(
          null,
        );
        addTearDown(simulatedDelivery.dispose);

        final delayedGpsCompleter = Completer<VolunteerPickupLocationSample?>();
        var navigationInvoked = false;

        final collectedTask = buildDeliveryTask(
          deliveryStage: VolunteerDeliveryStage.collected,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VolunteerCollectionConfirmedScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: collectedTask,
              confirmation: collectedTask.collectionConfirmation!,
              simulatedDeliveryLocationListenable: simulatedDelivery,
              onDetectDeliveryLocation: () => delayedGpsCompleter.future,
              onStartDeliveryNavigation: (_) async {
                navigationInvoked = true;
                return true;
              },
              nowProvider: () => now,
            ),
          ),
        );

        // Tap "Start delivery" on Screen 23
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_collected_start_delivery_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_collected_start_delivery_button')),
        );
        await tester.pumpAndSettle();

        // Screen 24A rendered
        expect(
          find.byKey(const Key('volunteer_active_delivery_heading')),
          findsOneWidget,
        );
        expect(find.text('Active delivery'), findsOneWidget);
        expect(find.text('Task DN-4082 · Local delivery'), findsOneWidget);
        expect(find.text('Jaffna Relief Centre'), findsOneWidget);
        expect(find.text('Hospital Road, Jaffna'), findsOneWidget);
        expect(find.text('20 food packs · about 10 kg'), findsOneWidget);
        expect(find.text('Collected 9:58 AM'), findsOneWidget);
        expect(find.text('3.2 km · about 15 min'), findsOneWidget);

        // Arrived button disabled while location still loading/unavailable
        final arrivedButtonFinder = find.byKey(
          const Key('volunteer_active_delivery_arrived_button'),
        );
        expect(
          tester.widget<ElevatedButton>(arrivedButtonFinder).onPressed,
          isNull,
        );

        // Start navigation works
        final startNavFinder = find.byKey(
          const Key('volunteer_active_delivery_start_navigation_button'),
        );
        await tester.ensureVisible(startNavFinder);
        await tester.tap(startNavFinder);
        await tester.pumpAndSettle();
        expect(navigationInvoked, isTrue);

        // Toggle DEV simulation within 100m while delayed async GPS is still in flight
        simulatedDelivery.value = VolunteerPickupLocationSample(
          latitude: 9.6685,
          longitude: 80.0205,
          accuracyMeters: 10,
          recordedAt: now,
          isSimulated: true,
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<ElevatedButton>(arrivedButtonFinder).onPressed,
          isNotNull,
        );
        expect(
          find.byKey(const Key('volunteer_delivery_simulated_gps_banner')),
          findsOneWidget,
        );

        // Now complete the delayed real GPS with an out-of-range coordinate:
        // must NOT overwrite active dev simulation!
        delayedGpsCompleter.complete(
          VolunteerPickupLocationSample(
            latitude: 9.6900,
            longitude: 80.0500,
            accuracyMeters: 10,
            recordedAt: now,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<ElevatedButton>(arrivedButtonFinder).onPressed,
          isNotNull,
        );
      },
    );

    testWidgets(
      'Screen 24A/B blocks unauthorized volunteers and requires arrival confirmation before Screen 24C',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 12, 6, 10, 15);
        // Uncollected task blocked from Screen 24A
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDeliveryTask(
                pickupStage: VolunteerPickupStage.arrived,
                includeCollectionRecord: false,
              ),
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_active_delivery_unauthorized_card')),
          findsOneWidget,
        );

        // Failed arrival callback keeps volunteer on 24B and never opens 24C
        final sim = ValueNotifier<VolunteerPickupLocationSample?>(
          VolunteerPickupLocationSample(
            latitude: 9.6685,
            longitude: 80.0205,
            accuracyMeters: 8,
            recordedAt: now,
          ),
        );
        addTearDown(sim.dispose);

        var arrivalCalls = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDeliveryTask(),
              simulatedDeliveryLocationListenable: sim,
              onMarkDeliveryArrived: (_, _) async {
                arrivalCalls += 1;
                return null;
              },
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('volunteer_active_delivery_arrived_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_active_delivery_arrived_button')),
        );
        await tester.pumpAndSettle();

        expect(arrivalCalls, 1);
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_title')),
          findsNothing,
        );
        expect(
          find.text('Could not record destination arrival right now. Please try again.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Screen 24C & 24D — Confirm Delivery & Completion', () {
    Future<void> enterDigits(WidgetTester tester, String code) async {
      for (var i = 0; i < code.length; i++) {
        await tester.enterText(
          find.byKey(Key('volunteer_confirm_delivery_code_box_$i')),
          code[i],
        );
        await tester.pump();
      }
    }

    testWidgets(
      'Renders 6 single-border boxes, accepts leading zeros & 6-digit paste, validates attempts + recovery, edits quantity with discrepancy, attaches/removes photo, and completes to 24D Synced',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 12, 6, 10, 21);
        var arrivedTask = buildDeliveryTask(
          deliveryStage: VolunteerDeliveryStage.arrived,
          isSimulatedPreviewData: true,
        );
        var remainingAttempts = 3;
        VolunteerDeliveryVerificationRequest? lastVerifiedRequest;
        VolunteerTaskItem? returnedToHomeTask;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VolunteerConfirmDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(isSimulatedPreview: true),
              task: arrivedTask,
              nowProvider: () => now,
              onPickDeliveryPhoto: () async => VolunteerPickedImage(
                fileName: 'delivered_food_packs.png',
                mimeType: 'image/png',
                bytes: _kSamplePngBytes,
              ),
              onRequestRecipientRecovery: (_, _) async {
                remainingAttempts = 3;
                return const VolunteerRecipientRecoveryResult(
                  supported: true,
                  didResetAttempts: true,
                  remainingAttempts: 3,
                  isSimulated: true,
                  message: 'Simulated recovery granted 3 new attempts.',
                );
              },
              onVerifyDeliveryCode: (request) async {
                if (request.enteredCode != '001204') {
                  remainingAttempts -= 1;
                  return VolunteerDeliveryVerificationResult(
                    status: remainingAttempts <= 0
                        ? VolunteerDeliveryVerificationStatus.attemptsExhausted
                        : VolunteerDeliveryVerificationStatus.incorrectCode,
                    remainingAttempts: remainingAttempts,
                  );
                }
                lastVerifiedRequest = request;
                final confirmation = VolunteerDeliveryConfirmation(
                  taskId: request.task.id,
                  volunteerId: request.volunteer.volunteerId!,
                  destinationName: 'Jaffna Relief Centre',
                  recipientName: 'R. Anushan',
                  items: request.items,
                  confirmedAt: now,
                  idempotencyKey: request.idempotencyKey,
                  isSynced: true,
                  isSimulated: true,
                  hasPhotoEvidence: request.photoEvidence != null,
                  photoFileName: request.photoEvidence?.fileName,
                );
                return VolunteerDeliveryVerificationResult(
                  status: VolunteerDeliveryVerificationStatus.verified,
                  confirmation: confirmation,
                  updatedCompletedToday: 1,
                  updatedTask: request.task.copyWith(
                    status: VolunteerTaskStatus.completed,
                    deliveryStage: VolunteerDeliveryStage.delivered,
                    deliveredAt: now,
                    deliveryConfirmation: confirmation,
                    isCompletedToday: true,
                  ),
                );
              },
              onBackToHome: (completedTask) {
                returnedToHomeTask = completedTask;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Check 6 single-border input boxes (InputBorder.none inside outer container)
        for (var i = 0; i < 6; i++) {
          final tfFinder = find.byKey(
            Key('volunteer_confirm_delivery_code_box_$i'),
          );
          expect(tfFinder, findsOneWidget);
          final tf = tester.widget<TextField>(tfFinder);
          expect(tf.decoration?.border, InputBorder.none);
        }

        // Heading says 6-digit code
        expect(find.text("Enter the recipient's 6-digit code"), findsOneWidget);

        // Confirm delivery disabled initially
        final confirmBtnFinder = find.byKey(
          const Key('volunteer_confirm_delivery_submit_button'),
        );
        expect(
          tester.widget<ElevatedButton>(confirmBtnFinder).onPressed,
          isNull,
        );

        // Wrong code attempt 1 triggers error state once quantity is manually checked
        await enterDigits(tester, '999999');
        expect(
          tester.widget<ElevatedButton>(confirmBtnFinder).onPressed,
          isNull,
        );
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_confirm_delivery_quantity_checkbox')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_quantity_checkbox')),
        );
        await tester.pump();
        await tester.ensureVisible(confirmBtnFinder);
        await tester.tap(confirmBtnFinder);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_confirm_delivery_error_icon')),
          findsOneWidget,
        );
        expect(find.text('Incorrect code · 2 tries left'), findsOneWidget);

        // Test recovery link restores attempts
        await tester.ensureVisible(
          find.byKey(
            const Key('volunteer_confirm_delivery_recipient_unavailable_link'),
          ),
        );
        await tester.tap(
          find.byKey(
            const Key('volunteer_confirm_delivery_recipient_unavailable_link'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const Key('volunteer_confirm_delivery_request_recovery_button'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Simulated recovery granted 3 new attempts.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        // Edit delivered quantity from 20 -> 18 (discrepancy)
        await tester.ensureVisible(
          find.byKey(
            const Key('volunteer_confirm_delivery_edit_quantity_link'),
          ),
        );
        await tester.tap(
          find.byKey(
            const Key('volunteer_confirm_delivery_edit_quantity_link'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(
            const Key('volunteer_confirm_delivery_edit_quantity_input_0'),
          ),
          '18',
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_edit_quantity_save')),
        );
        await tester.pumpAndSettle();

        expect(find.text('I delivered 18 food packs'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_discrepancy_note')),
          findsOneWidget,
        );
        // Must re-confirm after quantity change
        expect(
          tester.widget<ElevatedButton>(confirmBtnFinder).onPressed,
          isNull,
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_quantity_checkbox')),
        );
        await tester.pump();

        // Attach, remove, and re-attach photo evidence
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_confirm_delivery_add_photo_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_add_photo_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_photo_preview')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_remove_photo')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_photo_preview')),
          findsNothing,
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_add_photo_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_photo_preview')),
          findsOneWidget,
        );

        // Paste 6-digit code with leading zeros ("001204")
        await tester.enterText(
          find.byKey(const Key('volunteer_confirm_delivery_code_box_0')),
          '001204',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(confirmBtnFinder);
        await tester.tap(confirmBtnFinder);
        await tester.pumpAndSettle();

        // Verify payload sent to backend callback
        expect(lastVerifiedRequest, isNotNull);
        expect(lastVerifiedRequest!.enteredCode, '001204');
        expect(lastVerifiedRequest!.items.first.collectedQuantity, 20);
        expect(lastVerifiedRequest!.items.first.deliveredQuantity, 18);
        expect(lastVerifiedRequest!.items.first.hasDiscrepancy, isTrue);
        expect(lastVerifiedRequest!.photoEvidence?.fileName,
            'delivered_food_packs.png');

        // Screen 24D — Delivered rendered with Synced status (never Pending)
        expect(
          find.byKey(const Key('volunteer_delivered_complete_heading')),
          findsOneWidget,
        );
        expect(find.text('Delivery complete'), findsOneWidget);
        expect(
          find.text(
            '18 food packs delivered to Jaffna Relief Centre at 10:21 AM.',
          ),
          findsOneWidget,
        );
        expect(find.text('DN-4082'), findsOneWidget);
        expect(find.text('R. Anushan'), findsOneWidget);
        expect(find.text('Synced'), findsOneWidget);
        expect(find.text('Pending · saved on phone'), findsNothing);
        expect(
          find.byKey(const Key('volunteer_delivered_discrepancy_badge')),
          findsOneWidget,
        );
        expect(
          find.text(
            'Thank you, Suresh Kumar. Delivery completion is synced with your task record.',
          ),
          findsOneWidget,
        );

        // Back to home returns completed task
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_delivered_back_to_home_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_delivered_back_to_home_button')),
        );
        await tester.pumpAndSettle();
        expect(returnedToHomeTask?.isDeliveryCompleted, isTrue);
      },
    );

    testWidgets(
      'Offline mode and network errors block delivery completion cleanly without reducing attempts',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var verifyCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VolunteerConfirmDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDeliveryTask(
                deliveryStage: VolunteerDeliveryStage.arrived,
              ),
              hasInternetConnection: false,
              onVerifyDeliveryCode: (_) async {
                verifyCalls += 1;
                return const VolunteerDeliveryVerificationResult(
                  status: VolunteerDeliveryVerificationStatus.networkError,
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_confirm_delivery_status_banner')),
          findsOneWidget,
        );
        await enterDigits(tester, '123456');
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_confirm_delivery_quantity_checkbox')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_quantity_checkbox')),
        );
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const Key('volunteer_confirm_delivery_submit_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(verifyCalls, 0);
        expect(
          find.byKey(const Key('volunteer_delivered_complete_heading')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'VolunteerHomeDashboardScreen clears active delivery task once completed and increments completedToday only when server/preview confirms',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 12, 6, 10, 21);
        final simDelivery = ValueNotifier<VolunteerPickupLocationSample?>(
          VolunteerPickupLocationSample(
            latitude: 9.6685,
            longitude: 80.0205,
            accuracyMeters: 10,
            recordedAt: now,
          ),
        );
        addTearDown(simDelivery.dispose);

        final collectedTask = buildDeliveryTask(
          deliveryStage: VolunteerDeliveryStage.collected,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialState: VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.online,
                completedToday: 0,
                activeTask: collectedTask,
                hasInternetConnection: true,
              ),
              simulatedDeliveryLocationListenable: simDelivery,
              onMarkDeliveryArrived: (t, _) async => t.copyWith(
                deliveryStage: VolunteerDeliveryStage.arrived,
                deliveryArrivedAt: now,
              ),
              onVerifyDeliveryCode: (req) async {
                final conf = VolunteerDeliveryConfirmation(
                  taskId: req.task.id,
                  volunteerId: req.volunteer.volunteerId!,
                  destinationName: 'Jaffna Relief Centre',
                  recipientName: 'R. Anushan',
                  items: req.items,
                  confirmedAt: now,
                  idempotencyKey: req.idempotencyKey,
                  isSynced: true,
                );
                return VolunteerDeliveryVerificationResult(
                  status: VolunteerDeliveryVerificationStatus.verified,
                  confirmation: conf,
                  updatedCompletedToday: 1,
                  updatedTask: req.task.copyWith(
                    status: VolunteerTaskStatus.completed,
                    deliveryStage: VolunteerDeliveryStage.delivered,
                    deliveredAt: now,
                    deliveryConfirmation: conf,
                    isCompletedToday: true,
                  ),
                );
              },
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap Active task -> opens Screen 24A/B directly since already collected
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_active_task_tap_target')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_active_delivery_heading')),
          findsOneWidget,
        );

        // Arrived -> 24C
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_active_delivery_arrived_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_active_delivery_arrived_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_title')),
          findsOneWidget,
        );

        // Enter code -> Confirm delivery remains disabled until quantity checkbox is manually checked -> 24D
        await enterDigits(tester, '123456');
        expect(
          tester
              .widget<ElevatedButton>(
                find.byKey(const Key('volunteer_confirm_delivery_submit_button')),
              )
              .onPressed,
          isNull,
        );
        final qtyCheckbox = find.byKey(
          const Key('volunteer_confirm_delivery_quantity_checkbox'),
        );
        await tester.ensureVisible(qtyCheckbox);
        await tester.tap(qtyCheckbox);
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_confirm_delivery_submit_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_delivered_complete_heading')),
          findsOneWidget,
        );

        // Back to home -> Dashboard reflects completedToday: 1 and "None right now"
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_delivered_back_to_home_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_delivered_back_to_home_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const Key('volunteer_dashboard_completed_today_card')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('volunteer_dashboard_active_task_card')),
            matching: find.text('None right now'),
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('Screen 24 — Responsive EN / TA / SI & Preview Route Checks', () {
    for (final lang in VolunteerLanguage.values) {
      for (final width in const [320.0, 360.0, 390.0, 430.0]) {
        testWidgets(
          'No overflow across 24A/24C/24D in ${lang.name} at ${width}px width',
          (WidgetTester tester) async {
            tester.view.physicalSize = Size(width, 844);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final volunteer = buildApprovedVolunteer();
            final task = buildDeliveryTask(
              deliveryStage: VolunteerDeliveryStage.arrived,
            );
            final deliveredConfirmation = VolunteerDeliveryConfirmation(
              taskId: task.id,
              volunteerId: volunteer.volunteerId!,
              destinationName: 'Jaffna Relief Centre',
              recipientName: 'R. Anushan',
              items: const [
                VolunteerDeliveryQuantityEntry(
                  itemId: 'item_food',
                  itemName: 'food packs',
                  unit: 'food packs',
                  collectedQuantity: 20,
                  deliveredQuantity: 20,
                ),
              ],
              confirmedAt: DateTime(2026, 12, 6, 10, 21),
              idempotencyKey: 'resp-test',
              isSynced: true,
            );

            // 24A/B
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: VolunteerActiveDeliveryScreen(
                  applicationRecord: volunteer,
                  task: task,
                  initialLanguage: lang,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 24C
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: VolunteerConfirmDeliveryScreen(
                  applicationRecord: volunteer,
                  task: task,
                  initialLanguage: lang,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 24D
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: VolunteerDeliveryCompletedScreen(
                  applicationRecord: volunteer,
                  task: task.copyWith(
                    status: VolunteerTaskStatus.completed,
                    deliveryStage: VolunteerDeliveryStage.delivered,
                    deliveredAt: DateTime(2026, 12, 6, 10, 21),
                    deliveryConfirmation: deliveredConfirmation,
                  ),
                  confirmation: deliveredConfirmation,
                  initialLanguage: lang,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'Preview routes /volunteer-active-delivery, /volunteer-confirm-delivery, and /volunteer-delivery-completed work directly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const RescueLinkVolunteerPreviewApp(showDevControls: true),
        );
        await tester.pumpAndSettle();

        for (final route in const [
          '/volunteer-active-delivery',
          '/volunteer-confirm-delivery',
          '/volunteer-delivery-completed',
        ]) {
          final BuildContext ctx = tester.element(find.byType(Navigator).first);
          Navigator.of(ctx).pushNamed(route);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'DEV preview delivery arrival toggle enables Arrived at destination, displays within-100m banner only when in range, navigates to 24C, and disables again on clear',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const RescueLinkVolunteerPreviewApp(showDevControls: true),
        );
        await tester.pumpAndSettle();

        final BuildContext ctx = tester.element(find.byType(Navigator).first);
        Navigator.of(ctx).pushNamed('/volunteer-active-delivery');
        await tester.pumpAndSettle();

        final arrivedBtnFinder = find.byKey(
          const Key('volunteer_active_delivery_arrived_button'),
        );
        final simToggleFinder = find.byKey(
          const Key('volunteer_preview_simulate_delivery_arrival_button'),
        );

        // Initial out-of-range fallback must keep Arrived disabled and must NOT show within-100m banner
        expect(
          tester.widget<ElevatedButton>(arrivedBtnFinder).onPressed,
          isNull,
        );
        expect(
          find.byKey(const Key('volunteer_delivery_simulated_gps_banner')),
          findsNothing,
        );
        expect(simToggleFinder, findsOneWidget);

        // Enable DEV simulated within-100m delivery arrival -> enables Arrived + shows banner
        await tester.ensureVisible(simToggleFinder);
        await tester.tap(simToggleFinder);
        await tester.pumpAndSettle();

        expect(
          tester.widget<ElevatedButton>(arrivedBtnFinder).onPressed,
          isNotNull,
        );
        expect(
          find.byKey(const Key('volunteer_delivery_simulated_gps_banner')),
          findsOneWidget,
        );

        // Tapping Arrived at destination navigates to Screen 24C
        await tester.ensureVisible(arrivedBtnFinder);
        await tester.tap(arrivedBtnFinder);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_title')),
          findsOneWidget,
        );

        // Navigate back to 24B and clear simulated delivery GPS -> disables Arrived + hides banner
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_back_button')),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(simToggleFinder);
        await tester.tap(simToggleFinder);
        await tester.pumpAndSettle();

        expect(
          tester.widget<ElevatedButton>(arrivedBtnFinder).onPressed,
          isNull,
        );
        expect(
          find.byKey(const Key('volunteer_delivery_simulated_gps_banner')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Arrived at destination works without a destination map pin and stays locked when a pin exists but GPS is unavailable',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final arrivedButton = find.byKey(
          const Key('volunteer_active_delivery_arrived_button'),
        );

        // A pin exists but GPS is unavailable: the 100 m check still applies.
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDeliveryTask(),
              onDetectDeliveryLocation: () async =>
                  const VolunteerPickupLocationSample(isUnavailable: true),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<ElevatedButton>(arrivedButton).onPressed, isNull);

        // No pin on the destination: the server accepts any GPS fix.
        VolunteerTaskItem? arrivedTask;
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('no_destination_pin_app'),
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDeliveryTask(destLat: null, destLon: null),
              onDetectDeliveryLocation: () async =>
                  const VolunteerPickupLocationSample(isUnavailable: true),
              onMarkDeliveryArrived: (task, sample) async {
                arrivedTask = task;
                return task.copyWith(
                  deliveryStage: VolunteerDeliveryStage.arrived,
                  deliveryArrivedAt: DateTime(2026, 12, 17, 12, 40),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('has no map pin'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_active_delivery_retry_gps_button')),
          findsNothing,
        );
        expect(
          tester.widget<ElevatedButton>(arrivedButton).onPressed,
          isNotNull,
        );

        await tester.ensureVisible(arrivedButton);
        await tester.tap(arrivedButton);
        await tester.pumpAndSettle();
        expect(arrivedTask?.id, 'task-dn-4082');
        expect(
          find.byKey(const Key('volunteer_active_delivery_arrived_button')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Screen 24 contact card displays RECIPIENT for Local Delivery, HUB COORDINATOR for Hub Transfer, handles missing contact, unauthorized access, and Call action',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final calledNumbers = <String>[];
        final localTask = buildDeliveryTask().copyWith(
          deliveryMethod: VolunteerDeliveryMethod.localDelivery,
          protectedRecipientName: 'R. Anushan',
          protectedRecipientPhone: '077 234 5678',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: localTask,
              onDetectDeliveryLocation: () async =>
                  const VolunteerPickupLocationSample(isUnavailable: true),
              onCallContact: (phone) async {
                calledNumbers.add(phone);
                return true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_active_delivery_contact_card')),
          findsOneWidget,
        );
        expect(find.text('RECIPIENT'), findsOneWidget);
        expect(find.text('R. Anushan'), findsOneWidget);
        expect(find.text('077 234 5678'), findsOneWidget);
        expect(find.text("Can't reach them? Report a problem"), findsOneWidget);
        expect(calledNumbers, isEmpty);

        // Call button dials recipient without auto-calling
        final callBtn = find.byKey(
          const Key('volunteer_active_delivery_call_button'),
        );
        await tester.ensureVisible(callBtn);
        await tester.tap(callBtn);
        await tester.pumpAndSettle();
        expect(calledNumbers, ['077 234 5678']);

        // Hub Transfer displays HUB COORDINATOR and hides recipient info
        final hubTask = buildDeliveryTask().copyWith(
          deliveryMethod: VolunteerDeliveryMethod.hubTransfer,
          protectedRecipientName: 'Hidden Recipient',
          protectedRecipientPhone: '077 999 9999',
          protectedHubCoordinatorName: 'K. Nirmalan',
          protectedHubCoordinatorPhone: '077 345 6789',
        );
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('hub_transfer_contact_app'),
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: hubTask,
              onDetectDeliveryLocation: () async =>
                  const VolunteerPickupLocationSample(isUnavailable: true),
              onCallContact: (phone) async {
                calledNumbers.add(phone);
                return true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('HUB COORDINATOR'), findsOneWidget);
        expect(find.text('K. Nirmalan'), findsOneWidget);
        expect(find.text('077 345 6789'), findsOneWidget);
        expect(find.text('Hidden Recipient'), findsNothing);
        expect(find.text('077 999 9999'), findsNothing);

        await tester.ensureVisible(callBtn);
        await tester.tap(callBtn);
        await tester.pumpAndSettle();
        expect(calledNumbers, ['077 234 5678', '077 345 6789']);

        // Missing contact details disables Call and shows unavailable state
        final missingContactTask = buildDeliveryTask().copyWith(
          deliveryMethod: VolunteerDeliveryMethod.localDelivery,
          protectedRecipientName: '',
          protectedRecipientPhone: '',
        );
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('missing_contact_app'),
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: missingContactTask,
              onDetectDeliveryLocation: () async =>
                  const VolunteerPickupLocationSample(isUnavailable: true),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Contact details unavailable'), findsOneWidget);
        expect(find.text('Phone number unavailable'), findsOneWidget);
        expect(
          tester.widget<OutlinedButton>(callBtn).onPressed,
          isNull,
        );

        // Unauthorized view hides contact card and private details
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('unauth_contact_app'),
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(approved: false),
              task: localTask,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_active_delivery_contact_card')),
          findsNothing,
        );
        expect(find.text('R. Anushan'), findsNothing);
        expect(find.text('077 234 5678'), findsNothing);

        // Responsive check across 320px and 430px in Tamil & Sinhala
        for (final width in const [320.0, 430.0]) {
          for (final lang in const [
            VolunteerLanguage.ta,
            VolunteerLanguage.si,
          ]) {
            tester.view.physicalSize = Size(width, 844);
            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey('contact_resp_${lang.code}_$width'),
                home: VolunteerActiveDeliveryScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  task: localTask,
                  initialLanguage: lang,
                  onDetectDeliveryLocation: () async =>
                      const VolunteerPickupLocationSample(isUnavailable: true),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              find.byKey(const Key('volunteer_active_delivery_contact_card')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'Screen 24C quantity confirmation checkbox starts unchecked, is not auto-checked by code or photo, resets on quantity edit, and keeps Confirm delivery above bottom nav',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerConfirmDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDeliveryTask(
                deliveryStage: VolunteerDeliveryStage.arrived,
              ),
              onPickDeliveryPhoto: () async => VolunteerPickedImage(
                bytes: _kSamplePngBytes,
                fileName: 'delivery_proof.png',
                mimeType: 'image/png',
              ),
              onVerifyDeliveryCode: (req) async =>
                  VolunteerDeliveryVerificationResult(
                status: VolunteerDeliveryVerificationStatus.verified,
                confirmation: VolunteerDeliveryConfirmation(
                  taskId: req.task.id,
                  volunteerId: req.volunteer.volunteerId!,
                  destinationName: 'Jaffna Relief Centre',
                  recipientName: 'R. Anushan',
                  items: req.items,
                  confirmedAt: DateTime(2026, 12, 7, 14, 30),
                  idempotencyKey: req.idempotencyKey,
                  isSynced: true,
                ),
                updatedTask: req.task.copyWith(
                  status: VolunteerTaskStatus.completed,
                  deliveryStage: VolunteerDeliveryStage.delivered,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final confirmBtnFinder = find.byKey(
          const Key('volunteer_confirm_delivery_submit_button'),
        );
        final checkboxFinder = find.byKey(
          const Key('volunteer_confirm_delivery_quantity_checkbox'),
        );

        // 1. Starts unchecked & Confirm delivery disabled
        expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNull);
        expect(find.byIcon(Icons.check_rounded), findsNothing);

        // 2. Entering 6-digit code does NOT auto-check checkbox
        await tester.enterText(
          find.byKey(const Key('volunteer_confirm_delivery_code_box_0')),
          '123456',
        );
        await tester.pump();
        expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNull);

        // 3. Attaching a photo does NOT auto-check checkbox
        final addPhotoBtn = find.byKey(
          const Key('volunteer_confirm_delivery_add_photo_button'),
        );
        await tester.ensureVisible(addPhotoBtn);
        await tester.tap(addPhotoBtn);
        await tester.pumpAndSettle();
        expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNull);

        // 4. Manually checking checkbox enables Confirm delivery
        await tester.ensureVisible(checkboxFinder);
        await tester.tap(checkboxFinder);
        await tester.pump();
        expect(
          tester.widget<ElevatedButton>(confirmBtnFinder).onPressed,
          isNotNull,
        );

        // Confirm delivery button sits cleanly above bottom nav
        await tester.ensureVisible(confirmBtnFinder);
        await tester.pumpAndSettle();
        final confirmRect = tester.getRect(confirmBtnFinder);
        final navRect = tester.getRect(find.byType(VolunteerBottomNavBar));
        expect(confirmRect.bottom, lessThanOrEqualTo(navRect.top));

        // 5. Editing delivered quantity resets checkbox to unchecked
        final editQtyBtn = find.byKey(
          const Key('volunteer_confirm_delivery_edit_quantity_link'),
        );
        await tester.ensureVisible(editQtyBtn);
        await tester.tap(editQtyBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_confirm_delivery_edit_quantity_input_0')),
          '19',
        );
        await tester.tap(
          find.byKey(const Key('volunteer_confirm_delivery_edit_quantity_save')),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNull);

        // Re-check manually and submit
        await tester.ensureVisible(checkboxFinder);
        await tester.tap(checkboxFinder);
        await tester.pump();
        expect(
          tester.widget<ElevatedButton>(confirmBtnFinder).onPressed,
          isNotNull,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Screen 24C attached-photo card renders Photo attached UI, equal Replace/Remove buttons, restores empty card on remove, and fits TA/SI at 320px',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int pickCount = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerConfirmDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDeliveryTask(
                deliveryStage: VolunteerDeliveryStage.arrived,
              ),
              onPickDeliveryPhoto: () async {
                pickCount += 1;
                return VolunteerPickedImage(
                  bytes: _kSamplePngBytes,
                  fileName: 'delivered_$pickCount.png',
                  mimeType: 'image/png',
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Empty card state
        expect(find.text('Add a photo of the items'), findsOneWidget);
        expect(find.text('Optional'), findsOneWidget);
        expect(find.text('Photo attached'), findsNothing);

        // 2. Capture photo -> attached card UI
        final addPhotoBtn = find.byKey(
          const Key('volunteer_confirm_delivery_add_photo_button'),
        );
        await tester.ensureVisible(addPhotoBtn);
        await tester.tap(addPhotoBtn);
        await tester.pumpAndSettle();

        expect(find.text('Add a photo of the items'), findsNothing);
        expect(find.text('Photo attached'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_photo_preview')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
        expect(find.text('Delivery photo added'), findsOneWidget);
        expect(find.text('Photo of the delivered items'), findsOneWidget);

        // Equal-width Replace and Remove buttons
        final replaceFinder = find.byKey(
          const Key('volunteer_confirm_delivery_replace_photo'),
        );
        final removeFinder = find.byKey(
          const Key('volunteer_confirm_delivery_remove_photo'),
        );
        expect(replaceFinder, findsOneWidget);
        expect(removeFinder, findsOneWidget);
        expect(
          find.descendant(
            of: replaceFinder,
            matching: find.byIcon(Icons.photo_camera_outlined),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: removeFinder,
            matching: find.byIcon(Icons.delete_outline),
          ),
          findsOneWidget,
        );
        final replaceRect = tester.getRect(replaceFinder);
        final removeRect = tester.getRect(removeFinder);
        expect((replaceRect.width - removeRect.width).abs(), lessThan(1.0));
        expect(replaceRect.height, equals(removeRect.height));

        // 3. Replace updates photo
        await tester.ensureVisible(replaceFinder);
        await tester.tap(replaceFinder);
        await tester.pumpAndSettle();
        expect(pickCount, 2);
        expect(find.text('Photo attached'), findsOneWidget);

        // 4. Remove restores original empty card
        await tester.ensureVisible(removeFinder);
        await tester.tap(removeFinder);
        await tester.pumpAndSettle();
        expect(find.text('Add a photo of the items'), findsOneWidget);
        expect(find.text('Optional'), findsOneWidget);
        expect(find.text('Photo attached'), findsNothing);
        expect(
          find.byKey(const Key('volunteer_confirm_delivery_photo_preview')),
          findsNothing,
        );

        // 5. Tamil & Sinhala at 320px width without overflow
        for (final lang in [
          VolunteerLanguage.ta,
          VolunteerLanguage.si,
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey(lang),
              home: VolunteerConfirmDeliveryScreen(
                applicationRecord: buildApprovedVolunteer(),
                task: buildDeliveryTask(
                  deliveryStage: VolunteerDeliveryStage.arrived,
                ),
                initialLanguage: lang,
                onPickDeliveryPhoto: () async => VolunteerPickedImage(
                  bytes: _kSamplePngBytes,
                  fileName: 'delivered_${lang.name}.png',
                  mimeType: 'image/png',
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final addBtn = find.byKey(
            const Key('volunteer_confirm_delivery_add_photo_button'),
          );
          await tester.ensureVisible(addBtn);
          await tester.tap(addBtn);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('volunteer_confirm_delivery_photo_preview')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
