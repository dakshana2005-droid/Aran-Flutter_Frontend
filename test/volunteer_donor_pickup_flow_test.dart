import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_collection_confirmed_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_donor_pickup_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_pickup_identity_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_task_details_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_verify_pickup_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_bottom_nav_bar.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_emergency_sos_popup.dart';
import 'package:aran/rescuelink_volunteer_preview.dart';

void main() {
  tearDown(() {
    VolunteerPickupVerificationSessionStore.instance.clear();
  });
  VolunteerApplicationRecord buildApprovedVolunteer({
    bool isSimulatedPreview = false,
    bool approved = true,
  }) {
    return VolunteerApplicationRecord(
      applicationId: 'APP-DN-01',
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

  VolunteerTaskItem buildDonorPickupTask({
    bool isAssigned = true,
    VolunteerPickupStage pickupStage = VolunteerPickupStage.accepted,
    double? pickupLat = 9.6615,
    double? pickupLon = 80.0255,
    bool isSimulatedPreviewData = false,
  }) {
    return VolunteerTaskItem(
      id: 'task-dn-4082',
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
      protectedDropoffAddress: 'Jaffna area',
      protectedContactPhone: '077 456 7890',
      pickupLatitude: pickupLat,
      pickupLongitude: pickupLon,
      pickupStage: pickupStage,
      isAssigned: isAssigned,
      status: isAssigned
          ? VolunteerTaskStatus.assigned
          : VolunteerTaskStatus.open,
      isSimulatedPreviewData: isSimulatedPreviewData,
    );
  }

  group('Donor Pickup Geofence & QR Token Validation Unit Tests', () {
    test('isWithinPickupArrivalRange enforces 100m radius, recency, and GPS accuracy', () {
      final now = DateTime(2026, 12, 4, 10, 30, 0);
      final task = buildDonorPickupTask();

      // Within ~11 m, recent & accurate -> true
      expect(
        isWithinPickupArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6616,
            longitude: 80.0255,
            accuracyMeters: 12,
            recordedAt: now.subtract(const Duration(seconds: 5)),
          ),
          now: now,
        ),
        isTrue,
      );

      // ~445 m away -> false
      expect(
        isWithinPickupArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6655,
            longitude: 80.0255,
            accuracyMeters: 10,
            recordedAt: now,
          ),
          now: now,
        ),
        isFalse,
      );

      // Permission denied -> false
      expect(
        isWithinPickupArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6615,
            longitude: 80.0255,
            accuracyMeters: 10,
            recordedAt: now,
            isPermissionDenied: true,
          ),
          now: now,
        ),
        isFalse,
      );

      // Stale (> 2 min old) -> false
      expect(
        isWithinPickupArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6615,
            longitude: 80.0255,
            accuracyMeters: 10,
            recordedAt: now.subtract(const Duration(minutes: 4)),
          ),
          now: now,
        ),
        isFalse,
      );

      // Unreliable accuracy (> 100 m) -> false
      expect(
        isWithinPickupArrivalRange(
          task: task,
          sample: VolunteerPickupLocationSample(
            latitude: 9.6615,
            longitude: 80.0255,
            accuracyMeters: 250,
            recordedAt: now,
          ),
          now: now,
        ),
        isFalse,
      );

      // Task without pickup coordinates -> false
      expect(
        isWithinPickupArrivalRange(
          task: buildDonorPickupTask(pickupLat: null, pickupLon: null),
          sample: VolunteerPickupLocationSample(
            latitude: 9.6615,
            longitude: 80.0255,
            accuracyMeters: 10,
            recordedAt: now,
          ),
          now: now,
        ),
        isFalse,
      );
    });

    test('VolunteerPickupQrToken binds to active task, volunteer ID, expiry, and single-use', () {
      final now = DateTime(2026, 12, 4, 10, 30, 0);
      final token = VolunteerPickupQrToken(
        qrPayload: 'SRV-TOKEN-99',
        taskId: 'task-dn-4082',
        volunteerId: 'VOL-1024',
        issuedAt: now,
        expiresAt: now.add(const Duration(seconds: 42)),
      );

      expect(
        token.isValidFor(
          activeTaskId: 'task-dn-4082',
          activeVolunteerId: 'VOL-1024',
          now: now.add(const Duration(seconds: 20)),
        ),
        isTrue,
      );
      expect(
        token.isValidFor(
          activeTaskId: 'task-other',
          activeVolunteerId: 'VOL-1024',
          now: now,
        ),
        isFalse,
      );
      expect(
        token.isValidFor(
          activeTaskId: 'task-dn-4082',
          activeVolunteerId: 'VOL-OTHER',
          now: now,
        ),
        isFalse,
      );
      expect(
        token.isValidFor(
          activeTaskId: 'task-dn-4082',
          activeVolunteerId: 'VOL-1024',
          now: now.add(const Duration(seconds: 43)),
        ),
        isFalse,
      );

      final redeemed = VolunteerPickupQrToken(
        qrPayload: 'SRV-TOKEN-99',
        taskId: 'task-dn-4082',
        volunteerId: 'VOL-1024',
        issuedAt: now,
        expiresAt: now.add(const Duration(seconds: 42)),
        isRedeemed: true,
      );
      expect(
        redeemed.isValidFor(
          activeTaskId: 'task-dn-4082',
          activeVolunteerId: 'VOL-1024',
          now: now,
        ),
        isFalse,
      );
    });
  });

  group('Screens 18, 19 & 20 Donor Pickup & Volunteer ID Widget Tests', () {
    testWidgets(
      'Accepting a donor pickup task from Dashboard -> Task Details opens Screen 18, preserves state on Back, and blocks unauthorized access',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final openTask = buildDonorPickupTask(isAssigned: false);
        final simulatedSampleNotifier =
            ValueNotifier<VolunteerPickupLocationSample?>(null);
        addTearDown(simulatedSampleNotifier.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialState: VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.online,
                hasInternetConnection: true,
                nearbyTasks: [openTask],
              ),
              simulatedPickupLocationListenable: simulatedSampleNotifier,
              onDetectPickupLocation: () async =>
                  const VolunteerPickupLocationSample(isUnavailable: true),
              onAcceptTask: (task) async => task.copyWith(
                isAssigned: true,
                status: VolunteerTaskStatus.assigned,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap View -> Task Details (Screen 17), then Accept task -> Screen 18
        await tester.ensureVisible(
          find.byKey(Key('volunteer_dashboard_view_task_${openTask.id}')),
        );
        await tester.tap(
          find.byKey(Key('volunteer_dashboard_view_task_${openTask.id}')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerTaskDetailsScreen), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('volunteer_task_accept_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_task_accept_button')));
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerDonorPickupScreen), findsOneWidget);
        expect(find.text('Donor pickup'), findsOneWidget);
        expect(find.text('Task DN-4082 · Food packs'), findsOneWidget);
        expect(find.text('R. Thivakaran'), findsOneWidget);
        expect(find.text('077 456 7890'), findsOneWidget);
        expect(find.text('20 food packs · about 10 kg'), findsOneWidget);
        expect(find.text('Today, 10 AM – 12 PM'), findsOneWidget);
        expect(find.text('Jaffna area'), findsOneWidget);
        // No language selector on Screen 18; My Tasks highlighted
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        final navBar = tester.widget<VolunteerBottomNavBar>(
          find.byType(VolunteerBottomNavBar),
        );
        expect(navBar.activeTab, VolunteerNavTab.myTasks);

        // Back navigation returns to Dashboard preserving accepted activeTask without duplicates
        await tester.tap(
          find.byKey(const Key('volunteer_donor_pickup_back_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);
        expect(find.text('Food packs'), findsOneWidget);
        expect(
          find.byKey(Key('volunteer_dashboard_task_${openTask.id}')),
          findsNothing,
        );

        // Tapping Active Task resumes Donor Pickup cleanly
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_active_task_tap_target')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerDonorPickupScreen), findsOneWidget);

        // Unauthorized volunteer or unassigned task must hide private donor details
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('unauth_pickup_app'),
            home: VolunteerDonorPickupScreen(
              applicationRecord: buildApprovedVolunteer(approved: false),
              task: buildDonorPickupTask(isAssigned: false),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_donor_pickup_unauthorized_view')),
          findsOneWidget,
        );
        expect(find.text('R. Thivakaran'), findsNothing);
        expect(find.text('077 456 7890'), findsNothing);
        expect(
          find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Live app (no simulated navigation): Navigate to pickup opens the volunteer ID screen directly, out of range and without recording arrival',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 4, 10, 30, 0);
        final simLocationNotifier = ValueNotifier<VolunteerPickupLocationSample?>(
          VolunteerPickupLocationSample(
            latitude: 9.6655, // > 400 m away
            longitude: 80.0255,
            accuracyMeters: 10,
            recordedAt: now,
          ),
        );
        addTearDown(simLocationNotifier.dispose);

        var arrivalCalls = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerDonorPickupScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDonorPickupTask(),
              nowProvider: () => now,
              simulatedLocationListenable: simLocationNotifier,
              onMarkArrived: (task) async {
                arrivalCalls++;
                return null;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final navigate = find.byKey(
          const Key('volunteer_donor_pickup_navigate_button'),
        );
        await tester.ensureVisible(navigate);
        await tester.tap(navigate);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerPickupIdentityScreen), findsOneWidget);
        expect(find.text('Your volunteer ID'), findsOneWidget);
        expect(arrivalCalls, 0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Screen 18 disables arrival outside 100m or on denied GPS; Navigate alone does not unlock; Screen 19 enables arrival within 100m, prevents duplicates, and transitions to Screen 20',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 4, 10, 30, 0);
        final simLocationNotifier = ValueNotifier<VolunteerPickupLocationSample?>(
          VolunteerPickupLocationSample(
            latitude: 9.6655, // > 400 m away
            longitude: 80.0255,
            accuracyMeters: 10,
            recordedAt: now,
          ),
        );
        addTearDown(simLocationNotifier.dispose);

        var navigateCount = 0;
        var callCount = 0;
        var problemReportReason = '';
        var arrivalCalls = 0;
        Completer<VolunteerTaskItem?>? arrivalCompleter;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerDonorPickupScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDonorPickupTask(),
              nowProvider: () => now,
              simulatedLocationListenable: simLocationNotifier,
              onNavigateToPickup: (_) async {
                navigateCount++;
                return true;
              },
              onCallDonor: (_) async {
                callCount++;
                return true;
              },
              onReportProblem: (_, reason) async {
                problemReportReason = reason;
                return true;
              },
              onMarkArrived: (task) async {
                arrivalCalls++;
                arrivalCompleter = Completer<VolunteerTaskItem?>();
                return arrivalCompleter!.future;
              },
              onIssueQrToken: (vol, task) async => VolunteerPickupQrToken(
                qrPayload: 'SRV-QR-4082',
                taskId: task.id,
                volunteerId: vol.volunteerId!,
                issuedAt: now,
                expiresAt: now.add(const Duration(seconds: 42)),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Screen 18: Out of range -> Navigate enabled, I've arrived & distance helper removed
        expect(find.text('Navigate to pickup'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_donor_pickup_distance_helper')),
          findsNothing,
        );

        // Press Navigate -> does NOT unlock arrival when still out of range
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_donor_pickup_navigate_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_donor_pickup_navigate_button')),
        );
        await tester.pumpAndSettle();
        expect(navigateCount, 1);
        expect(callCount, 0);
        expect(arrivalCalls, 0);
        expect(find.byType(VolunteerPickupIdentityScreen), findsNothing);

        // Call button dials cleanly when explicitly tapped
        await tester.tap(
          find.byKey(const Key('volunteer_donor_pickup_call_button')),
        );
        await tester.pumpAndSettle();
        expect(callCount, 1);

        // Report problem dialog works cleanly
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_donor_pickup_report_problem_link')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_donor_pickup_report_problem_link')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_task_problem_reason_field')),
          'Gate locked',
        );
        await tester.tap(
          find.byKey(const Key('volunteer_task_problem_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(problemReportReason, 'Gate locked');
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Permission denied keeps arrival blocked
        simLocationNotifier.value =
            const VolunteerPickupLocationSample(isPermissionDenied: true);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_donor_pickup_distance_helper')),
          findsNothing,
        );
        expect(arrivalCalls, 0);
        expect(find.byType(VolunteerPickupIdentityScreen), findsNothing);

        // Within 100 m with valid accurate recent GPS -> switches to Screen 19
        // without auto-navigating to Screen 20
        simLocationNotifier.value = VolunteerPickupLocationSample(
          latitude: 9.6616,
          longitude: 80.0255,
          accuracyMeters: 12,
          recordedAt: now,
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_donor_pickup_distance_helper')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_donor_pickup_arrival_badge')),
          findsOneWidget,
        );
        expect(find.text('Navigate again'), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        expect(find.byType(VolunteerPickupIdentityScreen), findsNothing);
        expect(arrivalCalls, 0);

        // Rapid double-tap on I've arrived submits strictly once
        final arrivedFinder = find.byKey(
          const Key('volunteer_donor_pickup_arrived_button'),
        );
        await tester.ensureVisible(arrivedFinder);
        await tester.tap(arrivedFinder);
        await tester.pump();
        await tester.tap(arrivedFinder);
        await tester.pump();
        expect(arrivalCalls, 1);

        // Backend confirms arrival -> navigates to Screen 20
        arrivalCompleter!.complete(
          buildDonorPickupTask(
            pickupStage: VolunteerPickupStage.arrived,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerPickupIdentityScreen), findsOneWidget);
        expect(find.text('Your volunteer ID'), findsOneWidget);
        expect(find.text('Suresh Kumar'), findsOneWidget);
        expect(find.text('Volunteer ID · VOL-1024'), findsOneWidget);
        expect(find.text('DN-4082'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_pickup_verified_badge')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_pickup_open_qr_button')),
          findsOneWidget,
        );
        // QR code is no longer permanently visible on the ID card
        expect(find.byKey(const Key('volunteer_pickup_qr_paint')), findsNothing);
        // Never leaks NIC/registration sensitive strings
        expect(find.textContaining('••••••••1234'), findsNothing);

        // Verified badge and QR icon button do not overlap
        final badgeRect = tester.getRect(
          find.byKey(const Key('volunteer_pickup_verified_badge')),
        );
        final qrBtnRect = tester.getRect(
          find.byKey(const Key('volunteer_pickup_open_qr_button')),
        );
        expect(badgeRect.overlaps(qrBtnRect), isFalse);

        // Tap QR icon button -> opens compact modal popup with QR & validity
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_open_qr_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_pickup_qr_dialog')),
          findsOneWidget,
        );
        expect(find.text('Volunteer QR Code'), findsOneWidget);
        expect(find.byKey(const Key('volunteer_pickup_qr_paint')), findsOneWidget);
        expect(find.text('Valid for this task only'), findsOneWidget);
        expect(find.text('Code refreshes in 0:42.'), findsOneWidget);
        expect(
          find.text('Expired or already-used codes will not work.'),
          findsOneWidget,
        );
        expect(find.textContaining("Screenshots won't work"), findsNothing);

        // Close modal popup returns cleanly to unchanged Screen 20
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_qr_dialog_close_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('volunteer_pickup_qr_dialog')), findsNothing);
        expect(find.byType(VolunteerPickupIdentityScreen), findsOneWidget);

        // Back from Screen 20 to Screen 19 preserves Arrived state & avoids duplicate arrival calls
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_identity_back_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerDonorPickupScreen), findsOneWidget);
        await tester.ensureVisible(arrivedFinder);
        await tester.tap(arrivedFinder);
        await tester.pumpAndSettle();
        expect(arrivalCalls, 1);
        expect(find.byType(VolunteerPickupIdentityScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Screen 20 ticks QR countdown accurately, refreshes on expiry, handles simulated preview vs unavailable backend QR, Next action & Donor not here',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var clock = DateTime(2026, 12, 4, 11, 0, 0);
        var issueCount = 0;
        String? reportedReason;
        VolunteerTaskItem? nextTaskArg;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerPickupIdentityScreen(
              applicationRecord:
                  buildApprovedVolunteer(isSimulatedPreview: true),
              task: buildDonorPickupTask(
                pickupStage: VolunteerPickupStage.arrived,
                isSimulatedPreviewData: true,
              ),
              nowProvider: () => clock,
              onIssueQrToken: (vol, task) async {
                issueCount++;
                return VolunteerPickupQrToken(
                  qrPayload: 'PREVIEW-TOKEN-$issueCount',
                  taskId: task.id,
                  volunteerId: vol.volunteerId!,
                  issuedAt: clock,
                  expiresAt: clock.add(
                    Duration(seconds: issueCount == 1 ? 3 : 45),
                  ),
                  isSimulated: true,
                );
              },
              onReportProblem: (_, reason) async {
                reportedReason = reason;
                return true;
              },
              onNextEnterDonorCode: (_, task, token) async {
                nextTaskArg = task;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(issueCount, 1);
        // Permanently visible QR is omitted from card until button is tapped
        expect(find.byKey(const Key('volunteer_pickup_qr_paint')), findsNothing);

        await tester.tap(
          find.byKey(const Key('volunteer_pickup_open_qr_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Code refreshes in 0:03.'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_pickup_simulated_qr_badge')),
          findsOneWidget,
        );

        // Closing popup and advancing 2s does NOT reset token validity (stays single issue, 0:01 remaining)
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_qr_dialog_close_button')),
        );
        await tester.pumpAndSettle();
        clock = clock.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 1));
        expect(issueCount, 1);

        await tester.tap(
          find.byKey(const Key('volunteer_pickup_open_qr_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Code refreshes in 0:01.'), findsOneWidget);

        // Expire token while open -> auto-refreshes via onIssueQrToken
        clock = clock.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(issueCount, 2);
        expect(find.text('Code refreshes in 0:45.'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('volunteer_pickup_qr_dialog_close_button')),
        );
        await tester.pumpAndSettle();

        // Donor not here reuses existing problem report flow
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_pickup_donor_not_here_link')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_donor_not_here_link')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_task_problem_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(reportedReason, 'Donor not here?');
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Next button invokes donor-code verification hook cleanly
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
        );
        await tester.pumpAndSettle();
        expect(nextTaskArg?.id, 'task-dn-4082');

        // Live mode shows a task-bound volunteer ID QR (no preview badge);
        // pickup itself is verified through the donor's server QR / OTP.
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('no_qr_backend_app'),
            home: VolunteerPickupIdentityScreen(
              applicationRecord: buildApprovedVolunteer(
                isSimulatedPreview: false,
              ),
              task: buildDonorPickupTask(
                pickupStage: VolunteerPickupStage.arrived,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_open_qr_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_pickup_qr_error_text')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_pickup_qr_paint')),
          findsOneWidget,
        );
        expect(find.textContaining('DEV PREVIEW'), findsNothing);
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_qr_dialog_close_button')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Screens 18, 19 & 20 render English, Tamil, and Sinhala without overflow and preserve the 3-second SOS popup interaction',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 4, 12, 0);

        for (final lang in VolunteerLanguage.values) {
          final l10n = VolunteerRegistrationL10n(lang);

          // Screen 18 (Before arrival)
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('s18_${lang.code}'),
              home: VolunteerDonorPickupScreen(
                applicationRecord: buildApprovedVolunteer(),
                task: buildDonorPickupTask(),
                initialLanguage: lang,
                initialLocationSample: VolunteerPickupLocationSample(
                  latitude: 9.6655,
                  longitude: 80.0255,
                  accuracyMeters: 15,
                  recordedAt: now,
                ),
                nowProvider: () => now,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(l10n.donorPickupTitle), findsOneWidget);
          expect(find.text(l10n.navigateToPickupButton), findsOneWidget);
          expect(find.text(l10n.iveArrivedButton), findsNothing);
          expect(find.text(l10n.unlocksWithin100mHelper), findsNothing);
          expect(tester.takeException(), isNull);

          // Screen 19 (Within 100m) + verify 3s SOS hold popup on Dashboard-wired callback
          var sosPopupOpened = false;
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('s19_${lang.code}'),
              home: Builder(
                builder: (ctx) => VolunteerDonorPickupScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  task: buildDonorPickupTask(),
                  initialLanguage: lang,
                  initialLocationSample: VolunteerPickupLocationSample(
                    latitude: 9.6615,
                    longitude: 80.0255,
                    accuracyMeters: 10,
                    recordedAt: now,
                  ),
                  nowProvider: () => now,
                  onSosTriggered: () {
                    sosPopupOpened = true;
                    showVolunteerEmergencySosPopup(
                      context: ctx,
                      applicationRecord: buildApprovedVolunteer(),
                      l10n: l10n,
                      hasInternetConnection: false,
                    );
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(l10n.navigateAgainButton), findsOneWidget);
          expect(find.text(l10n.iveArrivedButton), findsOneWidget);
          expect(tester.takeException(), isNull);

          if (lang == VolunteerLanguage.ta) {
            final sosBtn = find.byKey(const Key('volunteer_nav_sos_button'));
            final gesture = await tester.startGesture(tester.getCenter(sosBtn));
            await tester.pump(const Duration(milliseconds: 3100));
            await gesture.up();
            await tester.pumpAndSettle();
            expect(sosPopupOpened, isTrue);
            expect(find.byType(VolunteerEmergencySosPopup), findsOneWidget);
            await tester.tap(
              find.byKey(const Key('volunteer_sos_popup_close_button')),
            );
            await tester.pumpAndSettle();
          }

          // Screen 20 (Your Volunteer ID)
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('s20_${lang.code}'),
              home: VolunteerPickupIdentityScreen(
                applicationRecord: buildApprovedVolunteer(),
                task: buildDonorPickupTask(
                  pickupStage: VolunteerPickupStage.arrived,
                ),
                initialLanguage: lang,
                nowProvider: () => now,
                initialQrToken: VolunteerPickupQrToken(
                  qrPayload: 'TOKEN-${lang.code}',
                  taskId: 'task-dn-4082',
                  volunteerId: 'VOL-1024',
                  issuedAt: now,
                  expiresAt: now.add(const Duration(seconds: 42)),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(l10n.yourVolunteerIdTitle), findsOneWidget);
          expect(find.text(l10n.verifiedVolunteerBadge), findsOneWidget);
          expect(find.text(l10n.enterDonorCodeButton), findsOneWidget);
          expect(find.text(l10n.nextEnterDonorCodeButton), findsNothing);
          expect(find.text(l10n.orDividerLabel), findsOneWidget);
          expect(find.text(l10n.scanQrCodeButton), findsOneWidget);
          expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
          expect(find.byIcon(Icons.dialpad_rounded), findsOneWidget);
          expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);
          final enterCodeRect = tester.getRect(
            find.byKey(const Key('volunteer_pickup_next_enter_code_button')),
          );
          final scanQrRect = tester.getRect(
            find.byKey(const Key('volunteer_pickup_scan_qr_button')),
          );
          expect(enterCodeRect.width, closeTo(scanQrRect.width, 0.5));
          expect(
            find.byKey(const Key('volunteer_pickup_open_qr_button')),
            findsOneWidget,
          );
          final cardBadgeRect = tester.getRect(
            find.byKey(const Key('volunteer_pickup_verified_badge')),
          );
          final cardQrBtnRect = tester.getRect(
            find.byKey(const Key('volunteer_pickup_open_qr_button')),
          );
          expect(cardBadgeRect.overlaps(cardQrBtnRect), isFalse);

          // Open localized QR popup and verify without overflow
          await tester.tap(
            find.byKey(const Key('volunteer_pickup_open_qr_button')),
          );
          await tester.pumpAndSettle();
          expect(find.text(l10n.volunteerQrCodeTitle), findsOneWidget);
          expect(find.text(l10n.qrValidForThisTaskOnly), findsOneWidget);
          expect(find.text(l10n.expiredOrUsedCodesNote), findsOneWidget);
          await tester.tap(
            find.byKey(const Key('volunteer_pickup_qr_dialog_close_button')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        // Compact smaller screen size check (320x640) for Screen 20 card & QR popup
        tester.view.physicalSize = const Size(320, 640);
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('s20_compact_ta'),
            home: VolunteerPickupIdentityScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDonorPickupTask(
                pickupStage: VolunteerPickupStage.arrived,
              ),
              initialLanguage: VolunteerLanguage.ta,
              nowProvider: () => now,
              initialQrToken: VolunteerPickupQrToken(
                qrPayload: 'TOKEN-COMPACT',
                taskId: 'task-dn-4082',
                volunteerId: 'VOL-1024',
                issuedAt: now,
                expiresAt: now.add(const Duration(seconds: 42)),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .getRect(find.byKey(const Key('volunteer_pickup_verified_badge')))
              .overlaps(
                tester.getRect(
                  find.byKey(const Key('volunteer_pickup_open_qr_button')),
                ),
              ),
          isFalse,
        );
        await tester.tap(
          find.byKey(const Key('volunteer_pickup_open_qr_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('volunteer_pickup_qr_dialog')), findsOneWidget);
      },
    );

    testWidgets(
      'Screen 20 Scan QR code handles unavailable service, invalid/expired/unrelated/used QR tokens, and continues to manual quantity confirmation on valid QR without auto-confirming collection',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 7, 12, 0);

        // 1. Missing backend QR verification service -> still opens scanner first,
        //    then shows unavailable message after scanning and never fabricates verification
        var scannerOpenedWithoutBackend = false;
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerPickupIdentityScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDonorPickupTask(
                pickupStage: VolunteerPickupStage.arrived,
              ),
              nowProvider: () => now,
              initialQrToken: VolunteerPickupQrToken(
                qrPayload: 'VOL-TOKEN-1',
                taskId: 'task-dn-4082',
                volunteerId: 'VOL-1024',
                issuedAt: now,
                expiresAt: now.add(const Duration(seconds: 42)),
              ),
              onScanDonorQr: (_, _) async {
                scannerOpenedWithoutBackend = true;
                return 'RESCUELINK:PICKUP:DN-4082:123456';
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scanBtn = find.byKey(
          const Key('volunteer_pickup_scan_qr_button'),
        );
        await tester.ensureVisible(scanBtn);
        await tester.tap(scanBtn);
        await tester.pumpAndSettle();
        expect(scannerOpenedWithoutBackend, isTrue);
        expect(
          find.text(
            VolunteerRegistrationL10n(VolunteerLanguage.en)
                .qrVerificationServiceUnavailableError,
          ),
          findsOneWidget,
        );
        expect(find.byType(VolunteerVerifyPickupScreen), findsNothing);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // 2. Invalid, expired, unrelated, already-used QR tokens, then valid QR -> quantity confirmation
        final qrPayloads = <String>[
          'INVALID',
          'EXPIRED',
          'UNRELATED',
          'USED',
          'RESCUELINK:PICKUP:DN-4082:123456',
        ];
        var scanIndex = 0;
        var verifyPickupCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('qr_scan_flow_app'),
            home: VolunteerPickupIdentityScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDonorPickupTask(
                pickupStage: VolunteerPickupStage.arrived,
              ),
              nowProvider: () => now,
              initialQrToken: VolunteerPickupQrToken(
                qrPayload: 'VOL-TOKEN-2',
                taskId: 'task-dn-4082',
                volunteerId: 'VOL-1024',
                issuedAt: now,
                expiresAt: now.add(const Duration(seconds: 42)),
              ),
              onScanDonorQr: (_, _) async => qrPayloads[scanIndex++],
              onVerifyDonorQr: (_, task, payload) async {
                switch (payload) {
                  case 'INVALID':
                    return const VolunteerDonorQrVerificationResult(
                      status: VolunteerDonorQrVerificationStatus.invalid,
                    );
                  case 'EXPIRED':
                    return const VolunteerDonorQrVerificationResult(
                      status: VolunteerDonorQrVerificationStatus.expired,
                    );
                  case 'UNRELATED':
                    return const VolunteerDonorQrVerificationResult(
                      status: VolunteerDonorQrVerificationStatus.unrelatedTask,
                    );
                  case 'USED':
                    return const VolunteerDonorQrVerificationResult(
                      status: VolunteerDonorQrVerificationStatus.alreadyUsed,
                    );
                  default:
                    return const VolunteerDonorQrVerificationResult(
                      status: VolunteerDonorQrVerificationStatus.verified,
                      verifiedCode: '123456',
                    );
                }
              },
              onVerifyPickupCode: (request) async {
                verifyPickupCalled = true;
                expect(request.isQrVerified, isTrue);
                return VolunteerPickupVerificationResult(
                  status: VolunteerPickupVerificationStatus.verified,
                  confirmation: VolunteerPickupCollectionConfirmation(
                    taskId: request.task.id,
                    volunteerId: request.volunteer.volunteerId!,
                    donorName: 'R. Thivakaran',
                    items: request.items,
                    confirmedAt: now,
                    idempotencyKey: request.idempotencyKey,
                  ),
                  updatedTask: request.task.copyWith(
                    pickupStage: VolunteerPickupStage.collected,
                    collectedAt: now,
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = VolunteerRegistrationL10n(VolunteerLanguage.en);
        for (final expectedMsg in [
          l10n.donorQrInvalidError,
          l10n.donorQrExpiredError,
          l10n.donorQrUnrelatedTaskError,
          l10n.donorQrAlreadyUsedError,
        ]) {
          await tester.ensureVisible(scanBtn);
          await tester.tap(scanBtn);
          await tester.pumpAndSettle();
          expect(find.text(expectedMsg), findsOneWidget);
          expect(find.byType(VolunteerVerifyPickupScreen), findsNothing);
          await tester.pump(const Duration(seconds: 4));
          await tester.pumpAndSettle();
        }

        // Valid QR -> navigates to quantity confirmation WITHOUT auto-confirming collection
        await tester.ensureVisible(scanBtn);
        await tester.tap(scanBtn);
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerVerifyPickupScreen), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_verify_qr_verified_banner')),
          findsOneWidget,
        );
        expect(verifyPickupCalled, isFalse);

        final confirmBtn = find.byKey(
          const Key('volunteer_verify_confirm_collection_button'),
        );
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNull);

        final qtyCheckbox = find.byKey(
          const Key('volunteer_verify_quantity_checkbox'),
        );
        await tester.ensureVisible(qtyCheckbox);
        await tester.tap(qtyCheckbox);
        await tester.pump();
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(verifyPickupCalled, isTrue);
        expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Screen 20 maintains header, card, and spacing alignment across 320px, 360px, 390px, and 430px widths in English, Tamil, and Sinhala without overflow',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        final now = DateTime(2026, 12, 6, 12, 0);

        for (final width in const [320.0, 360.0, 390.0, 430.0]) {
          for (final lang in VolunteerLanguage.values) {
            tester.view.physicalSize = Size(width, 844);
            tester.view.devicePixelRatio = 1.0;

            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey('s20_align_${lang.code}_$width'),
                home: VolunteerPickupIdentityScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  task: buildDonorPickupTask(
                    pickupStage: VolunteerPickupStage.arrived,
                  ),
                  initialLanguage: lang,
                  unreadNotificationCount: 3,
                  nowProvider: () => now,
                  initialQrToken: VolunteerPickupQrToken(
                    qrPayload: 'TOKEN-${lang.code}-$width',
                    taskId: 'task-dn-4082',
                    volunteerId: 'VOL-1024',
                    issuedAt: now,
                    expiresAt: now.add(const Duration(seconds: 42)),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            // Header back arrow, logo/header, and notification bell align horizontally
            final backRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_identity_back_button')),
            );
            final bellRect = tester.getRect(
              find.byKey(
                const Key('volunteer_pickup_identity_notification_button'),
              ),
            );
            expect(
              (backRect.center.dy - bellRect.center.dy).abs(),
              lessThan(8.0),
            );

            // Card branding, verified badge, QR button, portrait, and volunteer name remain within bounds without overlap
            final cardRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_identity_card')),
            );
            final badgeRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_verified_badge')),
            );
            final qrBtnRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_open_qr_button')),
            );
            final portraitRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_portrait_box')),
            );
            final nameRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_volunteer_name')),
            );
            final infoColRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_profile_info_column')),
            );
            final assignedBoxRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_assigned_task_container')),
            );
            final assignedIconRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_assigned_task_icon')),
            );
            final assignedLabelRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_assigned_task_label')),
            );
            final assignedIdRect = tester.getRect(
              find.byKey(const Key('volunteer_pickup_assigned_task_id')),
            );
            final scrollRect = tester.getRect(
              find.byType(SingleChildScrollView),
            );
            final navRect = tester.getRect(find.byType(VolunteerBottomNavBar));

            expect(cardRect.left, closeTo(20.0, 0.5));
            expect(cardRect.right, closeTo(width - 20.0, 0.5));
            expect(badgeRect.overlaps(qrBtnRect), isFalse);
            expect(qrBtnRect.right, lessThanOrEqualTo(cardRect.right));
            expect(badgeRect.right, lessThanOrEqualTo(cardRect.right));
            expect(portraitRect.overlaps(nameRect), isFalse);
            expect(
              (infoColRect.center.dy - portraitRect.center.dy).abs(),
              lessThan(2.0),
            );
            expect(assignedBoxRect.top, greaterThan(portraitRect.bottom));
            expect(assignedBoxRect.left, closeTo(cardRect.left + 18.0, 0.5));
            expect(assignedBoxRect.right, closeTo(cardRect.right - 18.0, 0.5));
            expect(assignedIconRect.right, lessThanOrEqualTo(assignedLabelRect.left));
            expect(assignedLabelRect.right, lessThanOrEqualTo(assignedIdRect.left));
            expect(assignedIdRect.right, lessThanOrEqualTo(assignedBoxRect.right));
            expect(
              tester
                  .widget<Text>(
                    find.byKey(const Key('volunteer_pickup_assigned_task_label')),
                  )
                  .data,
              lang == VolunteerLanguage.en
                  ? 'Assigned task'
                  : VolunteerRegistrationL10n(lang).assignedTaskEyebrow,
            );
            expect(find.text('DN-4082'), findsOneWidget);
            expect(scrollRect.bottom, lessThanOrEqualTo(navRect.top));

            // Both actions can be reached cleanly without overlapping fixed bottom nav
            final nextBtnFinder = find.byKey(
              const Key('volunteer_pickup_next_enter_code_button'),
            );
            final donorNotHereFinder = find.byKey(
              const Key('volunteer_pickup_donor_not_here_link'),
            );
            await tester.ensureVisible(donorNotHereFinder);
            await tester.pumpAndSettle();
            expect(
              tester.getRect(nextBtnFinder).bottom,
              lessThanOrEqualTo(navRect.top),
            );
            expect(
              tester.getRect(donorNotHereFinder).bottom,
              lessThanOrEqualTo(navRect.top),
            );
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'Development preview sidebar Simulate Within 100m Arrival immediately updates active Donor Pickup screen (including preview_task_2), clears cleanly back to disabled, and navigates to Screen 20',
      (WidgetTester tester) async {
        final previewPng = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
        );

        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fixedNow = DateTime(2026, 12, 4, 14, 0);
        await tester.pumpWidget(
          RescueLinkVolunteerPreviewApp(
            showDevControls: true,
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

        // Step 1: OTP -> location -> contact -> Continue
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
        await tester.tap(
          find.byKey(const Key('volunteer_ds_division_dropdown')),
        );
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

        // Step 2: Pick First aid / Medical + Availability + Distance (no Driving)
        await tester.tap(
          find.byKey(const Key('volunteer_skill_chip_First aid / Medical')),
        );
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

        // Step 3: NIC + photos + confirm + submit -> Simulated Admin Approval -> Dashboard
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

        await tester.tap(
          find.byKey(const Key('volunteer_preview_simulate_approval_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_open_dashboard_button')),
        );
        await tester.pumpAndSettle();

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

        // Open preview_task_2 (non-6615 coordinates!) & accept -> Screen 18
        final viewTask2 = find.byKey(
          const Key('volunteer_dashboard_view_task_preview_task_2'),
        );
        await tester.ensureVisible(viewTask2);
        await tester.tap(viewTask2);
        await tester.pumpAndSettle();

        final acceptBtn = find.byKey(
          const Key('volunteer_task_accept_button'),
        );
        await tester.ensureVisible(acceptBtn);
        await tester.tap(acceptBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerDonorPickupScreen), findsOneWidget);
        expect(find.text('Navigate to pickup'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_donor_pickup_distance_helper')),
          findsNothing,
        );

        // Click DEV ONLY: Simulate Within 100m Arrival -> updates to Screen 19 without auto-navigating
        final simToggleBtn = find.byKey(
          const Key('volunteer_preview_simulate_arrival_button'),
        );
        expect(
          find.text('DEV ONLY: Simulate Within 100m Arrival'),
          findsOneWidget,
        );
        await tester.tap(simToggleBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('DEV ONLY: Clear Simulated <100m GPS'),
          findsOneWidget,
        );
        expect(find.byType(VolunteerDonorPickupScreen), findsOneWidget);
        expect(find.byType(VolunteerPickupIdentityScreen), findsNothing);
        expect(find.text('Navigate again'), findsOneWidget);
        final arrivedFinder = find.byKey(
          const Key('volunteer_donor_pickup_arrived_button'),
        );
        expect(tester.widget<ElevatedButton>(arrivedFinder).onPressed, isNotNull);

        // Clear Simulated <100m GPS -> reverts to Screen 18
        await tester.tap(simToggleBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('DEV ONLY: Simulate Within 100m Arrival'),
          findsOneWidget,
        );
        expect(find.text('Navigate to pickup'), findsOneWidget);
        expect(arrivedFinder, findsNothing);

        // Activate simulation again & manually tap I've arrived -> Screen 20 preserving Task PREVIEW-4091
        await tester.tap(simToggleBtn);
        await tester.pumpAndSettle();
        await tester.ensureVisible(arrivedFinder);
        await tester.tap(arrivedFinder);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerPickupIdentityScreen), findsOneWidget);
        expect(find.text('PREVIEW-4091'), findsOneWidget);
        expect(
          find.text(
            'Task PREVIEW-4091 · DEV PREVIEW · Family ration donation pickup',
          ),
          findsOneWidget,
        );

        // Verify simulated preview handover code rejects 724816 and accepts 123456
        final nextCodeBtn = find.byKey(
          const Key('volunteer_pickup_next_enter_code_button'),
        );
        await tester.ensureVisible(nextCodeBtn);
        await tester.tap(nextCodeBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerVerifyPickupScreen), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_0')),
          '724816',
        );
        await tester.pump();
        final confirmBtn = find.byKey(
          const Key('volunteer_verify_confirm_collection_button'),
        );
        expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNull);
        final qtyCheckbox = find.byKey(
          const Key('volunteer_verify_quantity_checkbox'),
        );
        await tester.ensureVisible(qtyCheckbox);
        await tester.tap(qtyCheckbox);
        await tester.pump();
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        expect(find.text('Incorrect code · 2 tries left'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('volunteer_verify_code_box_0')),
          '123456',
        );
        await tester.pump();
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerCollectionConfirmedScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Active simulated location is not overwritten by a delayed background GPS lookup',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime(2026, 12, 4, 14, 0);
        final gpsCompleter = Completer<VolunteerPickupLocationSample?>();
        final simNotifier = ValueNotifier<VolunteerPickupLocationSample?>(null);
        addTearDown(simNotifier.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerDonorPickupScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDonorPickupTask(),
              nowProvider: () => now,
              simulatedLocationListenable: simNotifier,
              onDetectPickupLocation: () => gpsCompleter.future,
            ),
          ),
        );
        await tester.pump();

        // Activate simulated GPS BEFORE the background GPS lookup resolves
        simNotifier.value = VolunteerPickupLocationSample(
          latitude: 9.6615,
          longitude: 80.0255,
          accuracyMeters: 10,
          recordedAt: now,
          isSimulated: true,
        );
        await tester.pumpAndSettle();

        // Delayed background GPS resolves with unavailable/out-of-range -> must NOT clobber active sim!
        gpsCompleter.complete(
          const VolunteerPickupLocationSample(isUnavailable: true),
        );
        await tester.pumpAndSettle();

        final arrivedBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
        );
        expect(arrivedBtn.onPressed, isNotNull);
        expect(find.text('Navigate again'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Simple Donor QR Scanner renders clean UI without forbidden controls and Enter donor code manually navigates to Verify Pickup',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final l10n = VolunteerRegistrationL10n(VolunteerLanguage.en);
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerDonorQrScannerScreen(
              l10n: l10n,
              scannerFeedOverride: (_) => const ColoredBox(color: Colors.black),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_donor_qr_scanner_back_button')),
          findsOneWidget,
        );
        expect(find.text('Scan donor QR code'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_donor_qr_scanner_frame')),
          findsOneWidget,
        );
        expect(
          find.text("Align the donor's QR code within the frame"),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_donor_qr_scanner_manual_button')),
          findsOneWidget,
        );
        expect(find.text('Enter donor code manually'), findsOneWidget);

        // Forbidden controls must never appear
        expect(find.byIcon(Icons.flash_on_rounded), findsNothing);
        expect(find.byIcon(Icons.flashlight_on_rounded), findsNothing);
        expect(find.byIcon(Icons.cameraswitch_rounded), findsNothing);
        expect(find.byIcon(Icons.flip_camera_ios_rounded), findsNothing);
        expect(find.byIcon(Icons.close_rounded), findsNothing);
        expect(find.textContaining('DEV PREVIEW'), findsNothing);
        expect(find.textContaining('Camera preview'), findsNothing);

        // Pressing Scan QR code -> Enter donor code manually navigates to Verify Pickup
        final now = DateTime(2026, 12, 7, 14, 0);
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('scanner_manual_fallback_app'),
            home: VolunteerPickupIdentityScreen(
              applicationRecord: buildApprovedVolunteer(),
              task: buildDonorPickupTask(
                pickupStage: VolunteerPickupStage.arrived,
              ),
              nowProvider: () => now,
              initialQrToken: VolunteerPickupQrToken(
                qrPayload: 'VOL-TOKEN-3',
                taskId: 'task-dn-4082',
                volunteerId: 'VOL-1024',
                issuedAt: now,
                expiresAt: now.add(const Duration(seconds: 42)),
              ),
              onScanDonorQr: (_, _) async =>
                  VolunteerDonorQrScannerScreen.manualEntryResult,
              onVerifyDonorQr: (_, _, _) async =>
                  const VolunteerDonorQrVerificationResult(
                status: VolunteerDonorQrVerificationStatus.invalid,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scanBtn = find.byKey(
          const Key('volunteer_pickup_scan_qr_button'),
        );
        await tester.ensureVisible(scanBtn);
        await tester.tap(scanBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerVerifyPickupScreen), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_verify_qr_verified_banner')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
