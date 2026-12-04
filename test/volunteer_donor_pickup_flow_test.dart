import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_donor_pickup_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_pickup_identity_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_task_details_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_bottom_nav_bar.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_emergency_sos_popup.dart';

void main() {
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

        // Screen 18: Out of range -> Navigate enabled, I've arrived disabled, helper shown
        expect(find.text('Navigate to pickup'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_donor_pickup_distance_helper')),
          findsOneWidget,
        );
        ElevatedButton arrivedBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
        );
        expect(arrivedBtn.onPressed, isNull);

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
        arrivedBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
        );
        expect(arrivedBtn.onPressed, isNull);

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

        // Permission denied keeps arrival disabled
        simLocationNotifier.value =
            const VolunteerPickupLocationSample(isPermissionDenied: true);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Location permission denied'),
          findsOneWidget,
        );
        arrivedBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('volunteer_donor_pickup_arrived_button')),
        );
        expect(arrivedBtn.onPressed, isNull);

        // Within 100 m with valid accurate recent GPS -> switches to Screen 19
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
        expect(find.text('Navigate again'), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);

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
        expect(find.text('Code refreshes in 0:42.'), findsOneWidget);
        expect(
          find.text('Expired or already-used codes will not work.'),
          findsOneWidget,
        );
        expect(find.textContaining("Screenshots won't work"), findsNothing);
        // Never leaks NIC/registration sensitive strings
        expect(find.textContaining('••••••••1234'), findsNothing);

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
        expect(find.text('Code refreshes in 0:03.'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_pickup_simulated_qr_badge')),
          findsOneWidget,
        );

        // Advance clock by 2 seconds & pump periodic timer -> 0:01
        clock = clock.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Code refreshes in 0:01.'), findsOneWidget);

        // Expire token -> auto-refreshes via onIssueQrToken
        clock = clock.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(issueCount, 2);
        expect(find.text('Code refreshes in 0:45.'), findsOneWidget);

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

        // Production mode without token backend never fabricates a production QR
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
        expect(
          find.byKey(const Key('volunteer_pickup_qr_error_text')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('volunteer_pickup_qr_paint')), findsNothing);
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
          expect(find.text(l10n.iveArrivedButton), findsOneWidget);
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
          expect(find.text(l10n.nextEnterDonorCodeButton), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
