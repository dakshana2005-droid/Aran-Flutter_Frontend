import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_application_approved_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_application_correction_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_application_submitted_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_bottom_nav_bar.dart';

class _FakeCorrectionCameraController extends ValueNotifier<CameraValue>
    implements CameraController {
  final Uint8List capturedBytes;
  final CameraDescription cameraDescription;

  _FakeCorrectionCameraController({
    required this.cameraDescription,
    required this.capturedBytes,
  }) : super(CameraValue.uninitialized(cameraDescription));

  @override
  CameraDescription get description => cameraDescription;

  @override
  Future<void> initialize() async {
    value = value.copyWith(
      isInitialized: true,
      previewSize: const Size(640, 480),
    );
  }

  @override
  Future<XFile> takePicture() async {
    return XFile.fromData(
      capturedBytes,
      mimeType: 'image/png',
      name: 'captured.png',
    );
  }

  @override
  Widget buildPreview() => const SizedBox(
        key: Key('fake_camera_preview_surface'),
      );

  @override
  Future<void> dispose() async {
    super.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final validPngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );

  VolunteerApplicationRecord buildCorrectionRecord({
    List<VolunteerCorrectionRequirement>? requirements,
    String adminMessage =
        'Back side of your NIC is unclear. Please retake in bright light.',
  }) {
    return VolunteerApplicationRecord(
      applicationId: 'APP-2026-081',
      applicantName: 'Kavitha Selvam',
      maskedPhoneNumber: '+94 77 ••• 8821',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['first_aid', 'driving'],
      availability: 'anytime',
      travelDistance: 'up_to_25_km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••5678',
      submittedAt: DateTime(2026, 12, 1, 9, 41),
      status: VolunteerApplicationStatus.correctionRequired,
      reviewFeedback: VolunteerApplicationReviewFeedback(
        adminMessage: adminMessage,
        reviewedAt: DateTime(2026, 12, 2, 14, 15),
        requirementsToFix: requirements ??
            const [
              VolunteerCorrectionRequirement(
                itemType: VolunteerCorrectionItemType.backDocument,
                reason: 'Photo unclear',
              ),
            ],
        acceptedItems: const [
          VolunteerAcceptedItemType.personalDetails,
        ],
      ),
    );
  }

  VolunteerApplicationRecord buildApprovedRecord({
    bool hasApprovedVolunteerRole = true,
  }) {
    return VolunteerApplicationRecord(
      applicationId: 'APP-2026-099',
      applicantName: 'Nimali Perera',
      maskedPhoneNumber: '+94 71 ••• 4422',
      district: 'Kandy',
      dsDivision: 'Yatinuwara',
      selectedSkills: const ['first_aid'],
      availability: 'weekends',
      travelDistance: 'up_to_25_km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••9012',
      submittedAt: DateTime(2026, 12, 1, 10, 0),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'RL-KD-0192',
      approvedAt: DateTime(2026, 12, 2, 11, 30),
      hasApprovedVolunteerRole: hasApprovedVolunteerRole,
    );
  }

  group('VOL-08 Application Correction Required', () {
    testWidgets(
      'displays review message, accepted items, omits language selector, and opens rear/front camera cleanly on Retake',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final seenCameraDirections = <CameraLensDirection>[];
        Future<List<CameraDescription>> fakeCamerasLoader() async => const [
              CameraDescription(
                name: 'front',
                lensDirection: CameraLensDirection.front,
                sensorOrientation: 0,
              ),
              CameraDescription(
                name: 'back',
                lensDirection: CameraLensDirection.back,
                sensorOrientation: 90,
              ),
            ];
        CameraController fakeControllerFactory(CameraDescription camera) {
          seenCameraDirections.add(camera.lensDirection);
          return _FakeCorrectionCameraController(
            cameraDescription: camera,
            capturedBytes: validPngBytes,
          );
        }

        VolunteerApplicationRecord? resubmittedFromServer;
        final record = buildCorrectionRecord(
          requirements: const [
            VolunteerCorrectionRequirement(
              itemType: VolunteerCorrectionItemType.backDocument,
              reason: 'Photo unclear',
            ),
            VolunteerCorrectionRequirement(
              itemType: VolunteerCorrectionItemType.facePhoto,
              reason: 'Low lighting',
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerApplicationCorrectionScreen(
              applicationRecord: record,
              availableCamerasLoader: fakeCamerasLoader,
              controllerFactory: fakeControllerFactory,
              onResubmitCorrections: (current, files) async {
                expect(
                  files.keys,
                  containsAll([
                    VolunteerCorrectionItemType.backDocument,
                    VolunteerCorrectionItemType.facePhoto,
                  ]),
                );
                resubmittedFromServer = current.copyWith(
                  status: VolunteerApplicationStatus.pendingAdminReview,
                  hasApprovedVolunteerRole: false,
                  clearReviewFeedback: true,
                );
                return resubmittedFromServer;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('We need a little more'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_correction_admin_message')),
          findsOneWidget,
        );
        expect(find.textContaining('Back side of your NIC'), findsOneWidget);
        expect(find.text('Reviewed on 2 Dec 2026'), findsOneWidget);
        expect(find.text('Back of NIC'), findsOneWidget);
        expect(find.text('Photo unclear'), findsOneWidget);
        expect(find.text('Personal details'), findsOneWidget);
        // Strictly omit language selector on VOL-08
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_correction_close_button')),
          findsOneWidget,
        );

        // Resubmit starts disabled
        final resubmitBtnFinder = find.byKey(
          const Key('volunteer_correction_resubmit_button'),
        );
        expect(
          tester.widget<ElevatedButton>(resubmitBtnFinder).onPressed,
          isNull,
        );

        // Cancel capture on Back of NIC first -> stays unfixed and submit disabled
        await tester.tap(
          find.byKey(const Key('volunteer_correction_retake_backDocument')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Choose from gallery'), findsNothing);
        expect(find.text('DEV PREVIEW · Document Selection'), findsNothing);
        expect(seenCameraDirections, [CameraLensDirection.back]);

        await tester.tap(find.byKey(const Key('volunteer_camera_close_button')));
        await tester.pumpAndSettle();
        expect(
          tester.widget<ElevatedButton>(resubmitBtnFinder).onPressed,
          isNull,
        );

        // Capture Back of NIC -> rear camera used
        await tester.tap(
          find.byKey(const Key('volunteer_correction_retake_backDocument')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_camera_shutter_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_camera_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(seenCameraDirections.last, CameraLensDirection.back);

        // Still disabled until second item (facePhoto) is also retaken
        expect(
          tester.widget<ElevatedButton>(resubmitBtnFinder).onPressed,
          isNull,
        );

        // Capture Live Face Photo -> front camera used
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_correction_retake_facePhoto')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_correction_retake_facePhoto')),
        );
        await tester.pumpAndSettle();
        expect(seenCameraDirections.last, CameraLensDirection.front);
        await tester.tap(
          find.byKey(const Key('volunteer_camera_shutter_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_camera_confirm_button')),
        );
        await tester.pumpAndSettle();

        // Resubmit button now enabled
        await tester.ensureVisible(resubmitBtnFinder);
        expect(
          tester.widget<ElevatedButton>(resubmitBtnFinder).onPressed,
          isNotNull,
        );

        // Resubmit transitions cleanly to VOL-06 Pending Review (NOT approved)
        await tester.tap(resubmitBtnFinder);
        await tester.pumpAndSettle();
        expect(find.text('Application Submitted'), findsOneWidget);
        expect(find.text("You're a volunteer!"), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'routes correctionRequired from VolunteerApplicationSubmittedScreen directly to VOL-08',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerApplicationSubmittedScreen(
              applicationRecord: buildCorrectionRecord(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerApplicationCorrectionScreen), findsOneWidget);
        expect(find.text('We need a little more'), findsOneWidget);
      },
    );

    testWidgets(
      'preserves updates on resubmit failure and prevents duplicate concurrent submission',
      (WidgetTester tester) async {
        final completer = Completer<VolunteerApplicationRecord?>();
        var callCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerApplicationCorrectionScreen(
              applicationRecord: buildCorrectionRecord(),
              onCaptureCorrectionItem: (_) async => VolunteerPickedImage(
                fileName: 'back.png',
                bytes: validPngBytes,
              ),
              onResubmitCorrections: (rec, files) {
                callCount++;
                return completer.future;
              },
            ),
          ),
        );

        final retakeBtn = find.byKey(
          const Key('volunteer_correction_retake_backDocument'),
        );
        await tester.ensureVisible(retakeBtn);
        await tester.tap(retakeBtn);
        await tester.pumpAndSettle();

        final resubmitBtn = find.byKey(
          const Key('volunteer_correction_resubmit_button'),
        );
        await tester.ensureVisible(resubmitBtn);
        await tester.tap(resubmitBtn);
        await tester.pump();
        // Second tap while in-flight should be ignored
        await tester.tap(resubmitBtn);
        await tester.pump();
        expect(callCount, 1);

        // Simulate failure (returns null) -> preserves retaken state & re-enables button
        completer.complete(null);
        await tester.pumpAndSettle();
        expect(find.text('Retaken · Ready to submit'), findsOneWidget);
        expect(
          tester.widget<ElevatedButton>(resubmitBtn).onPressed,
          isNotNull,
        );
      },
    );
  });

  group('VOL-09 Volunteer Home Dashboard & Navigation', () {
    testWidgets(
      'blocks pending, correctionRequired, and missing-role records from accessing dashboard',
      (WidgetTester tester) async {
        for (final unauthorized in [
          buildCorrectionRecord(),
          buildApprovedRecord(hasApprovedVolunteerRole: false),
          VolunteerApplicationRecord(
            applicationId: 'APP-P1',
            applicantName: 'Pending User',
            district: 'Colombo',
            dsDivision: 'Colombo',
            selectedSkills: const ['first_aid'],
            idType: VolunteerIdType.nic,
            submittedAt: DateTime(2026, 12, 1),
            status: VolunteerApplicationStatus.pendingAdminReview,
          ),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              home: VolunteerHomeDashboardScreen(
                applicationRecord: unauthorized,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('volunteer_dashboard_access_denied_card')),
            findsOneWidget,
          );
          expect(find.byType(VolunteerBottomNavBar), findsNothing);
        }
      },
    );

    testWidgets(
      'renders verified profile details, handles 4-state availability swipes, dynamic duration, location permission, View tasks & 3s SOS hold',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var incidentTapped = false;
        var sosTriggeredCount = 0;
        var currentClock = DateTime(2026, 12, 2, 10, 0);
        var serverAcceptsAvailability = false;
        var locationGranted = true;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedRecord(),
              nowProvider: () => currentClock,
              initialState: VolunteerDashboardState(
                activeTask: VolunteerTaskItem(
                  id: 'unassigned_nearby_only',
                  title: 'Unassigned task should stay hidden from Active task',
                  generalArea: 'Yatinuwara',
                  category: VolunteerTaskCategory.donationPickup,
                  isAssigned: false,
                ),
                nearbyTasks: [
                  VolunteerTaskItem(
                    id: 'task_water_1',
                    title: 'Dry ration pack delivery',
                    generalArea: 'Yatinuwara',
                    category: VolunteerTaskCategory.reliefDelivery,
                    distanceLabel: '1.8 km',
                    createdAt: DateTime(2026, 12, 2, 9, 55),
                    summaryNote: 'Deliver 3 dry ration packs to community point.',
                  ),
                ],
              ),
              onAvailabilityChangeRequested: (_) async =>
                  serverAcceptsAvailability,
              onRequestLiveLocationSharing: () async => locationGranted,
              onAcceptTask: (task) async => task.copyWith(
                isAssigned: true,
                status: VolunteerTaskStatus.assigned,
              ),
              onReportGroundIncident: () => incidentTapped = true,
              showReportGroundIncident: true,
              onSosTriggered: () => sosTriggeredCount++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Real applicant first name & location, zero hardcoded "Suresh" or "Nallur"
        expect(find.text('Hello, Nimali'), findsOneWidget);
        expect(find.text('Yatinuwara, Kandy'), findsOneWidget);
        expect(find.textContaining('Suresh'), findsNothing);
        expect(find.textContaining('Nallur'), findsNothing);

        // Zero hardcoded "Flood alert" when verifiedAlert is null
        expect(
          find.byKey(const Key('volunteer_dashboard_verified_alert_card')),
          findsNothing,
        );

        // Clean initial defaults: 0 completed, None right now
        expect(find.text('0'), findsOneWidget);
        expect(find.text('None right now'), findsOneWidget);
        expect(find.text('4'), findsNothing);

        // No language selector, no back button, notification bell present, badge hidden at 0
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_reg_back_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_dashboard_notification_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_dashboard_unread_badge')),
          findsNothing,
        );

        // Record card size in State 1 (Offline)
        final cardFinder = find.byKey(
          const Key('volunteer_dashboard_availability_card'),
        );
        final Size offlineCardSize = tester.getSize(cardFinder);
        expect(find.text("You're offline"), findsWidgets);
        expect(find.text('Go Online'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_dashboard_offline_tasks_card')),
          findsOneWidget,
        );
        // Acceptance disabled while offline
        expect(
          find.byKey(const Key('volunteer_dashboard_view_task_task_water_1')),
          findsNothing,
        );

        // Scroll slightly to verify scroll offset preservation during state transition
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -40),
        );
        await tester.pumpAndSettle();
        final scrollView = tester.widget<SingleChildScrollView>(
          find.byType(SingleChildScrollView),
        );
        final initialOffset = scrollView.controller!.offset;

        // State 1 -> State 2 (Swipe to go online), same card height & scroll offset
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Swipe to go online'), findsOneWidget);
        expect(find.text("You're offline"), findsWidgets);
        expect(
          find.textContaining('Confirm you are ready to receive'),
          findsNothing,
        );
        final Container swipeTrack = tester.widget<Container>(
          find.byKey(const Key('volunteer_dashboard_swipe_track')),
        );
        final BoxDecoration trackDec = swipeTrack.decoration! as BoxDecoration;
        expect(trackDec.color, const Color(0xFFD5F0ED));
        expect(trackDec.border, isNull);
        expect(tester.getSize(cardFinder).height, offlineCardSize.height);
        expect(scrollView.controller!.offset, initialOffset);

        // Cancel restores Go Online circle cleanly
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_swipe_cancel_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Go Online'), findsOneWidget);

        // Tap Go Online again -> incomplete swipe (<72%) snaps back without going online
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
          const Offset(60, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('Swipe to go online'), findsOneWidget);
        expect(find.text('Online'), findsNothing);

        // Failed server update refuses to switch to Online and shows error
        await tester.drag(
          find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
          const Offset(260, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('Go Online'), findsOneWidget);
        expect(find.text('Visible to coordinators'), findsNothing);
        // Let floating error SnackBar dismiss before continuing UI taps
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Now backend acknowledges availability update -> State 3 (Online, Screen 11)
        serverAcceptsAvailability = true;
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
          const Offset(260, 0),
        );
        await tester.pumpAndSettle();

        expect(
          find.text("You're online · Visible to coordinators"),
          findsOneWidget,
        );
        expect(find.text('Online'), findsOneWidget);
        expect(
          find.text('Online for 0m · Sharing live location'),
          findsOneWidget,
        );
        expect(tester.getSize(cardFinder).height, offlineCardSize.height);
        expect(scrollView.controller!.offset, initialOffset);

        // Advance clock by 80 minutes and wait for 30s ticker -> calculated duration updates dynamically
        currentClock = currentClock.add(const Duration(minutes: 80));
        await tester.pump(const Duration(seconds: 31));
        expect(
          find.text('Online for 1h 20m · Sharing live location'),
          findsOneWidget,
        );

        // Nearby tasks render with View button & relative time; View opens Task Details (Screen 17)
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_dashboard_view_task_task_water_1')),
        );
        expect(
          find.text('Yatinuwara · 1.8 km · 1 hr ago'),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_view_task_task_water_1')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_task_details_title')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_task_accept_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_task_accept_button')));
        await tester.pumpAndSettle();
        expect(find.text('Dry ration pack delivery'), findsOneWidget);
        expect(find.text('None right now'), findsNothing);

        // State 3 -> State 4 (Swipe to go offline, red-tinted track)
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Swipe to go offline'), findsOneWidget);
        expect(tester.getSize(cardFinder).height, offlineCardSize.height);

        // Cancel Go Offline restores Online without losing session duration
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_swipe_cancel_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Online for 1h 20m · Sharing live location'),
          findsOneWidget,
        );

        // Complete Go Offline -> returns to offline, resets duration, preserves activeTask
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
          const Offset(260, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text("You're offline"), findsWidgets);
        expect(find.textContaining('Online for'), findsNothing);
        expect(find.textContaining('Sharing live location'), findsNothing);
        expect(find.text('Dry ration pack delivery'), findsOneWidget);

        // Verify live location sharing is NOT shown when permission denied
        locationGranted = false;
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
          const Offset(260, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('Online for 0m'), findsOneWidget);
        expect(find.textContaining('Sharing live location'), findsNothing);

        // Reset back offline cleanly so 30s timer stops cleanly before SOS hold check
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
          const Offset(260, 0),
        );
        await tester.pumpAndSettle();

        // Report Ground Incident works when offline
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_report_incident_button')),
        );
        await tester.pumpAndSettle();
        expect(incidentTapped, isTrue);

        // Bottom navigation: SOS text-only + Hold 3s safety check
        final sosFinder = find.byKey(const Key('volunteer_nav_sos_button'));
        expect(sosFinder, findsOneWidget);
        expect(find.text('SOS'), findsOneWidget);
        expect(find.text('Hold 3s'), findsOneWidget);

        // Short tap (< 3s) does NOT trigger SOS
        await tester.tap(sosFinder);
        await tester.pump(const Duration(milliseconds: 200));
        expect(sosTriggeredCount, 0);

        // Hold full 3s DOES trigger SOS
        final gesture = await tester.startGesture(tester.getCenter(sosFinder));
        await tester.pump(const Duration(milliseconds: 3100));
        expect(sosTriggeredCount, 1);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'navigates from VOL-07 Open Volunteer Dashboard directly to VOL-09 when authorized',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerApplicationApprovedScreen(
              applicationRecord: buildApprovedRecord(),
              initialLanguage: VolunteerLanguage.ta,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final openBtn = find.byKey(
          const Key('volunteer_open_dashboard_button'),
        );
        expect(openBtn, findsOneWidget);
        await tester.tap(openBtn);
        await tester.pumpAndSettle();

        // Opened VOL-09 preserving Tamil localization
        expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);
        expect(find.textContaining('Nimali'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'rejects Go Online when internet is unavailable, shows verified alert when present, and handles Sinhala at 393x852',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedRecord(),
              initialLanguage: VolunteerLanguage.si,
              initialState: const VolunteerDashboardState(
                hasInternetConnection: false,
                unreadNotificationCount: 2,
                verifiedAlert: VolunteerAlertSummary(
                  id: 'alert_kandy_1',
                  title: 'Flood warning · Yatinuwara',
                  subtitle: 'Verified DMC advisory',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_dashboard_network_warning')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_dashboard_verified_alert_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_dashboard_unread_badge')),
          findsOneWidget,
        );
        expect(find.text('2'), findsOneWidget);

        // Try swiping Go Online while no internet -> must revert cleanly to offline
        await tester.tap(
          find.byKey(const Key('volunteer_dashboard_availability_circle_button')),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const Key('volunteer_dashboard_swipe_thumb')),
          const Offset(260, 0),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_dashboard_offline_tasks_card')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
