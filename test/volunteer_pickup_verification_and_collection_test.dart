import 'dart:async';

import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_collection_confirmed_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_pickup_identity_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_verify_pickup_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_bottom_nav_bar.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_emergency_sos_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    VolunteerPickupVerificationSessionStore.instance.clear();
  });

  tearDown(() {
    VolunteerPickupVerificationSessionStore.instance.clear();
  });

  VolunteerApplicationRecord buildApprovedVolunteer({
    bool isSimulatedPreview = false,
    bool approved = true,
  }) {
    return VolunteerApplicationRecord(
      applicationId: 'APP-DN-21',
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

  VolunteerTaskItem buildPickupTask({
    String id = 'task-dn-4082',
    bool isAssigned = true,
    VolunteerPickupStage pickupStage = VolunteerPickupStage.arrived,
    bool isSimulatedPreviewData = false,
    List<VolunteerDonationItem> donationItems = const [],
    String? deliveryDestinationName = 'Jaffna Relief Centre',
    String? deliveryDestinationAddress = 'Hospital Road, Jaffna',
    String? deliveryDistanceLabel = '3.2 km',
    String? deliveryEtaLabel = 'about 15 min',
    bool isDeliveryRoutingSimulated = false,
  }) {
    return VolunteerTaskItem(
      id: id,
      referenceCode: 'Task DN-4082',
      title: 'Food packs',
      generalArea: 'Nallur',
      category: VolunteerTaskCategory.donationPickup,
      distanceLabel: '1.4 km',
      timeAgoLabel: '5 min ago',
      quantityAndWeightLabel: '20 food packs · about 10 kg',
      priority: VolunteerTaskPriority.urgent,
      deliveryMethod: VolunteerDeliveryMethod.localDelivery,
      requiredSkills: const ['first_aid'],
      pickupWindowLabel: 'Today, 10 AM – 12 PM',
      protectedDonorName: 'R. Thivakaran',
      protectedPickupAddress: '18 Temple Road, Nallur',
      protectedDropoffAddress: 'Jaffna Relief Centre',
      protectedContactPhone: '077 456 7890',
      pickupLatitude: 9.6615,
      pickupLongitude: 80.0255,
      pickupStage: pickupStage,
      donationItems: donationItems,
      deliveryDestinationName: deliveryDestinationName,
      deliveryDestinationAddress: deliveryDestinationAddress,
      deliveryDistanceLabel: deliveryDistanceLabel,
      deliveryEtaLabel: deliveryEtaLabel,
      isDeliveryRoutingSimulated: isDeliveryRoutingSimulated,
      isAssigned: isAssigned,
      status: isAssigned
          ? VolunteerTaskStatus.assigned
          : VolunteerTaskStatus.open,
      isSimulatedPreviewData: isSimulatedPreviewData,
    );
  }

  group('Screens 21, 22 & 23 Verify Pickup & Collection Confirmation', () {
    testWidgets(
      'Navigates from Screen 20 to Screen 21, enforces 6-digit leading zeros, paste, backspace, rejects non-digits, and never exposes expected donor code',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 6, 9, 58);
        String? verifiedCodeSubmitted;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerPickupIdentityScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildPickupTask(),
              nowProvider: () => now,
              initialQrToken: VolunteerPickupQrToken(
                qrPayload: 'TOKEN-S20-TO-S21',
                taskId: 'task-dn-4082',
                volunteerId: 'VOL-1024',
                issuedAt: now,
                expiresAt: now.add(const Duration(seconds: 42)),
              ),
              onVerifyPickupCode: (req) async {
                verifiedCodeSubmitted = req.enteredCode;
                if (req.enteredCode == '042816') {
                  return VolunteerPickupVerificationResult(
                    status: VolunteerPickupVerificationStatus.verified,
                    confirmation: VolunteerPickupCollectionConfirmation(
                      taskId: req.task.id,
                      volunteerId: req.volunteer.volunteerId!,
                      donorName: req.task.protectedDonorName!,
                      items: req.items,
                      confirmedAt: now,
                      idempotencyKey: req.idempotencyKey,
                    ),
                  );
                }
                return const VolunteerPickupVerificationResult(
                  status: VolunteerPickupVerificationStatus.incorrectCode,
                  remainingAttempts: 2,
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Screen 20 instruction mentions 6-digit code
        expect(find.textContaining('6-digit code'), findsOneWidget);

        // Tap "Next: Enter donor code" on Screen 20 -> opens Screen 21
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerVerifyPickupScreen), findsOneWidget);
        expect(find.text('Verify pickup'), findsOneWidget);
        expect(find.text('Task DN-4082 · Food packs'), findsOneWidget);
        expect(find.text("Enter the donor's 6-digit code"), findsOneWidget);
        expect(find.text('I collected 20 food packs'), findsOneWidget);

        // Header back arrow, logo, and notification bell align on the same horizontal row
        final backRect = tester.getRect(
          find.byKey(const Key('volunteer_verify_pickup_back_button')),
        );
        final bellRect = tester.getRect(
          find.byKey(const Key('volunteer_verify_pickup_notification_button')),
        );
        expect((backRect.center.dy - bellRect.center.dy).abs(), lessThan(8.0));

        // Expected donor code is never displayed anywhere in production Volunteer UI
        expect(find.textContaining('042816'), findsNothing);

        // Letters are rejected; digit input auto-advances across all 6 boxes; leading zero preserved
        final box0 = find.byKey(const Key('volunteer_verify_code_box_0'));
        final box1 = find.byKey(const Key('volunteer_verify_code_box_1'));
        final box2 = find.byKey(const Key('volunteer_verify_code_box_2'));
        final box3 = find.byKey(const Key('volunteer_verify_code_box_3'));
        final box4 = find.byKey(const Key('volunteer_verify_code_box_4'));
        final box5 = find.byKey(const Key('volunteer_verify_code_box_5'));

        await tester.enterText(box0, 'abc');
        await tester.pump();
        expect(tester.widget<TextField>(box0).controller!.text, isEmpty);

        await tester.enterText(box0, '0');
        await tester.pump();
        expect(tester.widget<TextField>(box0).controller!.text, '0');
        expect(tester.widget<TextField>(box1).focusNode!.hasFocus, isTrue);

        await tester.enterText(box1, '9');
        await tester.pump();
        expect(tester.widget<TextField>(box2).focusNode!.hasFocus, isTrue);

        // Backspace on empty box 2 clears box 1 and moves focus back to box 1
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        expect(tester.widget<TextField>(box1).controller!.text, isEmpty);
        expect(tester.widget<TextField>(box1).focusNode!.hasFocus, isTrue);

        // Partial 4-digit paste keeps Confirm collection disabled
        final confirmBtn = find.byKey(
          const Key('volunteer_verify_confirm_collection_button'),
        );
        await tester.enterText(box0, '0428');
        await tester.pump();
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNull);

        // Paste full 6-digit code with leading zero into box 0
        await tester.enterText(box0, '042816');
        await tester.pump();
        expect(tester.widget<TextField>(box0).controller!.text, '0');
        expect(tester.widget<TextField>(box1).controller!.text, '4');
        expect(tester.widget<TextField>(box2).controller!.text, '2');
        expect(tester.widget<TextField>(box3).controller!.text, '8');
        expect(tester.widget<TextField>(box4).controller!.text, '1');
        expect(tester.widget<TextField>(box5).controller!.text, '6');

        // Quantity checkbox remains unchecked by default even after 6 digits are entered
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNull);

        // Manually check quantity confirmation, verify uncheck disables again, then re-check
        final qtyCheckbox = find.byKey(
          const Key('volunteer_verify_quantity_checkbox'),
        );
        await tester.ensureVisible(qtyCheckbox);
        await tester.tap(qtyCheckbox);
        await tester.pump();
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNotNull);

        await tester.tap(qtyCheckbox);
        await tester.pump();
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNull);

        await tester.tap(qtyCheckbox);
        await tester.pump();
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNotNull);

        // Confirm collection -> submits "042816" and opens Screen 23
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(verifiedCodeSubmitted, '042816');
        expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_collected_title')),
          findsOneWidget,
        );
        expect(find.text('Pickup confirmed'), findsOneWidget);
        expect(
          find.text('20 food packs collected from R. Thivakaran at 9:58 AM.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Screen 22 displays red error state, tracks remaining attempts across reopens, locks after exhaustion, and supports donor code recovery',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 6, 9, 58);
        var attemptsLeft = 3;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerPickupIdentityScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildPickupTask(),
              nowProvider: () => now,
              initialQrToken: VolunteerPickupQrToken(
                qrPayload: 'TOKEN-ERR',
                taskId: 'task-dn-4082',
                volunteerId: 'VOL-1024',
                issuedAt: now,
                expiresAt: now.add(const Duration(seconds: 42)),
              ),
              onVerifyPickupCode: (req) async {
                attemptsLeft -= 1;
                if (attemptsLeft <= 0) {
                  return const VolunteerPickupVerificationResult(
                    status: VolunteerPickupVerificationStatus.attemptsExhausted,
                    remainingAttempts: 0,
                  );
                }
                return VolunteerPickupVerificationResult(
                  status: VolunteerPickupVerificationStatus.incorrectCode,
                  remainingAttempts: attemptsLeft,
                );
              },
              onRequestDonorCodeRecovery: (volunteer, task) async {
                attemptsLeft = 3;
                return const VolunteerDonorCodeRecoveryResult(
                  supported: true,
                  didResetAttempts: true,
                  remainingAttempts: 3,
                  message: 'Donor notified to refresh handover code. 3 tries restored.',
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
        );
        await tester.pumpAndSettle();

        // Enter wrong 6-digit code 724199 -> 1st wrong attempt -> "Incorrect code · 2 tries left"
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_0')),
          '724199',
        );
        await tester.pump();
        final qtyCheckbox = find.byKey(
          const Key('volunteer_verify_quantity_checkbox'),
        );
        await tester.ensureVisible(qtyCheckbox);
        await tester.tap(qtyCheckbox);
        await tester.pump();
        final confirmFinder = find.byKey(
          const Key('volunteer_verify_confirm_collection_button'),
        );
        await tester.ensureVisible(confirmFinder);
        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('volunteer_verify_code_error_icon')), findsOneWidget);
        expect(find.text('Incorrect code · 2 tries left'), findsOneWidget);

        // Boxes turned light red background and dark red text; Confirm disabled for unchanged code
        final errTextField = tester.widget<TextField>(
          find.byKey(const Key('volunteer_verify_code_box_0')),
        );
        expect(errTextField.style?.color, const Color(0xFF991B1B));
        expect(
          tester.widget<ElevatedButton>(confirmFinder).onPressed,
          isNull,
        );

        // Editing a digit clears visual error state and re-enables button
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_5')),
          '8',
        );
        await tester.pump();
        expect(find.byKey(const Key('volunteer_verify_code_error_text')), findsNothing);
        expect(
          tester.widget<ElevatedButton>(confirmFinder).onPressed,
          isNotNull,
        );

        // Navigate back to Screen 20 and reopen Screen 21 -> attempts remain 2 (not reset!)
        await tester.tap(
          find.byKey(const Key('volunteer_verify_pickup_back_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Incorrect code · 2 tries left'), findsOneWidget);

        // 2nd wrong attempt -> 1 try left (re-check quantity checkbox after reopen)
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_verify_quantity_checkbox')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_verify_quantity_checkbox')),
        );
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_0')),
          '111111',
        );
        await tester.pump();
        await tester.ensureVisible(confirmFinder);
        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();
        expect(find.text('Incorrect code · 1 try left'), findsOneWidget);

        // 3rd wrong attempt -> locked out
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_0')),
          '222222',
        );
        await tester.pump();
        await tester.ensureVisible(confirmFinder);
        await tester.tap(confirmFinder);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Too many incorrect attempts'),
          findsOneWidget,
        );
        expect(tester.widget<ElevatedButton>(confirmFinder).onPressed, isNull);

        // Trigger "Donor can't find the code?" supported recovery -> restores attempts cleanly
        final cantFindLink = find.byKey(
          const Key('volunteer_verify_cant_find_code_link'),
        );
        await tester.ensureVisible(cantFindLink);
        await tester.tap(cantFindLink);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_verify_recovery_dialog')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('volunteer_verify_request_recovery_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('3 tries restored'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Quantity editing validates rules, preserves original expected quantities for multiple items, requires explicit re-confirmation, and displays discrepancy on Screen 23',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 6, 9, 58);
        VolunteerPickupVerificationRequest? capturedRequest;

        final multiItemTask = buildPickupTask(
          donationItems: const [
            VolunteerDonationItem(
              id: 'item_1',
              name: 'Food packs',
              expectedQuantity: 20,
              unit: 'food packs',
              maxAllowedQuantity: 25,
            ),
            VolunteerDonationItem(
              id: 'item_2',
              name: 'Water bottles',
              expectedQuantity: 10,
              unit: 'water bottles',
              maxAllowedQuantity: 15,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerVerifyPickupScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: multiItemTask,
              nowProvider: () => now,
              onVerifyPickupCode: (req) async {
                capturedRequest = req;
                return VolunteerPickupVerificationResult(
                  status: VolunteerPickupVerificationStatus.verified,
                  confirmation: VolunteerPickupCollectionConfirmation(
                    taskId: req.task.id,
                    volunteerId: req.volunteer.volunteerId!,
                    donorName: req.task.protectedDonorName!,
                    items: req.items,
                    confirmedAt: now,
                    idempotencyKey: req.idempotencyKey,
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('I collected 20 food packs, 10 water bottles'),
          findsOneWidget,
        );
        expect(find.text('• Food packs: 20 food packs'), findsOneWidget);
        expect(find.text('• Water bottles: 10 water bottles'), findsOneWidget);

        // Manually check quantity checkbox before editing, then verify edit resets it to unchecked
        final initialQtyCheckbox = find.byKey(
          const Key('volunteer_verify_quantity_checkbox'),
        );
        await tester.ensureVisible(initialQtyCheckbox);
        await tester.tap(initialQtyCheckbox);
        await tester.pump();

        // Open Edit Quantity dialog
        final editLink = find.byKey(
          const Key('volunteer_verify_edit_quantity_link'),
        );
        await tester.ensureVisible(editLink);
        await tester.tap(editLink);
        await tester.pumpAndSettle();

        expect(find.text('Original expected: 20 food packs'), findsOneWidget);
        expect(find.text('Original expected: 10 water bottles'), findsOneWidget);

        // Invalid quantity (0) blocked
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_edit_quantity_input_0')),
          '0',
        );
        await tester.tap(
          find.byKey(const Key('volunteer_verify_edit_quantity_save')),
        );
        await tester.pump();
        expect(
          find.text('Enter a valid quantity greater than zero.'),
          findsOneWidget,
        );

        // Exceeding max allowed quantity blocked
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_edit_quantity_input_0')),
          '99',
        );
        await tester.tap(
          find.byKey(const Key('volunteer_verify_edit_quantity_save')),
        );
        await tester.pump();
        expect(
          find.text('Collected quantity cannot exceed 25.'),
          findsOneWidget,
        );

        // Save valid discrepancy (18 food packs instead of 20) -> requires explicit re-confirmation
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_edit_quantity_input_0')),
          '18',
        );
        await tester.tap(
          find.byKey(const Key('volunteer_verify_edit_quantity_save')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('I collected 18 food packs, 10 water bottles'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_verify_discrepancy_note')),
          findsOneWidget,
        );

        // Enter full 6-digit code; Confirm stays disabled until updated quantity is checked
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_0')),
          '551122',
        );
        await tester.pump();
        final confirmBtn = find.byKey(
          const Key('volunteer_verify_confirm_collection_button'),
        );
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNull);

        // Re-check confirmation box -> enables Confirm collection
        await tester.tap(
          find.byKey(const Key('volunteer_verify_quantity_checkbox')),
        );
        await tester.pump();
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNotNull);

        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(capturedRequest, isNotNull);
        expect(capturedRequest!.items[0].expectedQuantity, 20);
        expect(capturedRequest!.items[0].collectedQuantity, 18);
        expect(capturedRequest!.items[0].hasDiscrepancy, isTrue);
        expect(capturedRequest!.items[1].expectedQuantity, 10);
        expect(capturedRequest!.items[1].collectedQuantity, 10);

        // Screen 23 shows discrepancy badge with original expected preserved
        expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_collected_discrepancy_badge')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Handles offline/network failures without reducing attempts, blocks duplicate submissions & unauthorized tasks, and preserves Collected state on Back',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 6, 9, 58);

        // 1. Unauthorized task is blocked
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('unauth_check'),
            home: VolunteerVerifyPickupScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildPickupTask(isAssigned: false),
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_verify_pickup_unauthorized_view')),
          findsOneWidget,
        );

        // 2. Offline mode shows accurate Pending verification / Not synced status and does not reduce attempts
        var verifyCalls = 0;
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('offline_check'),
            home: VolunteerVerifyPickupScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildPickupTask(),
              hasInternetConnection: false,
              initialRemainingAttempts: 3,
              nowProvider: () => now,
              onVerifyPickupCode: (_) async {
                verifyCalls++;
                return const VolunteerPickupVerificationResult(
                  status: VolunteerPickupVerificationStatus.incorrectCode,
                  remainingAttempts: 2,
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Pending verification'), findsOneWidget);
        expect(find.textContaining('Not synced'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_0')),
          '123456',
        );
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_verify_quantity_checkbox')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_verify_quantity_checkbox')),
        );
        await tester.pump();
        final confirmBtn = find.byKey(
          const Key('volunteer_verify_confirm_collection_button'),
        );
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(verifyCalls, 0);
        expect(find.byType(VolunteerCollectionConfirmedScreen), findsNothing);
        expect(
          VolunteerPickupVerificationSessionStore.instance
              .isLockedFor('task-dn-4082', 'VOL-1024'),
          isFalse,
        );

        // 3. Online network exception does not consume attempts; double tap prevents duplicate submit
        Completer<VolunteerPickupVerificationResult>? completer;
        var networkThrowsRemaining = true;
        VolunteerTaskItem? latestUpdatedTask;

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('online_retry_flow'),
            home: VolunteerPickupIdentityScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildPickupTask(
                deliveryDistanceLabel: null,
                deliveryEtaLabel: null,
              ),
              nowProvider: () => now,
              initialQrToken: VolunteerPickupQrToken(
                qrPayload: 'TOKEN-ONLINE',
                taskId: 'task-dn-4082',
                volunteerId: 'VOL-1024',
                issuedAt: now,
                expiresAt: now.add(const Duration(seconds: 42)),
              ),
              onTaskUpdated: (t) => latestUpdatedTask = t,
              onVerifyPickupCode: (req) {
                verifyCalls++;
                if (networkThrowsRemaining) {
                  networkThrowsRemaining = false;
                  throw Exception('Socket timeout');
                }
                completer = Completer<VolunteerPickupVerificationResult>();
                return completer!.future;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_0')),
          '123456',
        );
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_verify_quantity_checkbox')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_verify_quantity_checkbox')),
        );
        await tester.pump();

        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        expect(verifyCalls, 1);
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('volunteer_verify_offline_info_text')),
              )
              .data,
          contains('Attempts were not used'),
        );

        // Wait for error SnackBar to dismiss before retrying
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Rapid double-tap submits strictly once while inflight
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pump();
        await tester.tap(confirmBtn);
        await tester.pump();
        expect(verifyCalls, 2);

        completer!.complete(
          VolunteerPickupVerificationResult(
            status: VolunteerPickupVerificationStatus.verified,
            confirmation: VolunteerPickupCollectionConfirmation(
              taskId: 'task-dn-4082',
              volunteerId: 'VOL-1024',
              donorName: 'R. Thivakaran',
              items: const [
                VolunteerCollectionQuantityEntry(
                  itemId: 'task-dn-4082_primary',
                  itemName: 'food packs',
                  unit: 'food packs',
                  expectedQuantity: 20,
                  collectedQuantity: 20,
                ),
              ],
              confirmedAt: now,
              idempotencyKey: 'idem-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
        expect(latestUpdatedTask?.pickupStage, VolunteerPickupStage.collected);

        // Missing routing distance shows unavailable label (never fabricated)
        expect(
          find.text('Route distance & ETA unavailable'),
          findsOneWidget,
        );

        // Start delivery opens Screen 24A Active Delivery, and Back returns to Screen 23
        final startBtn = find.byKey(
          const Key('volunteer_collected_start_delivery_button'),
        );
        await tester.ensureVisible(startBtn);
        await tester.tap(startBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_active_delivery_heading')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('volunteer_active_delivery_back_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);

        // Back from Screen 23 preserves Collected progress on Screen 20
        await tester.tap(
          find.byKey(const Key('volunteer_collected_back_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerPickupIdentityScreen), findsOneWidget);
        // Re-tapping Next opens Screen 23 directly instead of resetting verification
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Renders English, Tamil, and Sinhala (including compact 320x640) without overflow and preserves SOS popup & simulated preview badges',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        final now = DateTime(2026, 12, 6, 9, 58);

        for (final lang in VolunteerLanguage.values) {
          tester.view.physicalSize = const Size(393, 852);
          tester.view.devicePixelRatio = 1.0;
          final l10n = VolunteerRegistrationL10n(lang);

          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('s21_${lang.code}'),
              home: Builder(
                builder: (ctx) => VolunteerVerifyPickupScreen(
                  applicationRecord: buildApprovedVolunteer(
                    isSimulatedPreview: true,
                  ),
                  task: buildPickupTask(
                    isSimulatedPreviewData: true,
                    isDeliveryRoutingSimulated: true,
                  ),
                  initialLanguage: lang,
                  nowProvider: () => now,
                  onSosTriggered: () => showVolunteerEmergencySosPopup(
                    context: ctx,
                    applicationRecord: buildApprovedVolunteer(),
                    l10n: l10n,
                    hasInternetConnection: false,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(l10n.verifyPickupTitle), findsOneWidget);
          expect(find.text(l10n.enterDonorCodeHeading), findsOneWidget);
          expect(find.text(l10n.simulatedVerificationBadge), findsOneWidget);

          // My Tasks nav stays active
          final nav = tester.widget<VolunteerBottomNavBar>(
            find.byType(VolunteerBottomNavBar),
          );
          expect(nav.activeTab, VolunteerNavTab.myTasks);

          // 3-second SOS hold still opens SOS popup on Screen 21
          if (lang == VolunteerLanguage.ta) {
            final sosBtn = find.byKey(const Key('volunteer_nav_sos_button'));
            final gesture = await tester.startGesture(tester.getCenter(sosBtn));
            await tester.pump(const Duration(milliseconds: 3100));
            await gesture.up();
            await tester.pumpAndSettle();
            expect(find.byType(VolunteerEmergencySosPopup), findsOneWidget);
            await tester.tap(
              find.byKey(const Key('volunteer_sos_popup_close_button')),
            );
            await tester.pumpAndSettle();
          }

          // Screen 23 localized + preview routing badges
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('s23_${lang.code}'),
              home: VolunteerCollectionConfirmedScreen(
                applicationRecord: buildApprovedVolunteer(
                  isSimulatedPreview: true,
                ),
                task: buildPickupTask(
                  pickupStage: VolunteerPickupStage.collected,
                  isSimulatedPreviewData: true,
                  isDeliveryRoutingSimulated: true,
                ),
                confirmation: VolunteerPickupCollectionConfirmation(
                  taskId: 'task-dn-4082',
                  volunteerId: 'VOL-1024',
                  donorName: 'R. Thivakaran',
                  items: const [
                    VolunteerCollectionQuantityEntry(
                      itemId: 'task-dn-4082_primary',
                      itemName: 'food packs',
                      unit: 'food packs',
                      expectedQuantity: 20,
                      collectedQuantity: 20,
                    ),
                  ],
                  confirmedAt: now,
                  idempotencyKey: 'sim-1',
                  isSimulated: true,
                ),
                initialLanguage: lang,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('volunteer_collected_title')),
            findsOneWidget,
          );
          expect(find.text(l10n.pickupConfirmedHeading), findsOneWidget);
          expect(find.text(l10n.startDeliveryButton), findsOneWidget);
          expect(find.text(l10n.simulatedRoutingBadge), findsOneWidget);
          expect(
            find.text(l10n.simulatedCollectionConfirmedBadge),
            findsOneWidget,
          );

          // Verify header horizontal alignment on Screen 23 too
          final backRect = tester.getRect(
            find.byKey(const Key('volunteer_collected_back_button')),
          );
          final bellRect = tester.getRect(
            find.byKey(const Key('volunteer_collected_notification_button')),
          );
          expect(
            (backRect.center.dy - bellRect.center.dy).abs(),
            lessThan(8.0),
          );
        }

        // Compact 320x640 Tamil check for Screen 21 + Screen 23
        tester.view.physicalSize = const Size(320, 640);
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('s21_compact_ta'),
            home: VolunteerVerifyPickupScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildPickupTask(),
              initialLanguage: VolunteerLanguage.ta,
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('s23_compact_ta'),
            home: VolunteerCollectionConfirmedScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildPickupTask(pickupStage: VolunteerPickupStage.collected),
              confirmation: VolunteerPickupCollectionConfirmation(
                taskId: 'task-dn-4082',
                volunteerId: 'VOL-1024',
                donorName: 'R. Thivakaran',
                items: const [
                  VolunteerCollectionQuantityEntry(
                    itemId: 'task-dn-4082_primary',
                    itemName: 'food packs',
                    unit: 'food packs',
                    expectedQuantity: 20,
                    collectedQuantity: 20,
                  ),
                ],
                confirmedAt: now,
                idempotencyKey: 'compact-1',
              ),
              initialLanguage: VolunteerLanguage.ta,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Screen 21/22 removes inner TextField borders under AppTheme, renders 6 equal-sized centered digit boxes across 320/360/390/430px in EN/TA/SI without overflow, and keeps Confirm & Report actions accessible with keyboard open',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewInsets();
        });

        final now = DateTime(2026, 12, 6, 14, 15);

        for (final width in const [320.0, 360.0, 390.0, 430.0]) {
          for (final lang in VolunteerLanguage.values) {
            tester.view.physicalSize = Size(width, 844);
            tester.view.devicePixelRatio = 1.0;

            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey('s21_6digit_${lang.code}_$width'),
                theme: AppTheme.lightTheme,
                home: VolunteerVerifyPickupScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  task: buildPickupTask(),
                  initialLanguage: lang,
                  nowProvider: () => now,
                ),
              ),
            );
            await tester.pumpAndSettle();

            final cardRect = tester.getRect(
              find.byKey(const Key('volunteer_verify_code_card')),
            );
            final boxRects = <Rect>[];
            for (var i = 0; i < 6; i++) {
              final fieldFinder = find.byKey(Key('volunteer_verify_code_box_$i'));
              final field = tester.widget<TextField>(fieldFinder);
              expect(field.textAlign, TextAlign.center);
              expect(field.textAlignVertical, TextAlignVertical.center);
              expect(field.decoration?.border, InputBorder.none);
              expect(field.decoration?.enabledBorder, InputBorder.none);
              expect(field.decoration?.focusedBorder, InputBorder.none);
              expect(field.decoration?.disabledBorder, InputBorder.none);
              expect(field.decoration?.errorBorder, InputBorder.none);
              expect(field.decoration?.focusedErrorBorder, InputBorder.none);
              expect(field.decoration?.filled, isFalse);

              final containerFinder = find
                  .ancestor(
                    of: fieldFinder,
                    matching: find.byType(AnimatedContainer),
                  )
                  .first;
              boxRects.add(tester.getRect(containerFinder));
            }

            for (var i = 0; i < 6; i++) {
              expect(boxRects[i].left, greaterThanOrEqualTo(cardRect.left));
              expect(boxRects[i].right, lessThanOrEqualTo(cardRect.right));
              if (i > 0) {
                expect(boxRects[i].width, closeTo(boxRects[0].width, 0.5));
                expect(boxRects[i].height, closeTo(boxRects[0].height, 0.5));
                expect(boxRects[i].top, closeTo(boxRects[0].top, 0.5));
              }
            }
            final expectedGap = boxRects[1].left - boxRects[0].right;
            expect(expectedGap, greaterThan(0));
            for (var i = 2; i < 6; i++) {
              expect(
                boxRects[i].left - boxRects[i - 1].right,
                closeTo(expectedGap, 0.5),
              );
            }
            expect(tester.takeException(), isNull);
          }
        }

        // Standard 393x852 clearance & simulated mobile keyboard open
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('s21_keyboard_check'),
            theme: AppTheme.lightTheme,
            home: VolunteerVerifyPickupScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildPickupTask(),
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final navRect = tester.getRect(find.byType(VolunteerBottomNavBar));
        final confirmBtn = find.byKey(
          const Key('volunteer_verify_confirm_collection_button'),
        );
        final reportLink = find.byKey(
          const Key('volunteer_verify_report_problem_link'),
        );
        expect(
          tester.getRect(confirmBtn).bottom,
          lessThanOrEqualTo(navRect.top),
        );
        expect(
          tester.getRect(reportLink).bottom,
          lessThanOrEqualTo(navRect.top),
        );

        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        await tester.ensureVisible(reportLink);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
