import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_incident_report_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_incident_report_sent_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final Uint8List _kIncidentPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await VolunteerOfflineIncidentQueueStore.instance.clear();
  });

  VolunteerApplicationRecord buildApprovedVolunteer() {
    return VolunteerApplicationRecord(
      applicationId: 'APP-INC-1',
      applicantName: 'K. Aravind',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['First aid / Medical'],
      availability: 'Anytime',
      travelDistance: 'Up to 25 km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: DateTime(2026, 12, 1, 9, 41),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'VOL-1024',
      approvedAt: DateTime(2026, 12, 2, 10, 0),
      hasApprovedVolunteerRole: true,
    );
  }

  VolunteerIncidentLocation buildValidLocation({bool isManualPin = false}) {
    return VolunteerIncidentLocation(
      latitude: 9.6685,
      longitude: 80.0282,
      displayName: 'Nallur, Jaffna',
      accuracyMeters: isManualPin ? null : 12,
      recordedAt: DateTime(2026, 12, 7, 16, 0),
      isManualPin: isManualPin,
    );
  }

  group('Screens 35–37 Incident Reporting Workflow', () {
    testWidgets('dashboard does not show the Report Ground Incident card', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: VolunteerHomeDashboardScreen(
            applicationRecord: buildApprovedVolunteer(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('volunteer_dashboard_report_incident_button')),
        findsNothing,
      );
      expect(find.text('Report Ground Incident'), findsNothing);
    });

    testWidgets(
      'Navigates from Dashboard to Incident Report, validates fields, whitespace, 500-char limit, optional photo retake/remove, and SOS trigger',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var sosTriggeredCount = 0;
        var photoPickCount = 0;
        var submitCount = 0;
        VolunteerIncidentSubmissionRequest? lastRequest;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              showReportGroundIncident: true,
              onDetectIncidentLocation: () async => buildValidLocation(),
              onPickIncidentPhoto: () async {
                photoPickCount++;
                return VolunteerPickedImage(
                  bytes: _kIncidentPngBytes,
                  fileName: 'incident_$photoPickCount.png',
                  mimeType: 'image/png',
                );
              },
              onSubmitIncidentReport: (req) async {
                submitCount++;
                lastRequest = req;
                return VolunteerIncidentSubmissionResult(
                  status: VolunteerIncidentSubmissionStatus.acknowledged,
                  record: VolunteerIncidentReportRecord(
                    localId: 'LOCAL-1',
                    referenceCode: 'RP-2031',
                    type: req.type,
                    location: req.location,
                    severity: req.severity,
                    description: req.description,
                    status: VolunteerIncidentReportStatus.sentUnderReview,
                    submittedAt: req.submittedAt,
                    idempotencyKey: req.idempotencyKey,
                    supportsAdminReview: true,
                    photoFileName: req.photoEvidence?.fileName,
                  ),
                );
              },
              onSosTriggered: () async {
                sosTriggeredCount++;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Navigate from Dashboard
        final reportTile = find.byKey(
          const Key('volunteer_dashboard_report_incident_button'),
        );
        await tester.ensureVisible(reportTile);
        await tester.tap(reportTile);
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerIncidentReportScreen), findsOneWidget);

        // 2. Submit disabled initially & shows Still needed guidance
        final submitBtn = find.byKey(
          const Key('volunteer_incident_submit_button'),
        );
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);
        expect(
          find.text('Still needed: type, severity, description'),
          findsOneWidget,
        );

        // 3. Emergency warning Use SOS triggers SOS callback without submitting incident
        await tester.tap(find.byKey(const Key('volunteer_incident_use_sos_link')));
        await tester.pumpAndSettle();
        expect(sosTriggeredCount, 1);
        expect(submitCount, 0);

        // 4. Select type, severity=high, whitespace description -> still disabled
        await tester.tap(
          find.byKey(const Key('volunteer_incident_type_flood')),
        );
        await tester.pumpAndSettle();
        final highCard = find.byKey(
          const Key('volunteer_incident_severity_high'),
        );
        await tester.ensureVisible(highCard);
        await tester.tap(highCard);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_incident_high_sos_reminder')),
          findsOneWidget,
        );

        final descField = find.byKey(
          const Key('volunteer_incident_description_field'),
        );
        await tester.ensureVisible(descField);
        await tester.enterText(descField, '   \n   ');
        await tester.pumpAndSettle();
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);
        expect(find.text('Still needed: description'), findsOneWidget);

        // 5. Valid description (enforces maxLength 500)
        final longText = 'A' * 520;
        await tester.enterText(descField, longText);
        await tester.pumpAndSettle();
        expect(find.text('500 / 500'), findsOneWidget);

        await tester.enterText(
          descField,
          'Water level rising near Nallur bridge.',
        );
        await tester.pumpAndSettle();
        expect(find.text('38 / 500'), findsOneWidget);
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNotNull);
        expect(
          find.byKey(const Key('volunteer_incident_still_needed')),
          findsNothing,
        );

        // 6. Optional photo capture, retake, and remove
        final addPhotoBtn = find.byKey(
          const Key('volunteer_incident_add_photo_button'),
        );
        await tester.ensureVisible(addPhotoBtn);
        await tester.tap(addPhotoBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_incident_photo_preview')),
          findsOneWidget,
        );
        expect(find.text('incident_1.png'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('volunteer_incident_retake_photo_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('incident_2.png'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('volunteer_incident_remove_photo_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_incident_photo_preview')),
          findsNothing,
        );

        // 7. Submit without photo -> navigates to Report sent (Screen 37)
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(submitCount, 1);
        expect(lastRequest?.photoEvidence, isNull);
        expect(find.byType(VolunteerIncidentReportSentScreen), findsOneWidget);
        expect(find.text('Reference RP-2031'), findsOneWidget);
        expect(find.text('Sent · under review'), findsOneWidget);

        // 8. Report another opens fresh empty form
        final reportAnother = find.byKey(
          const Key('volunteer_incident_sent_report_another_link'),
        );
        await tester.ensureVisible(reportAnother);
        await tester.tap(reportAnother);
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerIncidentReportScreen), findsOneWidget);
        expect(
          find.text('Still needed: type, severity, description'),
          findsOneWidget,
        );

        // Back to home from Sent screen returns cleanly
        await tester.tap(find.byKey(const Key('volunteer_incident_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Handles missing GPS/unavailable location, manual Adjust pin, durable offline Pending sync, and duplicate submission guard',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // 1. Missing GPS -> shows location unavailable & includes location in Still needed
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerIncidentReportScreen(
              applicationRecord: buildApprovedVolunteer(),
              hasInternetConnection: false,
              hasDurableOfflineSync: true,
              onDetectIncidentLocation: () async => null,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Location unavailable'), findsWidgets);
        expect(
          find.text('Still needed: type, location, severity, description'),
          findsOneWidget,
        );

        // 2. Adjust pin manually sets location without fabricating GPS accuracy
        await tester.tap(
          find.byKey(const Key('volunteer_incident_adjust_pin_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_incident_confirm_pin_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Adjusted pin (manual)'), findsOneWidget);

        // 3. Offline with durable queue -> saves Pending sync, does NOT open Report sent
        await tester.tap(
          find.byKey(const Key('volunteer_incident_type_fire')),
        );
        await tester.pumpAndSettle();
        final medCard = find.byKey(
          const Key('volunteer_incident_severity_medium'),
        );
        await tester.ensureVisible(medCard);
        await tester.tap(medCard);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_incident_description_field')),
          'Brush fire near main road.',
        );
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(
          const Key('volunteer_incident_submit_button'),
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerIncidentReportSentScreen), findsNothing);
        expect(
          find.byKey(const Key('volunteer_incident_pending_sync_card')),
          findsOneWidget,
        );
        final queued =
            await VolunteerOfflineIncidentQueueStore.instance.loadPending();
        expect(queued.length, 1);
        expect(queued.first.status, VolunteerIncidentReportStatus.pendingSync);

        // 4. Online duplicate submission guard (in-flight lock)
        final completer = Completer<VolunteerIncidentSubmissionResult>();
        var callCount = 0;
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('online_dup_guard'),
            home: VolunteerIncidentReportScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialLocationOverride: buildValidLocation(),
              onSubmitIncidentReport: (_) {
                callCount++;
                return completer.future;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_incident_type_landslide')),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_incident_severity_low')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_incident_severity_low')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_incident_description_field')),
          'Small soil slip near culvert.',
        );
        await tester.pumpAndSettle();
        final onlineSubmit = find.byKey(
          const Key('volunteer_incident_submit_button'),
        );
        await tester.ensureVisible(onlineSubmit);
        await tester.tap(onlineSubmit);
        await tester.pump();
        await tester.tap(onlineSubmit);
        await tester.pump();
        expect(callCount, 1);

        completer.complete(
          const VolunteerIncidentSubmissionResult(
            status: VolunteerIncidentSubmissionStatus.networkError,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_incident_error_text')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Renders EN, TA, SI across 320px, 360px, 390px, and 430px widths without overflow',
      (WidgetTester tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final width in [320.0, 360.0, 390.0, 430.0]) {
          tester.view.physicalSize = Size(width, 852);
          tester.view.devicePixelRatio = 1.0;

          for (final lang in VolunteerLanguage.values) {
            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey('inc_${width}_${lang.name}'),
                home: VolunteerIncidentReportScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  initialLanguage: lang,
                  initialLocationOverride: buildValidLocation(),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  });
}
