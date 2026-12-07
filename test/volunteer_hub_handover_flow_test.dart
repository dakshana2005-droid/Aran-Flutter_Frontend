import 'dart:async';
import 'dart:convert';

import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_active_delivery_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_confirm_delivery_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_hub_handover_completed_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_hub_handover_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_bottom_nav_bar.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_registration_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final Uint8List _kSamplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  setUp(() {
    VolunteerHubHandoverSessionStore.instance.clear();
  });

  tearDown(() {
    VolunteerHubHandoverSessionStore.instance.clear();
  });

  VolunteerApplicationRecord buildApprovedVolunteer({
    bool approved = true,
    bool isSimulatedPreview = false,
  }) {
    return VolunteerApplicationRecord(
      applicationId: 'APP-HUB-01',
      applicantName: 'Suresh Kumar',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['First aid / Medical', 'Driving'],
      availability: 'Anytime',
      travelDistance: 'Up to 25 km',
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

  VolunteerTaskItem buildHubTransferTask({
    String id = 'task-hub-4082',
    bool isAssigned = true,
    VolunteerPickupStage pickupStage = VolunteerPickupStage.collected,
    VolunteerDeliveryStage deliveryStage = VolunteerDeliveryStage.arrived,
    VolunteerDeliveryMethod deliveryMethod = VolunteerDeliveryMethod.hubTransfer,
    String? hubName = 'Nallur Relief Hub',
    String? hubAddress = 'Temple Road, Nallur',
    String? coordinatorName = 'Ms. Nirmala Devi',
    String? coordinatorPhone = '076 987 6543',
  }) {
    return VolunteerTaskItem(
      id: id,
      referenceCode: 'Task DN-4082',
      title: 'Food packs',
      generalArea: 'Nallur',
      category: VolunteerTaskCategory.donationPickup,
      distanceLabel: '2.4 km',
      timeAgoLabel: '5 min ago',
      quantityAndWeightLabel: '20 food packs · about 10 kg',
      priority: VolunteerTaskPriority.urgent,
      deliveryMethod: deliveryMethod,
      requiredSkills: const ['First aid / Medical'],
      pickupWindowLabel: 'Today, 10 AM – 12 PM',
      protectedDonorName: 'R. Thivakaran',
      protectedPickupAddress: '18 Temple Road, Nallur',
      protectedDropoffAddress: hubName,
      deliveryDestinationName: hubName,
      deliveryDestinationAddress: hubAddress,
      deliveryDestinationLatitude: 9.6742,
      deliveryDestinationLongitude: 80.0292,
      protectedRecipientName: 'R. Anushan',
      protectedRecipientPhone: '077 234 5678',
      protectedHubCoordinatorName: coordinatorName,
      protectedHubCoordinatorPhone: coordinatorPhone,
      pickupLatitude: 9.6615,
      pickupLongitude: 80.0255,
      pickupStage: pickupStage,
      collectedAt: DateTime(2026, 12, 5, 9, 58),
      collectionConfirmation: VolunteerPickupCollectionConfirmation(
        taskId: id,
        volunteerId: 'VOL-1024',
        donorName: 'R. Thivakaran',
        items: const [
          VolunteerCollectionQuantityEntry(
            itemId: 'item_1',
            itemName: 'food packs',
            unit: 'food packs',
            expectedQuantity: 20,
            collectedQuantity: 20,
          ),
        ],
        confirmedAt: DateTime(2026, 12, 5, 9, 58),
        idempotencyKey: 'pickup-hub-4082',
      ),
      deliveryStage: deliveryStage,
      deliveryArrivedAt: deliveryStage.index >= VolunteerDeliveryStage.arrived.index
          ? DateTime(2026, 12, 5, 11, 20)
          : null,
      isAssigned: isAssigned,
      status: isAssigned
          ? VolunteerTaskStatus.assigned
          : VolunteerTaskStatus.open,
    );
  }

  Future<void> enterDigits(WidgetTester tester, String code) async {
    for (var i = 0; i < code.length; i++) {
      await tester.enterText(
        find.byKey(Key('volunteer_hub_handover_code_box_$i')),
        code[i],
      );
      await tester.pump();
    }
  }

  group('Screens 30–35 Hub Handover Workflow', () {
    testWidgets(
      'Routes Hub Transfer from Active Delivery to Hub Handover and Local Delivery to Confirm Delivery',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 12, 5, 11, 20);

        // 1. Hub Transfer -> VolunteerHubHandoverScreen
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildHubTransferTask(
                deliveryStage: VolunteerDeliveryStage.onTheWay,
              ),
              nowProvider: () => now,
              onDetectDeliveryLocation: () async =>
                  VolunteerPickupLocationSample(
                latitude: 9.6742,
                longitude: 80.0292,
                accuracyMeters: 10,
                recordedAt: now,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final arrivedBtn = find.byKey(
          const Key('volunteer_active_delivery_arrived_button'),
        );
        await tester.ensureVisible(arrivedBtn);
        await tester.tap(arrivedBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerHubHandoverScreen), findsOneWidget);
        expect(find.byType(VolunteerConfirmDeliveryScreen), findsNothing);

        // 2. Local Delivery -> VolunteerConfirmDeliveryScreen
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('local_delivery_routing_app'),
            home: VolunteerActiveDeliveryScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildHubTransferTask(
                id: 'task-local-1',
                deliveryMethod: VolunteerDeliveryMethod.localDelivery,
                deliveryStage: VolunteerDeliveryStage.onTheWay,
              ),
              nowProvider: () => now,
              onDetectDeliveryLocation: () async =>
                  VolunteerPickupLocationSample(
                latitude: 9.6742,
                longitude: 80.0292,
                accuracyMeters: 10,
                recordedAt: now,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(arrivedBtn);
        await tester.tap(arrivedBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerConfirmDeliveryScreen), findsOneWidget);
        expect(find.byType(VolunteerHubHandoverScreen), findsNothing);
      },
    );

    testWidgets(
      'Screen 30/31/33/35 enforces mandatory photo, 6-digit code, Call, incorrect-code red state, recovery, duplicate protection, and Back to My Tasks completion',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 12, 5, 11, 24);
        final calledNumbers = <String>[];
        var attemptsLeft = 3;
        var verifyCalls = 0;
        var returnNetworkError = false;
        var returnExpired = false;
        Completer<VolunteerHubHandoverVerificationResult>? pendingCompleter;
        VolunteerTaskItem? backToTasksArg;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: VolunteerHubHandoverScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildHubTransferTask(),
              nowProvider: () => now,
              onCallContact: (phone) async {
                calledNumbers.add(phone);
                return true;
              },
              onPickHandoverPhoto: () async => VolunteerPickedImage(
                bytes: _kSamplePngBytes,
                fileName: 'hub_handover.png',
                mimeType: 'image/png',
              ),
              onRequestCoordinatorRecovery: (_, _) async {
                attemptsLeft = 3;
                return const VolunteerHubHandoverRecoveryResult(
                  supported: true,
                  didResetAttempts: true,
                  remainingAttempts: 3,
                  message: 'Coordinator code reset. 3 tries restored.',
                );
              },
              onVerifyHubHandover: (req) async {
                verifyCalls++;
                if (pendingCompleter != null) {
                  return pendingCompleter.future;
                }
                if (returnNetworkError) {
                  return const VolunteerHubHandoverVerificationResult(
                    status: VolunteerHubHandoverVerificationStatus.networkError,
                  );
                }
                if (returnExpired) {
                  return const VolunteerHubHandoverVerificationResult(
                    status: VolunteerHubHandoverVerificationStatus.expiredCode,
                  );
                }
                if (req.enteredCode != '042910') {
                  attemptsLeft -= 1;
                  return VolunteerHubHandoverVerificationResult(
                    status: attemptsLeft <= 0
                        ? VolunteerHubHandoverVerificationStatus
                            .attemptsExhausted
                        : VolunteerHubHandoverVerificationStatus.incorrectCode,
                    remainingAttempts: attemptsLeft,
                  );
                }
                final confirmation = VolunteerHubHandoverConfirmation(
                  taskId: req.task.id,
                  volunteerId: req.volunteer.volunteerId!,
                  hubName: 'Nallur Relief Hub',
                  coordinatorName: 'Ms. Nirmala Devi',
                  items: req.items,
                  confirmedAt: now,
                  idempotencyKey: req.idempotencyKey,
                  isSynced: true,
                  isSimulated: false,
                  photoFileName: req.photoEvidence.fileName,
                );
                return VolunteerHubHandoverVerificationResult(
                  status: VolunteerHubHandoverVerificationStatus.verified,
                  confirmation: confirmation,
                  updatedCompletedToday: 1,
                  updatedTask: req.task.copyWith(
                    status: VolunteerTaskStatus.completed,
                    deliveryStage: VolunteerDeliveryStage.delivered,
                    deliveredAt: now,
                    hubHandoverConfirmation: confirmation,
                    isCompletedToday: true,
                  ),
                );
              },
              onBackToMyTasks: (task) => backToTasksArg = task,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Screen 30 initial assertions
        expect(find.text('Hub handover'), findsOneWidget);
        expect(find.text('Task DN-4082 · Hub transfer'), findsOneWidget);
        expect(find.text('Nallur Relief Hub'), findsOneWidget);
        expect(find.text('Temple Road, Nallur'), findsOneWidget);
        expect(find.text('Ms. Nirmala Devi'), findsNWidgets(2));
        expect(find.text('20 food packs'), findsOneWidget);
        expect(find.text('Arrived at hub'), findsOneWidget);
        expect(find.text('HUB COORDINATOR'), findsOneWidget);
        expect(find.text('076 987 6543'), findsOneWidget);
        expect(find.text('Still needed: code and photo'), findsOneWidget);

        final submitBtn = find.byKey(
          const Key('volunteer_hub_handover_submit_button'),
        );
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);

        // Call coordinator
        final callBtn = find.byKey(
          const Key('volunteer_hub_handover_call_button'),
        );
        await tester.ensureVisible(callBtn);
        await tester.tap(callBtn);
        await tester.pumpAndSettle();
        expect(calledNumbers, ['076 987 6543']);

        // Enter 6 digits (with leading zero) WITHOUT photo -> still disabled
        await enterDigits(tester, '058100');
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);
        expect(find.text('Still needed: handover photo'), findsOneWidget);
        expect(verifyCalls, 0);

        // Capture mandatory handover photo -> enables Confirm handover (Screen 31)
        final photoCard = find.byKey(
          const Key('volunteer_hub_handover_photo_card'),
        );
        await tester.ensureVisible(photoCard);
        await tester.tap(photoCard);
        await tester.pumpAndSettle();

        expect(find.text('Handover photo added'), findsOneWidget);
        expect(find.text('Photo of the items at the hub'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_hub_handover_photo_thumbnail')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_hub_handover_photo_check_icon')),
          findsOneWidget,
        );
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNotNull);

        // Remove photo -> disables Confirm handover again
        final removePhotoBtn = find.byKey(
          const Key('volunteer_hub_handover_remove_photo_button'),
        );
        await tester.ensureVisible(removePhotoBtn);
        await tester.tap(removePhotoBtn);
        await tester.pumpAndSettle();
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);

        // Re-capture photo
        await tester.ensureVisible(photoCard);
        await tester.tap(photoCard);
        await tester.pumpAndSettle();
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNotNull);

        // Network failure -> preserves photo and does not decrement attempts
        returnNetworkError = true;
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(attemptsLeft, 3);
        expect(find.text('Handover photo added'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        returnNetworkError = false;

        // Incorrect code -> Screen 33 red state + 2 tries left + disables submit until edited
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_hub_handover_error_icon')),
          findsOneWidget,
        );
        expect(find.text('Incorrect code · 2 tries left'), findsOneWidget);
        expect(find.text('Handover photo added'), findsOneWidget);
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);

        // Verify red border & background on digit box
        final box0Container = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.byKey(const Key('volunteer_hub_handover_code_box_0')),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final dec = box0Container.decoration! as BoxDecoration;
        expect(dec.color, const Color(0xFFFEEEEE));
        expect(
          (dec.border! as Border).top.color,
          VolunteerRegPalette.requiredRed,
        );

        // Expired code handling
        returnExpired = true;
        await enterDigits(tester, '111111');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(
          find.text(
            VolunteerRegistrationL10n(VolunteerLanguage.en)
                .handoverExpiredCodeError,
          ),
          findsOneWidget,
        );
        returnExpired = false;

        // Exhaust remaining 2 attempts -> locked out -> recover via dialog
        await enterDigits(tester, '222222');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.text('Incorrect code · 1 try left'), findsOneWidget);

        await enterDigits(tester, '333333');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);

        final recoveryLink = find.byKey(
          const Key('volunteer_hub_handover_cant_find_code_link'),
        );
        await tester.ensureVisible(recoveryLink);
        await tester.tap(recoveryLink);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const Key('volunteer_hub_handover_request_recovery_button'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        // Enter valid code with leading zero & prevent duplicate submission while in flight
        await enterDigits(tester, '042910');
        final callsBeforeSubmit = verifyCalls;
        pendingCompleter = Completer<VolunteerHubHandoverVerificationResult>();
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pump();
        await tester.tap(submitBtn);
        await tester.pump();
        expect(verifyCalls, callsBeforeSubmit + 1);

        final confirmation = VolunteerHubHandoverConfirmation(
          taskId: 'task-hub-4082',
          volunteerId: 'VOL-1024',
          hubName: 'Nallur Relief Hub',
          coordinatorName: 'Ms. Nirmala Devi',
          items: const [
            VolunteerDeliveryQuantityEntry(
              itemId: 'item_1',
              itemName: 'food packs',
              unit: 'food packs',
              collectedQuantity: 20,
              deliveredQuantity: 20,
            ),
          ],
          confirmedAt: now,
          idempotencyKey: 'hub-done',
          isSynced: true,
          isSimulated: false,
          photoFileName: 'hub_handover.png',
        );
        pendingCompleter.complete(
          VolunteerHubHandoverVerificationResult(
            status: VolunteerHubHandoverVerificationStatus.verified,
            confirmation: confirmation,
          ),
        );
        await tester.pumpAndSettle();

        // Screen 35 Handover Completed assertions
        expect(find.byType(VolunteerHubHandoverCompletedScreen), findsOneWidget);
        expect(find.text('Handover'), findsOneWidget);
        expect(find.text('Handover completed'), findsOneWidget);
        expect(
          find.text('The server verified the handover. This task is now complete.'),
          findsOneWidget,
        );
        expect(find.text('DN-4082'), findsOneWidget);
        expect(find.text('Nallur Relief Hub'), findsOneWidget);
        expect(find.text('Ms. Nirmala Devi'), findsOneWidget);
        expect(find.text('20 food packs'), findsOneWidget);
        expect(find.text('5 Dec 2026, 11:24 AM'), findsOneWidget);

        final backToTasksBtn = find.byKey(
          const Key('volunteer_hub_completed_back_to_tasks_button'),
        );
        await tester.ensureVisible(backToTasksBtn);
        await tester.tap(backToTasksBtn);
        await tester.pumpAndSettle();
        expect(backToTasksArg?.isDeliveryCompleted, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Blocks unauthorized access, clears completed hub task from Dashboard, and renders EN/TA/SI across 320px–430px without overflow',
      (WidgetTester tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // Unauthorized view hides coordinator details & code inputs
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHubHandoverScreen(
              applicationRecord: buildApprovedVolunteer(approved: false),
              task: buildHubTransferTask(isAssigned: false),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_hub_handover_unauthorized_view')),
          findsOneWidget,
        );
        expect(find.text('Ms. Nirmala Devi'), findsNothing);
        expect(find.text('076 987 6543'), findsNothing);

        // Responsive EN / TA / SI check
        for (final width in const [320.0, 360.0, 393.0, 430.0]) {
          for (final lang in VolunteerLanguage.values) {
            tester.view.physicalSize = Size(width, 852);
            tester.view.devicePixelRatio = 1.0;

            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey('hub_resp_${lang.code}_$width'),
                home: VolunteerHubHandoverScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  task: buildHubTransferTask(),
                  initialLanguage: lang,
                  onVerifyHubHandover: (_) async =>
                      const VolunteerHubHandoverVerificationResult(
                    status: VolunteerHubHandoverVerificationStatus
                        .serviceUnavailable,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            final submitBtn = find.byKey(
              const Key('volunteer_hub_handover_submit_button'),
            );
            await tester.ensureVisible(submitBtn);
            await tester.pumpAndSettle();
            expect(
              tester.getRect(submitBtn).bottom,
              lessThanOrEqualTo(
                tester.getRect(find.byType(VolunteerBottomNavBar)).top,
              ),
            );
            expect(tester.takeException(), isNull);
          }
        }

        // Dashboard clears completed Hub Transfer task from active tasks
        tester.view.physicalSize = const Size(393, 852);
        final activeHubTask = buildHubTransferTask(
          deliveryStage: VolunteerDeliveryStage.onTheWay,
        );
        final now = DateTime(2026, 12, 5, 11, 24);
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('hub_dashboard_clear_app'),
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialState: VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.online,
                hasInternetConnection: true,
                completedToday: 0,
                activeTask: activeHubTask,
              ),
              nowProvider: () => now,
              onDetectDeliveryLocation: () async =>
                  VolunteerPickupLocationSample(
                latitude: 9.6742,
                longitude: 80.0292,
                accuracyMeters: 10,
                recordedAt: now,
              ),
              onPickDeliveryPhoto: () async => VolunteerPickedImage(
                bytes: _kSamplePngBytes,
                fileName: 'hub.png',
                mimeType: 'image/png',
              ),
              onVerifyHubHandover: (req) async {
                final confirmation = VolunteerHubHandoverConfirmation(
                  taskId: req.task.id,
                  volunteerId: req.volunteer.volunteerId!,
                  hubName: 'Nallur Relief Hub',
                  coordinatorName: 'Ms. Nirmala Devi',
                  items: req.items,
                  confirmedAt: now,
                  idempotencyKey: req.idempotencyKey,
                  photoFileName: req.photoEvidence.fileName,
                );
                return VolunteerHubHandoverVerificationResult(
                  status: VolunteerHubHandoverVerificationStatus.verified,
                  confirmation: confirmation,
                  updatedCompletedToday: 1,
                  updatedTask: req.task.copyWith(
                    status: VolunteerTaskStatus.completed,
                    deliveryStage: VolunteerDeliveryStage.delivered,
                    deliveredAt: now,
                    hubHandoverConfirmation: confirmation,
                    isCompletedToday: true,
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_active_task_tap_target')),
        );
        await tester.pumpAndSettle();

        final activeArrived = find.byKey(
          const Key('volunteer_active_delivery_arrived_button'),
        );
        await tester.ensureVisible(activeArrived);
        await tester.tap(activeArrived);
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerHubHandoverScreen), findsOneWidget);

        await enterDigits(tester, '123456');
        final photoCard = find.byKey(
          const Key('volunteer_hub_handover_photo_card'),
        );
        await tester.ensureVisible(photoCard);
        await tester.tap(photoCard);
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(
          const Key('volunteer_hub_handover_submit_button'),
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerHubHandoverCompletedScreen), findsOneWidget);

        final backToTasksBtn = find.byKey(
          const Key('volunteer_hub_completed_back_to_tasks_button'),
        );
        await tester.ensureVisible(backToTasksBtn);
        await tester.tap(backToTasksBtn);
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);
        expect(find.text('1'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
