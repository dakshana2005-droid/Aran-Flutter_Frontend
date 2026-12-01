import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/aran/home/screens/aran_sos_emergency_screen.dart';
import 'package:aran/modules/aran/home/widgets/sos_swipe_control.dart';
import 'package:aran/modules/rescuelink/home/models/rescue_user_profile_model.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/sos/repositories/rescue_request_repository.dart';

Position _fakePosition(double lat, double lng) {
  return Position(
    longitude: lng,
    latitude: lat,
    timestamp: DateTime(2026, 12, 1),
    accuracy: 5.0,
    altitude: 0.0,
    altitudeAccuracy: 0.0,
    heading: 0.0,
    headingAccuracy: 0.0,
    speed: 0.0,
    speedAccuracy: 0.0,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RescueRequestRepository.instance.clear();
    RescueProfileRepository.instance.updateProfile(
      const RescueUserProfileModel(preferredLanguage: 'English'),
    );
  });

  group('AranSosEmergencyScreen Widget Tests', () {
    testWidgets(
      'renders branding, heading, 6 unselected categories, compact location card, collapsed details, and Send SOS button',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: AranSosEmergencyScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('aran_sos_back_button')), findsOneWidget);
        expect(find.text('Emergency SOS'), findsOneWidget);
        expect(
          find.text('What kind of emergency are you facing?'),
          findsOneWidget,
        );

        for (final cat in [
          'Flood',
          'Landslide',
          'Fire',
          'Medical',
          'Trapped',
          'Other',
        ]) {
          expect(find.byKey(Key('aran_sos_category_$cat')), findsOneWidget);
        }

        expect(find.text('Your Location'), findsOneWidget);
        expect(find.text('Location not captured yet'), findsOneWidget);
        expect(find.byKey(const Key('aran_sos_location_field')), findsNothing);
        expect(
          find.byKey(const Key('aran_sos_people_affected_field')),
          findsNothing,
        );
        expect(find.text('Send SOS'), findsOneWidget);
      },
    );

    testWidgets('validates category, location, and Other details', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: AranSosEmergencyScreen()),
      );

      final sendBtn = find.byKey(const Key('aran_sos_send_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();
      expect(find.text('Please select an emergency category.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('aran_sos_category_Other')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Please capture your GPS location or enter your location manually.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('aran_sos_location_field')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('aran_sos_location_field')),
        'Kandy Town',
      );
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('Please provide additional details for "Other" emergency.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('aran_sos_additional_details_field')),
        findsOneWidget,
      );
    });

    testWidgets(
      'GPS capture populates coordinates and permission denial falls back to manual input without fabricating coordinates',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: AranSosEmergencyScreen(
              isLocationServiceEnabled: () async => true,
              checkLocationPermission: () async => LocationPermission.denied,
              requestLocationPermission: () async => LocationPermission.denied,
            ),
          ),
        );

        await tester.ensureVisible(find.byKey(const Key('aran_sos_gps_button')));
        await tester.tap(find.byKey(const Key('aran_sos_gps_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('GPS permission denied — enter location manually'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('aran_sos_location_field')), findsOneWidget);

        // Now test successful GPS capture
        await tester.pumpWidget(
          MaterialApp(
            home: AranSosEmergencyScreen(
              isLocationServiceEnabled: () async => true,
              checkLocationPermission: () async => LocationPermission.whileInUse,
              getCurrentPosition: () async => _fakePosition(6.9271, 79.8612),
            ),
          ),
        );

        await tester.ensureVisible(find.byKey(const Key('aran_sos_gps_button')));
        await tester.tap(find.byKey(const Key('aran_sos_gps_button')));
        await tester.pumpAndSettle();

        expect(find.text('GPS captured (6.9271, 79.8612)'), findsOneWidget);
      },
    );

    testWidgets(
      'confirmation dialog allows cancel, offline submission saves Not sent, and server ack updates to Received',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: AranSosEmergencyScreen()),
        );

        await tester.tap(find.byKey(const Key('aran_sos_category_Flood')));
        final manualToggle =
            find.byKey(const Key('aran_sos_manual_location_toggle'));
        await tester.ensureVisible(manualToggle);
        await tester.tap(manualToggle);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('aran_sos_location_field')),
          'Colombo 07',
        );

        // Expand optional details
        await tester.ensureVisible(
          find.byKey(const Key('aran_sos_details_toggle')),
        );
        await tester.tap(find.byKey(const Key('aran_sos_details_toggle')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('aran_sos_people_affected_field')),
          '4',
        );

        // Tap Send -> Cancel
        final sendBtn = find.byKey(const Key('aran_sos_send_button'));
        await tester.ensureVisible(sendBtn);
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();
        expect(find.text('Confirm Emergency SOS'), findsOneWidget);
        await tester.tap(find.byKey(const Key('aran_sos_confirm_cancel')));
        await tester.pumpAndSettle();
        expect(RescueRequestRepository.instance.requests, isEmpty);

        // Tap Send -> Confirm (offline / pending backend)
        await tester.ensureVisible(sendBtn);
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('aran_sos_confirm_submit')));
        await tester.pumpAndSettle();

        expect(RescueRequestRepository.instance.requests.length, 1);
        final saved = RescueRequestRepository.instance.requests.first;
        expect(saved.emergencyCategory, 'Flood');
        expect(saved.affectedPersonCount, 4);
        expect(saved.transmissionStatus, 'Not sent');
        expect(find.textContaining('Status: Not sent'), findsOneWidget);

        // Server acknowledgment double -> Received
        RescueRequestRepository.instance.clear();
        await tester.pumpWidget(
          MaterialApp(
            home: AranSosEmergencyScreen(
              key: UniqueKey(),
              onSubmitSos: (req) async => SosTransmissionResult(
                outcome: SosTransmissionOutcome.received,
                serverRequestId: 'RLK-2026-8888',
                acknowledgedAt: DateTime(2026, 12, 1, 2, 30),
              ),
            ),
          ),
        );
        final fireCategory = find.byKey(const Key('aran_sos_category_Fire'));
        await tester.ensureVisible(fireCategory);
        await tester.tap(fireCategory);
        final manualToggle2 =
            find.byKey(const Key('aran_sos_manual_location_toggle'));
        await tester.ensureVisible(manualToggle2);
        await tester.tap(manualToggle2);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('aran_sos_location_field')),
          'Galle Road',
        );
        await tester.ensureVisible(sendBtn);
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('aran_sos_confirm_submit')));
        await tester.pumpAndSettle();

        expect(
          RescueRequestRepository.instance.requests.first.transmissionStatus,
          'Received',
        );
        expect(find.textContaining('Status: Received'), findsOneWidget);
      },
    );

    testWidgets('prevents duplicate submissions while request is in flight', (
      tester,
    ) async {
      final completer = Completer<SosTransmissionResult>();
      var submitCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: AranSosEmergencyScreen(
            onSubmitSos: (req) {
              submitCount++;
              return completer.future;
            },
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('aran_sos_category_Medical')));
      final manualToggle =
          find.byKey(const Key('aran_sos_manual_location_toggle'));
      await tester.ensureVisible(manualToggle);
      await tester.tap(manualToggle);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('aran_sos_location_field')),
        'Jaffna',
      );

      final sendBtn = find.byKey(const Key('aran_sos_send_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('aran_sos_confirm_submit')));
      await tester.pump();
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pump();

      expect(submitCount, 1);

      completer.complete(
        const SosTransmissionResult(outcome: SosTransmissionOutcome.failed),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Status: Failed'), findsOneWidget);
    });

    testWidgets('guest user on AranHomeScreen can open AranSosEmergencyScreen', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: AranHomeScreen(isGuest: true)),
      );
      await tester.pumpAndSettle();

      final handle = find.byKey(const Key('sos_swipe_handle'));
      final track = tester.getRect(find.byType(SosSwipeControl));
      final start = tester.getCenter(handle);
      await tester.dragFrom(start, Offset(track.right - start.dx - 2, 0));
      await tester.pumpAndSettle();

      expect(find.byType(AranSosEmergencyScreen), findsOneWidget);
    });

    testWidgets('localizes emergency categories in Tamil and Sinhala', (
      tester,
    ) async {
      RescueProfileRepository.instance.updateProfile(
        const RescueUserProfileModel(preferredLanguage: 'Tamil'),
      );
      await tester.pumpWidget(
        const MaterialApp(home: AranSosEmergencyScreen()),
      );
      expect(find.text('வெள்ளம்'), findsOneWidget);
      expect(find.text('சிக்கியுள்ளார்'), findsOneWidget);

      RescueProfileRepository.instance.updateProfile(
        const RescueUserProfileModel(preferredLanguage: 'Sinhala'),
      );
      await tester.pumpWidget(
        const MaterialApp(home: AranSosEmergencyScreen()),
      );
      expect(find.text('ගංවතුර'), findsOneWidget);
      expect(find.text('සිරවී සිටීම'), findsOneWidget);
    });

    group('Responsive Layouts', () {
      final viewports = [
        const Size(320, 568),
        const Size(360, 800),
        const Size(390, 844),
        const Size(412, 915),
        const Size(430, 932),
        const Size(1280, 800),
      ];

      for (final size in viewports) {
        testWidgets(
          'renders cleanly on ${size.width.toInt()} x ${size.height.toInt()} without overflow',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              const MaterialApp(home: AranSosEmergencyScreen()),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
